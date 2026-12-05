-- Salle des marchés WikiCS : enchères entre joueurs + bot hebdomadaire.
-- Prérequis : profiles(id, pseudo, tokens), cards(id, name, ..., rarity, approved), collection(user_id, card_id, qty).
-- Rareté « Bleue » = 'rare' (affichée en bleu). Le bot ne vend que 'epique' (1) et 'rare' (5).
-- Aucun droit direct sur les tables : tout passe par les fonctions, avec auth.uid().

create table public.market_settings (
  id boolean primary key default true check (id),            -- une seule ligne
  fee_pct integer not null default 5 check (fee_pct between 0 and 50),
  snipe_window_s integer not null default 30 check (snipe_window_s between 0 and 600),
  snipe_extension_s integer not null default 30 check (snipe_extension_s between 0 and 600),
  min_hours integer not null default 1 check (min_hours >= 1),
  max_hours integer not null default 72 check (max_hours <= 336),
  max_active integer not null default 10 check (max_active >= 1),
  bot_hours integer not null default 144 check (bot_hours between 1 and 167),
  bot_price_epic integer not null default 40 check (bot_price_epic >= 1),
  bot_price_rare integer not null default 15 check (bot_price_rare >= 1),
  bot_increment integer not null default 2 check (bot_increment >= 1)
);
insert into public.market_settings default values;

create table public.bot_runs (
  week_start date primary key,                               -- lundi (heure de Paris)
  created_at timestamptz not null default now()
);

create table public.auctions (
  id uuid primary key default gen_random_uuid(),
  card_id uuid not null references public.cards(id) on delete restrict,
  seller_id uuid references public.profiles(id) on delete restrict,   -- null = bot
  bot_week date references public.bot_runs(week_start),
  start_price integer not null check (start_price between 1 and 1000000),
  min_increment integer not null check (min_increment between 1 and 100000),
  current_bid integer,
  bidder_id uuid references public.profiles(id) on delete restrict,
  ends_at timestamptz not null,
  anti_snipe boolean not null default true,
  fee_pct integer not null check (fee_pct between 0 and 50),         -- figée à la mise en vente
  status text not null default 'active' check (status in ('active', 'sold', 'unsold')),
  created_at timestamptz not null default now(),
  settled_at timestamptz,
  check ((current_bid is null) = (bidder_id is null)),
  check (current_bid is null or current_bid >= start_price),
  check (seller_id is distinct from bidder_id or bidder_id is null),
  check ((seller_id is null) = (bot_week is not null)),
  check ((status = 'active') = (settled_at is null))
);
create index auctions_due_idx on public.auctions (ends_at) where status = 'active';
create index auctions_seller_idx on public.auctions (seller_id, status);

create table public.auction_bids (
  id bigint generated always as identity primary key,
  auction_id uuid not null references public.auctions(id) on delete cascade,
  bidder_id uuid not null references public.profiles(id) on delete restrict,
  amount integer not null check (amount > 0),
  created_at timestamptz not null default now()
);
create index auction_bids_idx on public.auction_bids (auction_id, amount desc);

create table public.token_ledger (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  delta integer not null,
  reason text not null check (reason in ('bid', 'refund', 'sale')),
  auction_id uuid not null references public.auctions(id) on delete cascade,
  created_at timestamptz not null default now()
);
create index token_ledger_user_idx on public.token_ledger (user_id, created_at desc);

alter table public.market_settings enable row level security;
alter table public.bot_runs enable row level security;
alter table public.auctions enable row level security;
alter table public.auction_bids enable row level security;
alter table public.token_ledger enable row level security;
revoke all on public.market_settings, public.bot_runs, public.auctions, public.auction_bids, public.token_ledger from anon, authenticated;
grant select on public.token_ledger to authenticated;
create policy "joueur lit ses mouvements" on public.token_ledger for select to authenticated using (user_id = auth.uid());

-- Verrou commun : les opérations du marché s'exécutent une par une (pas d'interblocage entre enchères).
create or replace function public.market_lock() returns void language sql set search_path = public as
$$ select pg_advisory_xact_lock(hashtext('wikics_market')) $$;

-- Garde-fou : une annonce du bot ne peut porter que sur une carte Épique ou Rare (bleue).
create or replace function public.market_check_bot_card() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.seller_id is null and not exists (select 1 from public.cards where id = new.card_id and rarity in ('epique', 'rare') and approved) then
    raise exception 'le bot ne peut vendre que des cartes epiques ou rares';
  end if;
  return new;
