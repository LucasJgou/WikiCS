-- Plafond, récompenses, cartes secrètes, icônes à niveaux, scores liés aux comptes, pseudos.
-- Prérequis : quetes.sql, marche.sql, scores_competitive.sql (CSguessr), daily_boosters.sql (CSguessr).
-- Cette étape reste compatible avec l'ancien site. Une fois le nouveau site en ligne : comptes_final.sql.

-- 1. Plafond : 600 jetons gagnés en jouant, par jour -------------------------------------------
create or replace function public.claim_tokens(p_score integer)
returns integer language plpgsql security definer set search_path = public as $$
declare
  uid uuid := auth.uid();
  p public.profiles%rowtype;
  g integer;
begin
  if uid is null then raise exception 'non connecté'; end if;
  select * into p from public.profiles where id = uid for update;
  if p.day <> current_date then p.earned_today := 0; end if;
  g := least(greatest(p_score, 0), 25000) / 1000;
  g := greatest(least(g, 600 - p.earned_today), 0);   -- plafond : 600 jetons par jour
  update public.profiles
    set tokens = tokens + g, earned_today = p.earned_today + g, day = current_date
    where id = uid;
  return g;
end $$;

-- 2. Récompense journalière : 10 le 1er jour, +5 par jour, 100 au maximum ----------------------
create or replace function public.daily_reward_amount(p_day integer)
returns integer language sql immutable set search_path = public as $$ select least(10 + (greatest(p_day, 1) - 1) * 5, 100) $$;

-- 3. Cartes secrètes : invisibles tant qu'on n'en possède pas, jamais vendables -----------------
create or replace function public.owns_card(p_card uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.collection where user_id = auth.uid() and card_id = p_card and qty > 0)
$$;
revoke all on function public.owns_card(uuid) from public;
grant execute on function public.owns_card(uuid) to anon, authenticated;
alter policy "cartes validees visibles" on public.cards
  using (approved = true and (rarity <> 'secrete' or public.owns_card(id)));

create or replace function public.market_check_secret()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if exists (select 1 from public.cards where id = new.card_id and rarity = 'secrete') then
    raise exception 'les cartes secretes ne sont pas vendables'; end if;
  return new;
end $$;
revoke all on function public.market_check_secret() from public, anon, authenticated;
create trigger auctions_no_secret before insert on public.auctions
  for each row execute function public.market_check_secret();

-- 4. Quêtes : un niveau d'icône par difficulté ; la quête secrète reste cachée ------------------
alter table public.quests add column tier text not null default 'bronze'
  check (tier in ('bronze', 'argent', 'or', 'legendaire'));
update public.quests set tier = case
  when id in ('multi', 'marathon') then 'bronze'
  when id in ('streak7', 'lynx') then 'argent'
  when id in ('series', 'champion', 'full_commune', 'full_peu_commune', 'full_rare') then 'or'
  else 'legendaire' end;
update public.quests set description = 'Posséder une carte de chaque rareté, de Commune à Légendaire', target = 5
  where id = 'allrar';

create or replace function public.quest_progress(p_user uuid)
returns table (quest_id text, progress integer, target integer) language sql stable security definer set search_path = public as $$
  with g as (select *, (finished_at at time zone 'Europe/Paris')::date as d from public.games where user_id = p_user),
  days as (select d, d - (row_number() over (order by d))::int as grp from (select distinct d from g) x),
  seq as (select score > 23000 as ok,
                 row_number() over (order by finished_at, id) - row_number() over (partition by score > 23000 order by finished_at, id) as grp
          from g where mode <> 'multi'),
  owned as (select c.rarity, c.id, col.card_id is not null as has
            from public.cards c left join public.collection col on col.card_id = c.id and col.user_id = p_user where c.approved),
  champ as (
    select 1 from (
      select distinct on (week_start) week_start, lower(btrim(pseudo)) as k, score
      from public.scores_comp where week_start < (date_trunc('week', now() at time zone 'Europe/Paris'))::date
      order by week_start, score desc, created_at
    ) w
    join public.profiles p on p.id = p_user and lower(p.pseudo) = w.k
    -- le score gagnant doit aussi avoir été joué avec ce compte, la même semaine
    where exists (select 1 from g where g.mode = 'competitive' and g.score = w.score and date_trunc('week', g.d)::date = w.week_start)
  ),
  v(quest_id, progress) as (
    select 'multi', (select count(*) from g where mode = 'multi')
    union all select 'marathon', (select max(n) from (select count(*) n from g group by d) x)
    union all select 'streak7', (select max(n) from (select count(*) n from days group by grp) x)
    union all select 'series', (select max(n) from (select count(*) n from seq where ok group by grp) x)
    union all select 'lynx', (select count(*) from g where mode <> 'multi' and score > 24000)
    union all select 'champion', (select count(*) from champ)
    union all select 'allrar', (select count(distinct rarity) from owned where has and rarity <> 'secrete')
  )
  select q.id, least(coalesce(v.progress, 0), q.target)::integer, q.target
  from public.quests q join v on v.quest_id = q.id
  union all
  -- Communes : palier fixe (le catalogue est trop grand pour tout exiger) ; autres raretés : catalogue complet
  select q.id,
         case when q.id = 'full_commune' then least(count(*) filter (where o.has), q.target) else count(*) filter (where o.has) end::integer,
         case when q.id = 'full_commune' then q.target else greatest(count(o.id), 1) end::integer
  from public.quests q left join owned o on q.id = 'full_' || o.rarity
  where q.id like 'full\_%' group by q.id, q.target
