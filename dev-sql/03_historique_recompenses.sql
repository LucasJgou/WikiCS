-- À coller dans Supabase → SQL Editor → Run (une seule fois).
-- Historique des manches par joueur : sert à la page « Ma progression » (progression.html)
-- et aux statistiques par photo, réservées à l'admin (onglet « Statistiques » de moderation.html).
--
-- Sécurité :
--   * un joueur connecté ne peut écrire et lire QUE ses propres lignes (user_id = auth.uid(), fixé par la base) ;
--   * les statistiques de toutes les photos passent par photo_stats(), qui vérifie l'e-mail du compte admin
--     (le même que dans moderation.sql : remplace admin@example.com ci-dessous avant de lancer) ;
--   * les anonymes n'ont aucun accès.
-- Limite connue (comme pour les classements) : la manche est envoyée par le navigateur, un joueur technique
-- pourrait donc enregistrer de fausses manches dans SON historique, mais jamais dans celui d'un autre.

create table if not exists public.round_history (
  id bigint generated always as identity primary key,
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  played_at timestamptz not null default now(),
  mode text not null check (mode in ('solo', 'competitive')),
  photo_key text not null check (char_length(photo_key) between 1 and 200),
  target_lat double precision not null check (target_lat between 48.69 and 48.73),
  target_lng double precision not null check (target_lng between 2.14 and 2.20),
  guess_lat double precision,                 -- null si le temps est écoulé (mode compétitif)
  guess_lng double precision,
  distance_m real check (distance_m is null or distance_m >= 0),
  points integer not null check (points between 0 and 5000),
  check ((guess_lat is null) = (guess_lng is null))
);

create index if not exists round_history_user_idx on public.round_history (user_id, played_at desc);
create index if not exists round_history_photo_idx on public.round_history (photo_key);

alter table public.round_history enable row level security;

create policy "joueur lit son historique" on public.round_history
  for select to authenticated using (user_id = auth.uid());

create policy "joueur ajoute a son historique" on public.round_history
  for insert to authenticated with check (user_id = auth.uid());

create policy "joueur efface son historique" on public.round_history
  for delete to authenticated using (user_id = auth.uid());

-- Statistiques par photo (admin uniquement)
create or replace function public.photo_stats()
returns table (
  photo_key text,
  target_lat double precision,
  target_lng double precision,
  plays bigint,
  players bigint,
  timeouts bigint,
  avg_points numeric,
  avg_distance_m numeric,
  median_distance_m double precision
)
language plpgsql
stable
security definer
set search_path = public
as $$
begin
  if coalesce(auth.jwt() ->> 'email', '') <> 'admin@example.com' then
    raise exception 'acces refuse' using errcode = '42501';
  end if;
  return query
    select h.photo_key,
           avg(h.target_lat), avg(h.target_lng),
           count(*), count(distinct h.user_id),
           count(*) filter (where h.guess_lat is null),
           round(avg(h.points), 0),
           round(avg(h.distance_m)::numeric, 1),
           percentile_cont(0.5) within group (order by h.distance_m)
    from public.round_history h
    group by h.photo_key;
end;
$$;