end $$;
create trigger auctions_bot_card before insert or update of card_id, seller_id on public.auctions
  for each row execute function public.market_check_bot_card();

create or replace function public.create_auction(p_card uuid, p_start integer, p_increment integer, p_hours integer, p_anti_snipe boolean default true)
returns uuid language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); cfg public.market_settings; new_id uuid;
begin
  if me is null or not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  perform public.market_lock();
  select * into cfg from public.market_settings;
  if p_start is null or p_start not between 1 and 1000000 then raise exception 'prix de depart invalide'; end if;
  if p_increment is null or p_increment not between 1 and 100000 then raise exception 'pas d''enchere invalide'; end if;
  if p_hours is null or p_hours not between cfg.min_hours and cfg.max_hours then raise exception 'duree invalide'; end if;
  if (select count(*) from public.auctions where seller_id = me and status = 'active') >= cfg.max_active then
    raise exception 'trop d''annonces en cours'; end if;
  if not exists (select 1 from public.cards where id = p_card and approved) then raise exception 'carte indisponible'; end if;
  -- Mise sous séquestre : l'exemplaire sort de la collection, il en reste toujours au moins un.
  update public.collection set qty = qty - 1 where user_id = me and card_id = p_card and qty >= 2;
  if not found then raise exception 'aucun doublon disponible pour cette carte'; end if;
  insert into public.auctions (card_id, seller_id, start_price, min_increment, ends_at, anti_snipe, fee_pct)
  values (p_card, me, p_start, p_increment, clock_timestamp() + make_interval(hours => p_hours), coalesce(p_anti_snipe, true), cfg.fee_pct)
  returning id into new_id;
  return new_id;
end $$;

create or replace function public.place_bid(p_auction uuid, p_amount integer)
returns json language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); a public.auctions; cfg public.market_settings; t timestamptz; needed integer; cost integer;
begin
  if me is null or not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  perform public.market_lock();
  select * into a from public.auctions where id = p_auction for update;
  if not found then raise exception 'enchere introuvable'; end if;
  t := clock_timestamp();                                   -- heure prise APRÈS les verrous
  if a.status <> 'active' or a.ends_at <= t then raise exception 'enchere terminee'; end if;
  if a.seller_id = me then raise exception 'impossible d''encherir sur sa propre carte'; end if;
  needed := coalesce(a.current_bid + a.min_increment, a.start_price);
  if p_amount is null or p_amount < needed or p_amount > 1000000 then raise exception 'mise minimale : %', needed; end if;
  -- Le meilleur enchérisseur qui remonte sa propre mise ne paie que la différence.
  cost := p_amount - case when a.bidder_id = me then a.current_bid else 0 end;
  update public.profiles set tokens = tokens - cost where id = me and tokens >= cost;
  if not found then raise exception 'pas assez de jetons'; end if;
  insert into public.token_ledger (user_id, delta, reason, auction_id) values (me, -cost, 'bid', a.id);
  if a.bidder_id is not null and a.bidder_id <> me then
    update public.profiles set tokens = tokens + a.current_bid where id = a.bidder_id;
    insert into public.token_ledger (user_id, delta, reason, auction_id) values (a.bidder_id, a.current_bid, 'refund', a.id);
  end if;
  select * into cfg from public.market_settings;
  if a.anti_snipe and a.ends_at - t <= make_interval(secs => cfg.snipe_window_s) then
    a.ends_at := a.ends_at + make_interval(secs => cfg.snipe_extension_s);
  end if;
  update public.auctions set current_bid = p_amount, bidder_id = me, ends_at = a.ends_at where id = a.id;
  insert into public.auction_bids (auction_id, bidder_id, amount) values (a.id, me, p_amount);
  return json_build_object('current_bid', p_amount, 'ends_at', a.ends_at);
end $$;