$$;

create or replace function public.quest_status()
returns json language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); found_secret boolean;
begin
  if not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  found_secret := exists (select 1 from public.collection col join public.cards c on c.id = col.card_id
                          where col.user_id = me and col.qty > 0 and c.rarity = 'secrete');
  return (select json_agg(json_build_object('id', q.id, 'icon', q.icon, 'tier', q.tier, 'title', q.title, 'description', q.description,
      'reward', q.reward, 'progress', p.progress, 'target', p.target, 'done', p.progress >= p.target,
      'claimed', u.quest_id is not null, 'equipped', pr.equipped_quest is not distinct from q.id) order by q.sort)
    from public.quests q
    join public.quest_progress(me) p on p.quest_id = q.id
    join public.profiles pr on pr.id = me
    left join public.user_quests u on u.user_id = me and u.quest_id = q.id
    where q.id <> 'full_secrete' or found_secret or u.quest_id is not null);
end $$;

-- Public : pseudo -> icône équipée et son niveau
create or replace function public.player_badges()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_object_agg(lower(p.pseudo), json_build_object('i', coalesce(q.icon, '👤'), 't', coalesce(q.tier, 'base'))), '{}'::json)
  from public.profiles p left join public.quests q on q.id = p.equipped_quest
$$;
grant execute on function public.player_badges() to anon, authenticated;

-- 5. Pseudos uniques et filtrés ------------------------------------------------------------------
create unique index profiles_pseudo_unique on public.profiles (lower(pseudo));
alter table public.profiles add column pseudo_changed_at timestamptz;
alter table public.profiles add column last_score_at timestamptz;

-- word : en minuscules ; whole = true : le mot doit être isolé (évite de bloquer « technique » ou « Nazim »)
create table public.banned_words (word text primary key, whole boolean not null);
alter table public.banned_words enable row level security;
revoke all on public.banned_words from anon, authenticated;
insert into public.banned_words (word, whole) select w, false from unnest(array[
  'merde','putain','connard','connasse','conard','salope','salaud','encule','enkule','batard','niquer','niketa','niqueta','niktamere','nikmouk',
  'filsdepute','salepute','trouduc','couille','branleur','tapette','negro','nigger','nigga','bougnoul','youpin','hitler','porno',
  'penis','vagin','fuck','bitch','whore','pedophil','terroris','daesh','jihad','genocide','suicide','violeur',
  'admin','moderat','csguessr','wikics','wikimaster']) w;
insert into public.banned_words (word, whole) select w, true from unnest(array[
  'con','cons','conne','cul','pd','tg','fdp','ntm','nique','nik','pute','putes','pede','pedo','bite','bites','chatte','viol','sexe','sex','porn',
  'zizi','niker','nazi','nazis','negre','kkk','isis','dick','shit','rape','cunt','bot','root','modo','systeme','system','staff','support','invite','anonyme']) w
  on conflict do nothing;

create or replace function public.pseudo_ok(p text)
returns boolean language sql stable security definer set search_path = public as $$
  with v as (select lower(coalesce(p, '')) as raw),
  f as (
    select raw,
           translate(raw, '013457', 'oieast') as leet          -- m3rd3 -> merde
    from v),
  forms(s) as (
    select replace(raw, '_', '') from f
    union select replace(leet, '_', '') from f
    union select regexp_replace(replace(leet, '_', ''), '(.)\1{2,}', '\1', 'g') from f      -- meeerde -> merde
    union select regexp_replace(raw, '[^a-z]', '', 'g') from f),
  tokens(t) as (
    select unnest(regexp_split_to_array(raw, '[^a-z]+')) from f
    union select unnest(regexp_split_to_array(leet, '[^a-z]+')) from f
    union select regexp_replace(raw, '[^a-z]', '', 'g') from f
    union select regexp_replace(leet, '[^a-z]', '', 'g') from f)
  select not exists (
    select 1 from public.banned_words b
    where case when b.whole then exists (select 1 from tokens where t = b.word)
               else exists (select 1 from forms where position(b.word in s) > 0) end)
