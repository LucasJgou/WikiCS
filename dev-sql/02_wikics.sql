-- Tables WikiCS RECONSTRUITES depuis wm.js / claim.js (aucun script d'origine dans les dépôts).
-- Hypothèses : 5 cartes par booster, probabilités de rareté choisies pour le développement.
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  pseudo text not null check (pseudo ~ '^[A-Za-z0-9_]{3,16}$'),
  tokens integer not null default 0 check (tokens >= 0),
  created_at timestamptz not null default now()
);
create unique index profiles_pseudo_idx on public.profiles (lower(pseudo));
alter table public.profiles enable row level security;
create policy "joueur lit son profil" on public.profiles for select to authenticated using (id = auth.uid());

create function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.raw_user_meta_data ->> 'pseudo' is not null then
    insert into public.profiles (id, pseudo) values (new.id, new.raw_user_meta_data ->> 'pseudo');
  end if;
  return new;
end $$;
revoke all on function public.handle_new_user() from public, anon, authenticated;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create table public.cards (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  name text not null check (char_length(name) between 1 and 40),
  description text not null check (char_length(description) between 1 and 300),
  category text not null check (category in ('lieu','salle','asso','evenement','tradition','cours','personne','autre')),
  rarity text not null check (rarity in ('commune','peu_commune','rare','epique','legendaire','secrete')),
  path text, url text, emoji text,
  approved boolean not null default false
);
alter table public.cards enable row level security;
create policy "lecture des cartes validees" on public.cards for select to anon, authenticated using (approved);
create policy "proposition de carte" on public.cards for insert to authenticated with check (not approved);
create policy "admin gere les cartes" on public.cards for all to authenticated
  using ((auth.jwt() ->> 'email') = 'admin@example.com') with check ((auth.jwt() ->> 'email') = 'admin@example.com');

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('cards', 'cards', true, 1500000, array['image/jpeg']);
create policy "envoi image de carte" on storage.objects for insert to authenticated with check (bucket_id = 'cards');
create policy "admin lit les images de cartes" on storage.objects for select to authenticated
  using (bucket_id = 'cards' and (auth.jwt() ->> 'email') = 'admin@example.com');
create policy "admin supprime les images de cartes" on storage.objects for delete to authenticated
  using (bucket_id = 'cards' and (auth.jwt() ->> 'email') = 'admin@example.com');

create table public.collection (
  user_id uuid not null references public.profiles(id) on delete cascade,
  card_id uuid not null references public.cards(id) on delete cascade,
  qty integer not null default 1 check (qty > 0),
  primary key (user_id, card_id)
);
alter table public.collection enable row level security;
create policy "joueur lit sa collection" on public.collection for select to authenticated using (user_id = auth.uid());

create table public.token_claims (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  day date not null default (now() at time zone 'Europe/Paris')::date,
  tokens integer not null
);
create index token_claims_idx on public.token_claims (user_id, day);
alter table public.token_claims enable row level security;

-- 1 jeton par tranche de 1 000 points, plafond de 100 jetons par jour
create function public.claim_tokens(p_score integer) returns integer language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); today date := (now() at time zone 'Europe/Paris')::date; gain integer;
begin
  perform 1 from public.profiles where id = me for update;
  if not found then raise exception 'profil introuvable'; end if;
  gain := least(greatest(coalesce(p_score, 0), 0), 25000) / 1000;
  gain := least(gain, greatest(0, 100 - coalesce((select sum(tokens) from public.token_claims where user_id = me and day = today), 0)))::integer;
  if gain > 0 then
    insert into public.token_claims (user_id, tokens) values (me, gain);
    update public.profiles set tokens = tokens + gain where id = me;
  end if;
  return gain;
end $$;
revoke all on function public.claim_tokens(integer) from public, anon;
grant execute on function public.claim_tokens(integer) to authenticated;

create function public.open_booster() returns setof public.cards language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); r double precision; wanted text; c public.cards;
begin
  if not exists (select 1 from public.cards where approved) then raise exception 'aucune carte disponible'; end if;
  update public.profiles set tokens = tokens - 15 where id = me and tokens >= 15;
  if not found then raise exception 'pas assez de jetons'; end if;
  for i in 1..5 loop
    r := random();
    wanted := case when r < .55 then 'commune' when r < .80 then 'peu_commune' when r < .92 then 'rare'
                   when r < .97 then 'epique' when r < .995 then 'legendaire' else 'secrete' end;
    select * into c from public.cards where approved and rarity = wanted order by random() limit 1;
    if not found then select * into c from public.cards where approved order by random() limit 1; end if;
    insert into public.collection (user_id, card_id) values (me, c.id)
      on conflict (user_id, card_id) do update set qty = public.collection.qty + 1;
    return next c;
  end loop;
end $$;
revoke all on function public.open_booster() from public, anon;
grant execute on function public.open_booster() to authenticated;