-- Clôture les enchères arrivées à échéance. Peut être appelée plusieurs fois sans double paiement.
create or replace function public.settle_auctions()
returns integer language plpgsql security definer set search_path = public as $$
declare a public.auctions; n integer := 0; net integer;
begin
  perform public.market_lock();
  for a in select * from public.auctions where status = 'active' and ends_at <= clock_timestamp() order by ends_at for update loop
    if a.bidder_id is not null then
      insert into public.collection (user_id, card_id, qty) values (a.bidder_id, a.card_id, 1)
        on conflict (user_id, card_id) do update set qty = public.collection.qty + 1;
      if a.seller_id is not null then              -- ventes du bot : les jetons sortent de l'économie
        net := a.current_bid - (a.current_bid * a.fee_pct / 100);
        update public.profiles set tokens = tokens + net where id = a.seller_id;
        insert into public.token_ledger (user_id, delta, reason, auction_id) values (a.seller_id, net, 'sale', a.id);
      end if;
    elsif a.seller_id is not null then             -- invendue : la carte revient au vendeur
      insert into public.collection (user_id, card_id, qty) values (a.seller_id, a.card_id, 1)
        on conflict (user_id, card_id) do update set qty = public.collection.qty + 1;
    end if;
    update public.auctions set status = case when a.bidder_id is null then 'unsold' else 'sold' end, settled_at = clock_timestamp() where id = a.id;
    n := n + 1;
  end loop;
  return n;
end $$;

-- Publication hebdomadaire. La clé primaire de bot_runs garantit une seule publication par semaine.
create or replace function public.publish_weekly_bot()
returns integer language plpgsql security definer set search_path = public as $$
declare
  week date := (date_trunc('week', now() at time zone 'Europe/Paris'))::date;
  cfg public.market_settings; epics uuid[]; rares uuid[]; i integer;
begin
  perform public.market_lock();
  insert into public.bot_runs (week_start) values (week) on conflict do nothing;
  if not found then return 0; end if;
  select * into cfg from public.market_settings;
  select array(select id from public.cards where approved and rarity = 'epique' order by random() limit 1) into epics;
  select array(select id from public.cards where approved and rarity = 'rare' order by random() limit 5) into rares;
  -- Catalogue incomplet : l'exception annule aussi bot_runs, le prochain passage réessaiera.
  if cardinality(epics) = 0 or cardinality(rares) = 0 then raise exception 'il manque des cartes epiques ou rares'; end if;
  insert into public.auctions (card_id, bot_week, start_price, min_increment, ends_at, fee_pct)
  values (epics[1], week, cfg.bot_price_epic, cfg.bot_increment, clock_timestamp() + make_interval(hours => cfg.bot_hours), 0);
  for i in 0..4 loop                                  -- s'il y a moins de 5 cartes rares, certaines reviennent
    insert into public.auctions (card_id, bot_week, start_price, min_increment, ends_at, fee_pct)
    values (rares[1 + i % cardinality(rares)], week, cfg.bot_price_rare, cfg.bot_increment, clock_timestamp() + make_interval(hours => cfg.bot_hours), 0);
  end loop;
  return 6;
end $$;

-- Lecture du marché : seuls les pseudos sont exposés. Annonces actives + les miennes closes depuis moins de 7 jours.
create or replace function public.list_auctions()
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('now', clock_timestamp(),
    'fee_pct', (select fee_pct from public.market_settings),
    'auctions', coalesce((select json_agg(x order by x.ends_at) from (
      select a.id, a.status, a.start_price, a.min_increment, a.current_bid, a.ends_at, a.anti_snipe,
             coalesce(a.current_bid + a.min_increment, a.start_price) as min_next,
             a.seller_id is null as is_bot, s.pseudo as seller, b.pseudo as bidder,
             coalesce(a.seller_id = auth.uid(), false) as is_mine,
             coalesce(a.bidder_id = auth.uid(), false) as i_lead,
             row_to_json(c) as card
      from public.auctions a
      join public.cards c on c.id = a.card_id
      left join public.profiles s on s.id = a.seller_id
      left join public.profiles b on b.id = a.bidder_id
      where a.status = 'active'
         or (a.settled_at > now() - interval '7 days' and auth.uid() in (a.seller_id, a.bidder_id))
    ) x), '[]'::json))
$$;

revoke all on function public.market_lock(), public.market_check_bot_card(), public.publish_weekly_bot() from public, anon, authenticated;
revoke all on function public.create_auction(uuid, integer, integer, integer, boolean), public.place_bid(uuid, integer), public.settle_auctions() from public, anon;
grant execute on function public.create_auction(uuid, integer, integer, integer, boolean), public.place_bid(uuid, integer), public.settle_auctions() to authenticated;
grant execute on function public.list_auctions() to anon, authenticated;