$$;
revoke all on function public.pseudo_ok(text) from public, anon, authenticated;

-- Renvoie null si le pseudo est disponible, sinon 'format', 'interdit' ou 'pris'
create or replace function public.pseudo_check(p text)
returns text language sql stable security definer set search_path = public as $$
  select case
    when coalesce(p, '') !~ '^[A-Za-z0-9_]{3,16}$' then 'format'
    when not public.pseudo_ok(p) then 'interdit'
    when exists (select 1 from public.profiles where lower(pseudo) = lower(p) and id is distinct from auth.uid()) then 'pris'
  end
$$;
grant execute on function public.pseudo_check(text) to anon, authenticated;

create or replace function public.new_user()
returns trigger language plpgsql security definer set search_path = public as $$
declare p text := new.raw_user_meta_data ->> 'pseudo';
begin
  if p is not null and not public.pseudo_ok(p) then raise exception 'pseudo refuse'; end if;
  insert into public.profiles (id, pseudo) values (new.id, p);
  return new;
end $$;

-- 6. Scores liés aux comptes ----------------------------------------------------------------------
alter table public.scores add column user_id uuid references public.profiles(id) on delete set null;
alter table public.scores_comp add column user_id uuid references public.profiles(id) on delete set null;
update public.scores s set user_id = p.id from public.profiles p where lower(p.pseudo) = lower(btrim(s.pseudo));
update public.scores_comp s set user_id = p.id from public.profiles p where lower(p.pseudo) = lower(btrim(s.pseudo));
create index scores_user_idx on public.scores (user_id);
create index scores_comp_user_idx on public.scores_comp (user_id);
-- un envoi anonyme ne peut pas se faire passer pour un compte
alter policy "ajout de score" on public.scores with check (user_id is null);
alter policy "ajout de score competitif" on public.scores_comp
  with check (user_id is null and week_start = (date_trunc('week', now() at time zone 'Europe/Paris'))::date);

create table public.scores_archive (
  board text not null, id uuid not null, pseudo text not null, score integer not null,
  created_at timestamptz not null, week_start date, user_id uuid,
  archived_at timestamptz not null default now(), primary key (board, id)
);
alter table public.scores_archive enable row level security;
revoke all on public.scores_archive from anon, authenticated;

-- Conserve les 30 meilleurs scores de chaque classement, plus le meilleur de chaque compte.
-- Les scores d'invités ne sont jamais retirés. Tout score retiré est copié dans scores_archive.
create or replace function public.prune_scores()
returns integer language plpgsql security definer set search_path = public as $$
declare n integer; m integer;
begin
  perform pg_advisory_xact_lock(hashtext('scores'));
  with r as (
    select id, user_id, row_number() over (order by score desc, created_at, id) as overall,
           row_number() over (partition by user_id order by score desc, created_at, id) as mine
    from public.scores),
  gone as (delete from public.scores s using r where r.id = s.id and r.user_id is not null and r.overall > 30 and r.mine > 1 returning s.*)
  insert into public.scores_archive (board, id, pseudo, score, created_at, user_id)
  select 'classique', id, pseudo, score, created_at, user_id from gone;
  get diagnostics n = row_count;
  with r as (
    select id, user_id, row_number() over (partition by week_start order by score desc, created_at, id) as overall,
           row_number() over (partition by week_start, user_id order by score desc, created_at, id) as mine
    from public.scores_comp),
  gone as (delete from public.scores_comp s using r where r.id = s.id and r.user_id is not null and r.overall > 30 and r.mine > 1 returning s.*)
  insert into public.scores_archive (board, id, pseudo, score, created_at, week_start, user_id)
  select 'competitif', id, pseudo, score, created_at, week_start, user_id from gone;
  get diagnostics m = row_count;
  return n + m;
end $$;
revoke all on function public.prune_scores() from public, anon, authenticated;

-- Classement affiché : le top 30 (plusieurs scores par joueur possibles) puis le meilleur de chacun des autres
create view public.board_classic with (security_invoker = true) as
  select id, pseudo, score, created_at, user_id is not null as member from (
    select *, row_number() over (order by score desc, created_at, id) as overall,
           row_number() over (partition by coalesce(user_id::text, 'invite:' || lower(btrim(pseudo))) order by score desc, created_at, id) as mine
    from public.scores) r
  where overall <= 30 or mine = 1;
