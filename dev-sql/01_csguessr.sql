-- À coller dans Supabase → SQL Editor → Run

create table public.photos (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  lat double precision not null check (lat between 48.69 and 48.73),
  lng double precision not null check (lng between 2.14 and 2.20),
  path text not null,
  approved boolean not null default false
);

alter table public.photos enable row level security;

-- Tout le monde lit uniquement les photos validées
create policy "lecture des photos validees" on public.photos
  for select to anon using (approved = true);

-- Tout le monde peut proposer une photo, mais jamais déjà validée
create policy "proposition de photo" on public.photos
  for insert to anon with check (approved = false);

-- Dossier de stockage public en lecture, 1,5 Mo max, JPEG uniquement
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('photos', 'photos', true, 1500000, array['image/jpeg']);

create policy "envoi de photo" on storage.objects
  for insert to anon with check (bucket_id = 'photos');
-- À coller dans Supabase → SQL Editor → Run (en plus de setup.sql)

create table public.scores (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  pseudo text not null check (char_length(pseudo) between 1 and 16),
  score integer not null check (score between 0 and 25000)   -- 5 manches x 5000 points
);

create index scores_score_idx on public.scores (score desc);

alter table public.scores enable row level security;

-- Tout le monde peut lire le classement
create policy "lecture des scores" on public.scores
  for select to anon using (true);

-- Tout le monde peut ajouter un score (pseudo et score bornés par les contraintes ci-dessus)
create policy "ajout de score" on public.scores
  for insert to anon with check (true);
-- À coller dans Supabase → SQL Editor → Run (une seule fois).
-- Crée une « vue » qui ne garde que le meilleur score de chaque joueur
-- (« Marie », « marie » et « MARIE » comptent pour le même joueur).
-- La table « scores » n'est pas modifiée : tous les scores restent enregistrés.

create or replace view public.scores_best
with (security_invoker = true) as
select distinct on (lower(btrim(pseudo)))
  lower(btrim(pseudo)) as key,
  pseudo,
  score,
  created_at
from public.scores
order by lower(btrim(pseudo)), score desc, created_at asc;

grant select on public.scores_best to anon;
-- À coller dans Supabase → SQL Editor → Run (une seule fois), pour activer le CLASSEMENT DU MODE COMPÉTITIF.
-- Sans ce script, le mode compétitif fonctionne mais son classement reste dans le navigateur de chaque joueur.
--
-- Principe : chaque score est rangé dans la semaine où il a été joué. Une semaine commence le lundi à 00:00
-- (heure de Paris). Le classement affiché ne regarde que la semaine en cours : il repart donc de zéro chaque lundi,
-- sans rien supprimer. Les semaines passées restent en base (le jeu affiche le podium de la semaine dernière).

create table public.scores_comp (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  -- Rempli par la base, jamais par le navigateur : lundi de la semaine en cours, à Paris
  week_start date not null default (date_trunc('week', now() at time zone 'Europe/Paris'))::date,
  pseudo text not null check (char_length(pseudo) between 1 and 16),
  score integer not null check (score between 0 and 25000)   -- 5 manches x 5000 points
);

create index scores_comp_week_idx on public.scores_comp (week_start, score desc);

alter table public.scores_comp enable row level security;

-- Tout le monde peut lire le classement
create policy "lecture des scores competitifs" on public.scores_comp
  for select to anon using (true);

-- Tout le monde peut ajouter un score, mais uniquement dans la semaine en cours
create policy "ajout de score competitif" on public.scores_comp
  for insert to anon
  with check (week_start = (date_trunc('week', now() at time zone 'Europe/Paris'))::date);

-- « Vue » : le meilleur score de chaque joueur pour la semaine en cours uniquement
-- (« Marie », « marie » et « MARIE » comptent pour le même joueur).
create or replace view public.scores_comp_best
with (security_invoker = true) as
select distinct on (lower(btrim(pseudo)))
  lower(btrim(pseudo)) as key,
  pseudo,
  score,
  created_at
from public.scores_comp
where week_start = (date_trunc('week', now() at time zone 'Europe/Paris'))::date
order by lower(btrim(pseudo)), score desc, created_at asc;

grant select on public.scores_comp_best to anon;
-- À coller dans Supabase → SQL Editor → Run (une seule fois). FACULTATIF.
-- Crée l'historique des parties multijoueur : le bouton « Sauvegarder dans l'historique » écrit une ligne ici.
-- Sans ce script, le multijoueur fonctionne quand même : la partie est alors gardée dans le navigateur du joueur.
-- Rien n'est écrit pendant la partie elle-même : les scores en direct ne passent que par Supabase Realtime (aucune table).

create table public.multi_games (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  code text not null check (char_length(code) between 4 and 6),
  finished_at timestamptz not null,
  rounds integer not null check (rounds between 1 and 20),
  -- [{ "pseudo": "Marie", "total": 18200, "rounds": [5000, 4100, ...] }, ...]
  players jsonb not null check (
    jsonb_typeof(players) = 'array'
    and jsonb_array_length(players) between 1 and 12
    and pg_column_size(players) < 4000
  ),
  -- Tous les joueurs d'une partie envoient la même ligne : la 2e est ignorée
  unique (code, finished_at)
);

create index multi_games_finished_idx on public.multi_games (finished_at desc);

alter table public.multi_games enable row level security;

-- Tout le monde peut lire l'historique
create policy "lecture de l'historique" on public.multi_games
  for select to anon using (true);

-- Tout le monde peut ajouter une partie (les contraintes ci-dessus bornent le contenu)
create policy "ajout d'une partie" on public.multi_games
  for insert to anon with check (true);
-- À coller dans Supabase → SQL Editor → Run
-- 1) Remplace admin@example.com (5 fois) par l'adresse du compte admin que tu crées dans
--    Authentication → Users → Add user. Écris-la en minuscules.
-- 2) Seul ce compte pourra voir les photos en attente, les valider et les supprimer.

create policy "admin lit toutes les photos" on public.photos
  for select to authenticated
  using ((auth.jwt() ->> 'email') = 'admin@example.com');

create policy "admin modifie les photos" on public.photos
  for update to authenticated
  using ((auth.jwt() ->> 'email') = 'admin@example.com')
  with check ((auth.jwt() ->> 'email') = 'admin@example.com');

create policy "admin supprime les photos" on public.photos
  for delete to authenticated
  using ((auth.jwt() ->> 'email') = 'admin@example.com');

create policy "admin lit le stockage" on storage.objects
  for select to authenticated
  using (bucket_id = 'photos' and (auth.jwt() ->> 'email') = 'admin@example.com');

create policy "admin supprime du stockage" on storage.objects
  for delete to authenticated
  using (bucket_id = 'photos' and (auth.jwt() ->> 'email') = 'admin@example.com');
