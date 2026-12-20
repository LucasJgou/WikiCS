-- Quêtes à paliers (3 maximum) : les paliers 1 et 2 donnent des jetons, le dernier débloque l’icône.
-- Prérequis : quetes.sql (+ comptes*.sql) déjà appliqués. Migration appliquée en direct sous le nom « quetes_paliers ».
create table if not exists public.quest_tiers (
  quest_id text not null references public.quests(id) on delete cascade,
  tier smallint not null check (tier between 1 and 3),
  target integer not null check (target > 0),
  reward integer not null check (reward >= 0),
  primary key (quest_id, tier)
);
create table if not exists public.user_quest_tiers (
  user_id uuid not null references public.profiles(id) on delete cascade,
  quest_id text not null,
  tier smallint not null,
  claimed_at timestamptz not null default now(),
  primary key (user_id, quest_id, tier),
  foreign key (quest_id, tier) references public.quest_tiers(quest_id, tier) on delete cascade
);
alter table public.quest_tiers enable row level security;
alter table public.user_quest_tiers enable row level security;
revoke all on public.quest_tiers, public.user_quest_tiers from anon, authenticated;

insert into public.quest_tiers (quest_id, tier, target, reward) values
 ('multi',1,1,10),('multi',2,5,25),('multi',3,15,0),
 ('marathon',1,3,10),('marathon',2,6,20),('marathon',3,10,0),
 ('streak7',1,3,15),('streak7',2,5,25),('streak7',3,7,0),
 ('series',1,2,10),('series',2,3,20),('series',3,5,0),
 ('lynx',1,1,20),('lynx',2,3,40),('lynx',3,5,0),
 ('champion',1,1,40),('champion',2,2,80),('champion',3,3,0),
 ('allrar',1,3,30),('allrar',2,4,60),('allrar',3,5,0),
 ('full_commune',1,100,40),('full_commune',2,300,100),('full_commune',3,500,0),
 ('full_peu_commune',1,20,40),('full_peu_commune',2,40,80),('full_peu_commune',3,55,0),
 ('full_rare',1,20,40),('full_rare',2,40,80),('full_rare',3,60,0),
 ('full_epique',1,3,60),('full_epique',2,6,120),('full_epique',3,10,0),
 ('full_legendaire',1,1,100),('full_legendaire',2,2,200),('full_legendaire',3,3,0),
 ('full_secrete',1,1,150),('full_secrete',2,999,0)      -- 999 : « toutes », plafonné au nombre de cartes Secrètes existantes
on conflict (quest_id, tier) do update set target = excluded.target, reward = excluded.reward;

-- Joueurs ayant déjà réclamé l'ancienne quête : icône conservée, tous les paliers marqués reçus (pas de jetons en plus)
insert into public.user_quest_tiers (user_id, quest_id, tier)
  select uq.user_id, uq.quest_id, t.tier from public.user_quests uq join public.quest_tiers t on t.quest_id = uq.quest_id
on conflict do nothing;

update public.quests set title = v.title, description = v.descr from (values
 ('multi','Esprit d’équipe','Terminer des parties multijoueur'),
 ('marathon','Marathon','Terminer plusieurs parties dans la même journée'),
 ('streak7','Assidu','Jouer plusieurs jours de suite'),
 ('series','Série de feu','Enchaîner des parties (solo ou compétitif) à plus de 23 000 points'),
 ('lynx','Œil de lynx','Faire plus de 24 000 points sur des parties solo ou compétitives'),
 ('champion','Champion','Finir 1er du classement compétitif de plusieurs semaines'),
 ('allrar','Collectionneur','Posséder une carte de chaque rareté, de Commune à Légendaire'),
 ('full_commune','Communes','Posséder des cartes Communes différentes'),
 ('full_peu_commune','Peu communes','Posséder des cartes Peu communes différentes'),
 ('full_rare','Rares','Posséder des cartes Rares différentes'),
 ('full_epique','Épiques','Posséder des cartes Épiques différentes'),
 ('full_legendaire','Légendaires','Posséder des cartes Légendaires différentes'),
 ('full_secrete','Secrètes','Posséder des cartes Secrètes')
) as v(id, title, descr) where quests.id = v.id;

