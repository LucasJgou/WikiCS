-- Quêtes et icônes. Prérequis : profiles, cards, collection, scores_comp.
create table public.games (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  mode text not null check (mode in ('solo','competitive','multi')),
  score integer not null check (score between 0 and 200000),
  finished_at timestamptz not null default now(),
  check (mode = 'multi' or score <= 25000)
);
create index games_user_idx on public.games (user_id, finished_at);

create table public.quests (
  id text primary key, sort integer not null, icon text not null, title text not null,
  description text not null, reward integer not null check (reward >= 0), target integer not null check (target > 0)
);
insert into public.quests (id, sort, icon, title, description, reward, target) values
 ('multi',1,'🤝','Esprit d’équipe','Terminer une partie multijoueur',10,1),
 ('marathon',2,'🏃','Marathon','Terminer 10 parties dans la même journée',25,10),
 ('streak7',3,'🔥','Assidu','Jouer 7 jours de suite',30,7),
 ('series',4,'🎯','Série de feu','5 parties d’affilée (solo ou compétitif) à plus de 23 000 points',20,5),
 ('lynx',5,'🦅','Œil de lynx','Plus de 24 000 points sur une partie solo ou compétitive',60,1),
 ('champion',6,'👑','Champion','Finir 1er du classement compétitif d’une semaine',80,1),
 ('allrar',7,'💎','Collectionneur','Posséder une carte de chacune des 6 raretés',100,6),
 ('full_commune',8,'🪨','500 Communes','Posséder 500 cartes Communes différentes',200,500),
 ('full_peu_commune',9,'🍀','Toutes les Peu communes','Posséder toutes les cartes Peu communes',200,1),
 ('full_rare',10,'🔷','Toutes les Rares','Posséder toutes les cartes Rares',200,1),
 ('full_epique',11,'🔮','Toutes les Épiques','Posséder toutes les cartes Épiques',200,1),
 ('full_legendaire',12,'🏆','Toutes les Légendaires','Posséder toutes les cartes Légendaires',200,1),
 ('full_secrete',13,'🗝️','Toutes les Secrètes','Posséder toutes les cartes Secrètes',200,1);

create table public.user_quests (
  user_id uuid not null references public.profiles(id) on delete cascade,
  quest_id text not null references public.quests(id),
  claimed_at timestamptz not null default now(),
  primary key (user_id, quest_id)
);
alter table public.profiles add column if not exists equipped_quest text references public.quests(id);

alter table public.games enable row level security;
alter table public.quests enable row level security;
alter table public.user_quests enable row level security;
revoke all on public.games, public.quests, public.user_quests from anon, authenticated;

create or replace function public.record_game(p_mode text, p_score integer)
returns void language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  perform 1 from public.profiles where id = me for no key update;
  if not found then raise exception 'connexion requise'; end if;
  -- Frein anti-abus : une partie réelle dure plus de 20 secondes.
  if exists (select 1 from public.games where user_id = me and finished_at > clock_timestamp() - interval '20 seconds') then
    raise exception 'partie trop rapprochee'; end if;
  insert into public.games (user_id, mode, score, finished_at) values (me, p_mode, p_score, clock_timestamp());
end $$;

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
    union all select 'allrar', (select count(distinct rarity) from owned where has)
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
declare me uuid := auth.uid();
begin
  if not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  return (select json_agg(json_build_object('id', q.id, 'icon', q.icon, 'title', q.title, 'description', q.description,
      'reward', q.reward, 'progress', p.progress, 'target', p.target, 'done', p.progress >= p.target,
      'claimed', u.quest_id is not null, 'equipped', pr.equipped_quest is not distinct from q.id) order by q.sort)
    from public.quests q
    join public.quest_progress(me) p on p.quest_id = q.id
    join public.profiles pr on pr.id = me
    left join public.user_quests u on u.user_id = me and u.quest_id = q.id);
end $$;

create or replace function public.claim_quest(p_quest text)
returns integer language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); gain integer;
begin
  perform 1 from public.profiles where id = me for no key update;
  if not found then raise exception 'connexion requise'; end if;
  if not exists (select 1 from public.quest_progress(me) p where p.quest_id = p_quest and p.progress >= p.target) then
    raise exception 'quete non terminee'; end if;
  insert into public.user_quests (user_id, quest_id) values (me, p_quest) on conflict do nothing;
  if not found then raise exception 'recompense deja recue'; end if;
  select reward into gain from public.quests where id = p_quest;
  update public.profiles set tokens = tokens + gain where id = me;
  return gain;
end $$;

create or replace function public.equip_icon(p_quest text)
returns void language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if p_quest is not null and not exists (select 1 from public.user_quests where user_id = me and quest_id = p_quest) then
    raise exception 'icone non obtenue'; end if;
  update public.profiles set equipped_quest = p_quest where id = me;
  if not found then raise exception 'connexion requise'; end if;
end $$;

-- Public : uniquement l'association pseudo -> icône équipée
create or replace function public.pseudo_icons()
returns json language sql stable security definer set search_path = public as $$
  select coalesce(json_object_agg(lower(p.pseudo), q.icon), '{}'::json)
  from public.profiles p join public.quests q on q.id = p.equipped_quest
$$;

revoke all on function public.quest_progress(uuid) from public, anon, authenticated;
revoke all on function public.record_game(text, integer), public.quest_status(), public.claim_quest(text), public.equip_icon(text) from public, anon;
grant execute on function public.record_game(text, integer), public.quest_status(), public.claim_quest(text), public.equip_icon(text) to authenticated;
grant execute on function public.pseudo_icons() to anon, authenticated;
