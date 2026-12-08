-- Annuler sa mise : le meneur peut retirer son enchère ; l'enchère revient à la meilleure mise précédente d'un autre joueur.
-- Garde-fous : pas dans les dernières minutes (cancel_lock_min), une seule annulation par joueur et par enchère,
-- et la mise précédente n'est rétablie que si son auteur a encore les jetons (sinon on passe à la suivante).
alter table public.market_settings add column cancel_lock_min integer not null default 10 check (cancel_lock_min >= 0);
alter table public.auction_bids add column cancelled boolean not null default false;

create or replace function public.cancel_bid(p_auction uuid)
returns json language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); a public.auctions; cfg public.market_settings; t timestamptz; b record; found_prev boolean := false;
begin
  if me is null or not exists (select 1 from public.profiles where id = me) then raise exception 'connexion requise'; end if;
  perform public.market_lock();
  select * into a from public.auctions where id = p_auction for update;
  if not found then raise exception 'enchere introuvable'; end if;
  select * into cfg from public.market_settings;
  t := clock_timestamp();
  if a.status <> 'active' or a.ends_at <= t then raise exception 'enchere terminee'; end if;
  if a.bidder_id is distinct from me then raise exception 'tu ne menes pas cette enchere'; end if;
  if a.ends_at - t <= make_interval(mins => cfg.cancel_lock_min) then
    raise exception 'annulation impossible dans les % dernieres minutes', cfg.cancel_lock_min; end if;
  if exists (select 1 from public.auction_bids where auction_id = a.id and bidder_id = me and cancelled) then
    raise exception 'tu as deja annule une mise sur cette enchere'; end if;

  -- rend les jetons réservés et retire toutes mes mises de cette enchère
  update public.profiles set tokens = tokens + a.current_bid where id = me;
  insert into public.token_ledger (user_id, delta, reason, auction_id) values (me, a.current_bid, 'refund', a.id);
  update public.auction_bids set cancelled = true where auction_id = a.id and bidder_id = me;

  -- meilleure mise restante d'un autre joueur qui peut la couvrir à nouveau
  for b in select bidder_id, amount from public.auction_bids
           where auction_id = a.id and not cancelled and bidder_id <> me order by amount desc, id desc loop
    update public.profiles set tokens = tokens - b.amount where id = b.bidder_id and tokens >= b.amount;
    if found then
      insert into public.token_ledger (user_id, delta, reason, auction_id) values (b.bidder_id, -b.amount, 'bid', a.id);
      update public.auctions set current_bid = b.amount, bidder_id = b.bidder_id where id = a.id;
      found_prev := true; exit;
    end if;
  end loop;
  if not found_prev then update public.auctions set current_bid = null, bidder_id = null where id = a.id; end if;
  return json_build_object('current_bid', (select current_bid from public.auctions where id = a.id));
end $$;
revoke all on function public.cancel_bid(uuid) from public, anon;
grant execute on function public.cancel_bid(uuid) to authenticated;

-- list_auctions : ajoute can_cancel (le meneur peut annuler) et cancel_lock_min
create or replace function public.list_auctions()
returns json language sql stable security definer set search_path = public as $$
  select json_build_object('now', clock_timestamp(), 'fee_pct', (select fee_pct from public.market_settings),
    'cancel_lock_min', (select cancel_lock_min from public.market_settings),
    'auctions', coalesce((select json_agg(x order by x.ends_at) from (
      select a.id, a.status, a.start_price, a.min_increment, a.current_bid, a.ends_at, a.anti_snipe,
             coalesce(a.current_bid + a.min_increment, a.start_price) as min_next,
             a.seller_id is null as is_bot, s.pseudo as seller, b.pseudo as bidder,
             coalesce(a.seller_id = auth.uid(), false) as is_mine, coalesce(a.bidder_id = auth.uid(), false) as i_lead,
             coalesce(a.bidder_id = auth.uid(), false) and not exists (select 1 from public.auction_bids ab where ab.auction_id = a.id and ab.bidder_id = auth.uid() and ab.cancelled) as can_cancel,
             row_to_json(c) as card
      from public.auctions a join public.cards c on c.id = a.card_id
      left join public.profiles s on s.id = a.seller_id left join public.profiles b on b.id = a.bidder_id
      where a.status = 'active' or (a.settled_at > now() - interval '7 days' and auth.uid() in (a.seller_id, a.bidder_id))
    ) x), '[]'::json)) $$;