revoke all on function public.photo_stats() from public, anon;
grant execute on function public.photo_stats() to authenticated;
-- À coller dans Supabase → SQL Editor → Run (une seule fois), APRÈS scores_competitive.sql.
-- Récompense le TOP 3 du classement compétitif de la semaine passée en jetons Wikimaster.
-- Montants (modifiables dans la fonction ci-dessous) : 1er = 10 jetons, 2e = 6, 3e = 3.
--
-- Fonctionnement : le joueur connecté à son compte Wikimaster ouvre le classement compétitif ; le site appelle
-- claim_weekly_podium(). La base retrouve le pseudo de son profil, regarde s'il était dans le top 3 de la semaine
-- dernière (même règle que le classement : meilleur score par pseudo, égalité = le plus ancien) et ajoute les jetons.
-- Une récompense par joueur et par semaine : la table weekly_rewards empêche de la réclamer deux fois.
--
-- Hypothèse à vérifier : la table public.profiles a les colonnes id (= auth.users.id), pseudo et tokens
-- (c'est ce que lit claim.js). Sinon, adapter les trois lignes marquées « profiles ».

create table if not exists public.weekly_rewards (
  week_start date not null,                 -- lundi de la semaine récompensée
  user_id uuid not null,
  rank integer not null check (rank between 1 and 3),
  tokens integer not null,
  created_at timestamptz not null default now(),
  primary key (week_start, user_id)
);
alter table public.weekly_rewards enable row level security;   -- aucune policy : personne ne lit ni n'écrit directement

create or replace function public.claim_weekly_podium()
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  prev date := (date_trunc('week', now() at time zone 'Europe/Paris'))::date - 7;
  me text;
  rk integer;
  amount integer;
begin
  if uid is null then return json_build_object('status', 'login'); end if;

  select lower(btrim(pseudo)) into me from public.profiles where id = uid;          -- profiles
  if me is null then return json_build_object('status', 'noprofile'); end if;

  with best as (
    select distinct on (lower(btrim(pseudo))) lower(btrim(pseudo)) as k, score, created_at
    from public.scores_comp where week_start = prev
    order by lower(btrim(pseudo)), score desc, created_at asc
  ), ranked as (
    select k, row_number() over (order by score desc, created_at asc) as r from best
  )
  select r into rk from ranked where k = me and r <= 3;

  if rk is null then return json_build_object('status', 'none'); end if;
  amount := case rk when 1 then 10 when 2 then 6 else 3 end;

  insert into public.weekly_rewards (week_start, user_id, rank, tokens)
  values (prev, uid, rk, amount) on conflict do nothing;
  if not found then return json_build_object('status', 'already', 'rank', rk, 'tokens', amount); end if;

  update public.profiles set tokens = tokens + amount where id = uid;                -- profiles
  return json_build_object('status', 'ok', 'rank', rk, 'tokens', amount);
end;
$$;

revoke all on function public.claim_weekly_podium() from public, anon;
grant execute on function public.claim_weekly_podium() to authenticated;
-- À coller dans Supabase → SQL Editor → Run.
-- Récompense de fidélité : des jetons WikiCS pour chaque jour de connexion, de plus en plus généreuse
-- sur 7 jours. Après le 7e jour, un nouveau cycle commence ; un jour manqué ramène au jour 1.
--
-- Tout est décidé par la base : jour (heure de Paris), série, montant, un seul versement par jour.
-- Hypothèse (comme weekly_rewards.sql) : la table public.profiles a les colonnes id et tokens.

-- Barème du jour 1 au jour 7 (40 jetons par semaine complète). Modifie les nombres puis relance le script.
create or replace function public.daily_reward_schedule()
returns integer[] language sql immutable as $$ select array[2, 3, 4, 5, 6, 8, 12] $$;
grant execute on function public.daily_reward_schedule() to anon, authenticated;

create table if not exists public.daily_streaks (
  user_id uuid primary key references auth.users(id) on delete cascade,
  last_day date,
  streak integer not null default 0,   -- jours consécutifs
  best integer not null default 0      -- record personnel
);
alter table public.daily_streaks enable row level security;   -- aucune policy : accès direct interdit

create or replace function public.claim_daily_reward()
returns json language plpgsql security definer set search_path = public as $$
declare
  me uuid := auth.uid();
  today date := (now() at time zone 'Europe/Paris')::date;
  plan integer[] := public.daily_reward_schedule();
  s public.daily_streaks;
  day_no integer; gain integer := 0; balance integer; state text := 'already';
begin
  if me is null then return json_build_object('status', 'login'); end if;
  if not exists (select 1 from public.profiles where id = me) then return json_build_object('status', 'noprofile'); end if;

  insert into public.daily_streaks (user_id) values (me) on conflict (user_id) do nothing;
  select * into s from public.daily_streaks where user_id = me for update;   -- deux onglets : un seul versement

  if s.last_day is distinct from today then
    s.streak := case when s.last_day = today - 1 then s.streak + 1 else 1 end;
    s.best := greatest(s.best, s.streak);
    gain := plan[(s.streak - 1) % array_length(plan, 1) + 1];
    update public.daily_streaks set last_day = today, streak = s.streak, best = s.best where user_id = me;
    update public.profiles set tokens = tokens + gain where id = me;
    state := 'ok';
  end if;

  day_no := (s.streak - 1) % array_length(plan, 1) + 1;
  select tokens into balance from public.profiles where id = me;
  return json_build_object('status', state, 'streak', s.streak, 'best', s.best, 'day', day_no, 'tokens', gain,
                           'balance', balance, 'schedule', plan);
end $$;

revoke all on function public.claim_daily_reward() from public, anon;
grant execute on function public.claim_daily_reward() to authenticated;
-- À coller dans Supabase → SQL Editor → Run.
-- Récompense en jetons WikiCS : un joueur connecté qui propose une photo reçoit des jetons
-- quand l'admin la valide (onglet « En attente » de moderation.html).
--
-- Sécurité :
--   * l'auteur est enregistré par la base (auth.uid()), jamais envoyé par le navigateur ;
--   * la table des auteurs n'est lisible par personne depuis le site ;
--   * une photo ne rapporte qu'une fois, même si elle est repassée en attente puis validée de nouveau.
-- Photos proposées sans être connecté, ou avant ce script : pas de récompense.
-- Hypothèse (comme weekly_rewards.sql) : la table public.profiles a les colonnes id et tokens.

-- Montant de la récompense : change le 15 ci-dessous puis relance le script.
create or replace function public.photo_reward_amount()
returns integer language sql immutable as $$ select 15 $$;
grant execute on function public.photo_reward_amount() to anon, authenticated;

create table if not exists public.photo_submitters (
  photo_id uuid primary key references public.photos(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  tokens integer,
  rewarded_at timestamptz
);
alter table public.photo_submitters enable row level security;   -- aucune policy : accès direct interdit

create or replace function public.photo_remember_submitter()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is not null then
    insert into public.photo_submitters (photo_id, user_id) values (new.id, auth.uid());
  end if;
  return null;
end $$;

drop trigger if exists photo_submitter on public.photos;
create trigger photo_submitter after insert on public.photos
  for each row execute function public.photo_remember_submitter();

create or replace function public.photo_reward_on_approval()
returns trigger language plpgsql security definer set search_path = public as $$
declare author uuid; amount integer := public.photo_reward_amount();
begin
  update public.photo_submitters s set tokens = amount, rewarded_at = now()
    where s.photo_id = new.id and s.rewarded_at is null
      and exists (select 1 from public.profiles p where p.id = s.user_id)
    returning s.user_id into author;
  if author is not null then
    update public.profiles set tokens = tokens + amount where id = author;
  end if;
  return null;
end $$;

drop trigger if exists photo_reward on public.photos;
create trigger photo_reward after update of approved on public.photos
  for each row when (new.approved and not old.approved)
  execute function public.photo_reward_on_approval();

-- Un joueur connecté doit pouvoir proposer une photo (jusqu'ici, seuls les visiteurs anonymes le pouvaient)
drop policy if exists "proposition de photo connecte" on public.photos;
create policy "proposition de photo connecte" on public.photos
  for insert to authenticated with check (approved = false);

drop policy if exists "envoi de photo connecte" on storage.objects;
create policy "envoi de photo connecte" on storage.objects
  for insert to authenticated with check (bucket_id = 'photos');

revoke all on function public.photo_remember_submitter() from public, anon, authenticated;
revoke all on function public.photo_reward_on_approval() from public, anon, authenticated;