-- Progression brute (non plafonnée) ; « catalog » = nombre de cartes de la rareté pour les quêtes de collection
drop function if exists public.quest_progress(uuid);
create function public.quest_progress(p_user uuid)
returns table (quest_id text, progress integer, catalog integer) language sql stable security definer set search_path = public as $$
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
  select v.quest_id, coalesce(v.progress, 0)::integer, null::integer from v
  union all
  select q.id, count(*) filter (where o.has)::integer, count(o.id)::integer
  from public.quests q left join owned o on q.id = 'full_' || o.rarity
  where q.id like 'full\_%' group by q.id
$$;

-- Paliers d'un joueur, avec cible réelle (plafonnée au catalogue), progression et état « réclamé »
create or replace function public.quest_tiers_of(p_user uuid)
returns table (quest_id text, tier smallint, target integer, reward integer, progress integer, claimed boolean)
language sql stable security definer set search_path = public as $$
  select t.quest_id, t.tier, least(t.target, greatest(coalesce(p.catalog, t.target), 1))::integer, t.reward,
         p.progress, u.tier is not null
  from public.quest_tiers t
  join public.quest_progress(p_user) p on p.quest_id = t.quest_id
  left join public.user_quest_tiers u on u.user_id = p_user and u.quest_id = t.quest_id and u.tier = t.tier
$$;

create or replace function public.quest_status()
returns json language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); found_secret boolean;
begin
  if not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  found_secret := exists (select 1 from public.collection col join public.cards c on c.id = col.card_id
                          where col.user_id = me and col.qty > 0 and c.rarity = 'secrete');
  return (
    with ts as (select * from public.quest_tiers_of(me)),
    agg as (select quest_id, max(progress) as progress, bool_and(claimed) as all_claimed,
                   json_agg(json_build_object('n', tier, 'target', target, 'reward', reward, 'reached', progress >= target, 'claimed', claimed) order by tier) as tiers
            from ts group by quest_id),
    nxt as (select distinct on (quest_id) quest_id, tier, target, reward from ts where not claimed order by quest_id, tier),
    fin as (select distinct on (quest_id) quest_id, target, reward from ts order by quest_id, tier desc)
    -- reward / target / done / claimed décrivent le PROCHAIN palier : l'ancienne page continue ainsi de fonctionner
    select json_agg(json_build_object('id', q.id, 'icon', q.icon, 'tier', q.tier, 'title', q.title, 'description', q.description,
        'reward', coalesce(nxt.reward, fin.reward), 'target', coalesce(nxt.target, fin.target),
        'progress', least(agg.progress, coalesce(nxt.target, fin.target)),
        'done', agg.progress >= coalesce(nxt.target, fin.target) and not agg.all_claimed,
        'claimed', agg.all_claimed, 'next_tier', nxt.tier, 'tiers', agg.tiers,
        'equipped', pr.equipped_quest is not distinct from q.id) order by q.sort)
    from public.quests q
    join agg on agg.quest_id = q.id
    join fin on fin.quest_id = q.id
    left join nxt on nxt.quest_id = q.id
    join public.profiles pr on pr.id = me
    where q.id <> 'full_secrete' or found_secret or agg.all_claimed
  );
end $$;

-- Réclame le plus bas palier atteint et non encore reçu. Les paliers donnent des jetons ; le dernier débloque l'icône.
create or replace function public.claim_quest(p_quest text)
returns integer language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); nx record; last_tier smallint;
begin
  perform 1 from public.profiles where id = me for no key update;
  if not found then raise exception 'connexion requise'; end if;
  select * into nx from public.quest_tiers_of(me) t where t.quest_id = p_quest and not t.claimed order by t.tier limit 1;
  if not found then raise exception 'recompense deja recue'; end if;
  if nx.progress < nx.target then raise exception 'quete non terminee'; end if;
  insert into public.user_quest_tiers (user_id, quest_id, tier) values (me, p_quest, nx.tier);
  select max(tier) into last_tier from public.quest_tiers where quest_id = p_quest;
  if nx.tier = last_tier then insert into public.user_quests (user_id, quest_id) values (me, p_quest) on conflict do nothing; end if;
  if nx.reward > 0 then update public.profiles set tokens = tokens + nx.reward where id = me; end if;
  return nx.reward;
end $$;

revoke all on function public.quest_progress(uuid), public.quest_tiers_of(uuid) from public, anon, authenticated;
revoke all on function public.quest_status(), public.claim_quest(text) from public, anon;
grant execute on function public.quest_status(), public.claim_quest(text) to authenticated;