create view public.board_comp with (security_invoker = true) as
  select id, pseudo, score, created_at, user_id is not null as member from (
    select *, row_number() over (order by score desc, created_at, id) as overall,
           row_number() over (partition by coalesce(user_id::text, 'invite:' || lower(btrim(pseudo))) order by score desc, created_at, id) as mine
    from public.scores_comp where week_start = (date_trunc('week', now() at time zone 'Europe/Paris'))::date) r
  where overall <= 30 or mine = 1;
grant select on public.board_classic, public.board_comp to anon, authenticated;
-- les joueurs connectés lisent les classements avec leur jeton
create policy "lecture des scores connectes" on public.scores for select to authenticated using (true);
create policy "lecture des scores competitifs connectes" on public.scores_comp for select to authenticated using (true);
grant select on public.scores, public.scores_comp, public.scores_best, public.scores_comp_best to authenticated;

-- Seule façon d'enregistrer un score avec le nouveau site : le pseudo est celui du compte
create or replace function public.submit_score(p_mode text, p_score integer)
returns uuid language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); name text; last timestamptz; new_id uuid;
begin
  select pseudo, last_score_at into name, last from public.profiles where id = me for no key update;
  if name is null then raise exception 'connexion requise'; end if;
  if p_mode is null or p_mode not in ('solo', 'competitive') then raise exception 'mode invalide'; end if;
  if p_score is null or p_score not between 0 and 25000 then raise exception 'score invalide'; end if;
  perform pg_advisory_xact_lock(hashtext('scores'));
  -- frein anti-abus (la date est gardée sur le profil : le score précédent a pu être retiré aussitôt)
  if last > clock_timestamp() - interval '20 seconds' then raise exception 'partie trop rapprochee'; end if;
  update public.profiles set last_score_at = clock_timestamp() where id = me;
  if p_mode = 'solo' then
    insert into public.scores (pseudo, score, user_id, created_at) values (name, p_score, me, clock_timestamp()) returning id into new_id;
  else
    insert into public.scores_comp (pseudo, score, user_id, created_at) values (name, p_score, me, clock_timestamp()) returning id into new_id;
  end if;
  perform public.prune_scores();
  return new_id;
end $$;
revoke all on function public.submit_score(text, integer) from public, anon;
grant execute on function public.submit_score(text, integer) to authenticated;

-- 7. Profil et changement de pseudo ----------------------------------------------------------------
create or replace function public.my_account()
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('pseudo', pseudo, 'tokens', tokens,
    'next_change', case when pseudo_changed_at > now() - interval '30 days' then pseudo_changed_at + interval '30 days' end)
  from public.profiles where id = auth.uid()
$$;
revoke all on function public.my_account() from public, anon;
grant execute on function public.my_account() to authenticated;

-- Le pseudo sert aussi d'identifiant de connexion (pseudo@users.wikimaster.app) : les deux changent ensemble
create or replace function public.change_pseudo(p_new text)
returns text language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); p public.profiles%rowtype; why text; mail text; old_mail text;
begin
  select * into p from public.profiles where id = me for update;
  if not found then raise exception 'connexion requise'; end if;
  if p_new = p.pseudo then raise exception 'c''est deja ton pseudo'; end if;
  if p.pseudo_changed_at > now() - interval '30 days' then raise exception 'un seul changement tous les 30 jours'; end if;
  why := public.pseudo_check(p_new);
  if why = 'format' then raise exception 'pseudo : 3 a 16 lettres, chiffres ou _'; end if;
  if why = 'interdit' then raise exception 'ce pseudo n''est pas autorise'; end if;
  if why = 'pris' then raise exception 'ce pseudo est deja pris'; end if;
  mail := lower(p_new) || '@users.wikimaster.app';
  select email into old_mail from auth.users where id = me;
  if old_mail not like '%@users.wikimaster.app' then raise exception 'changement impossible pour ce compte'; end if;
  if exists (select 1 from auth.users where lower(email) = mail and id <> me) then raise exception 'ce pseudo est deja pris'; end if;
  update public.profiles set pseudo = p_new, pseudo_changed_at = now() where id = me;
  update auth.users set email = mail,
         raw_user_meta_data = coalesce(raw_user_meta_data, '{}'::jsonb)
           || jsonb_build_object('pseudo', p_new)
           || case when raw_user_meta_data ? 'email' then jsonb_build_object('email', mail) else '{}'::jsonb end
   where id = me;
  update auth.identities set identity_data = identity_data || jsonb_build_object('email', mail) where user_id = me and provider = 'email';
  update public.scores set pseudo = p_new where user_id = me;
  update public.scores_comp set pseudo = p_new where user_id = me;
  return p_new;
exception when unique_violation then raise exception 'ce pseudo est deja pris';
end $$;
revoke all on function public.change_pseudo(text) from public, anon;
grant execute on function public.change_pseudo(text) to authenticated;

select public.prune_scores();
