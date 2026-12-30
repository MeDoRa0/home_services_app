-- Every RPC here that changes something locks the request first, and then the offer or the
-- negotiation. The same order everywhere avoids deadlocks, and the lock on the request makes
-- simultaneous calls about it run one after the other.

-- Internal helpers

create function private.setting(p_key text) returns bigint
language sql stable set search_path = '' as $$
  select s.value from public.settings s where s.key = p_key
$$;

create function private.require_verified_provider(p_user_id uuid) returns void
language plpgsql stable set search_path = '' as $$
begin
  if not exists (
    select from public.provider_profiles pp where pp.id = p_user_id and pp.status = 'verified'
  ) then
    raise exception 'PROVIDER_NOT_VERIFIED';
  end if;
end;
$$;

create function private.provider_debt(p_provider_id uuid) returns bigint
language sql stable set search_path = '' as $$
  select coalesce(sum(e.amount_piasters), 0)::bigint
  from public.commission_entries e
  where e.provider_id = p_provider_id
$$;

-- p_fee is agreed in the offer, and does not change in the negotiation.
create function private.require_terms(p_price bigint, p_deposit bigint, p_fee bigint) returns void
language plpgsql immutable set search_path = '' as $$
begin
  if p_price is null or p_deposit is null or p_fee is null
    or p_price not between 1 and 100000000
    or p_deposit not between 0 and p_price
    or p_fee not between 0 and p_price
  then
    raise exception 'INVALID_INPUT';
  end if;
end;
$$;

-- The provider can arrive at this time: in the future, inside the customer's window, and at least
-- slot_buffer_minutes away from every active booking. The end of the window is not a part of it,
-- as in private.has_free_start.
create function private.require_arrival(
  p_request_id uuid, p_provider_id uuid, p_arrival_at timestamptz
) returns void
language plpgsql stable set search_path = '' as $$
declare
  v_buffer interval := make_interval(mins => private.setting('slot_buffer_minutes')::int);
begin
  if p_arrival_at is null or not isfinite(p_arrival_at) then
    raise exception 'INVALID_INPUT';
  end if;
  if p_arrival_at <= now() then
    raise exception 'ARRIVAL_PASSED';
  end if;
  if not exists (
    select from public.service_requests r
    where r.id = p_request_id and p_arrival_at >= r.window_start and p_arrival_at < r.window_end
  ) then
    raise exception 'OUTSIDE_WINDOW';
  end if;
  if exists (
    select from public.provider_time_blocks b
    where b.provider_id = p_provider_id and b.active
      and b.starts_at > p_arrival_at - v_buffer and b.starts_at < p_arrival_at + v_buffer
  ) then
    raise exception 'PROVIDER_TIME_CONFLICT';
  end if;
end;
$$;

-- Locks the request and then the negotiation, which must be one of the caller's and still open.
create function private.lock_open_negotiation(p_negotiation_id uuid, p_user_id uuid)
returns public.negotiations
language plpgsql set search_path = '' as $$
declare
  v_negotiation public.negotiations;
begin
  perform from public.service_requests r
  where r.id = (
    select n.request_id from public.negotiations n
    where n.id = p_negotiation_id and p_user_id in (n.customer_id, n.provider_id)
  )
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;

  select * into v_negotiation from public.negotiations n where n.id = p_negotiation_id for update;
  if v_negotiation.status not in ('active', 'agreed') then
    raise exception 'INVALID_TRANSITION';
  end if;
  return v_negotiation;
end;
$$;

create function private.notify_other_side(
  p_negotiation public.negotiations, p_user_id uuid, p_type text
) returns void
language sql set search_path = '' as $$
  insert into public.notifications (user_id, audience, type, data)
  select
    case when by_customer then p_negotiation.provider_id else p_negotiation.customer_id end,
    case when by_customer then 'provider' else 'customer' end,
    p_type,
    jsonb_build_object('request_id', p_negotiation.request_id, 'negotiation_id', p_negotiation.id)
  from (select p_user_id = p_negotiation.customer_id) as side (by_customer)
$$;

-- Ends the open negotiation of a request and closes its active offers, with one notification for
-- each provider. The caller has locked the request.
create function private.close_offers(p_request_id uuid) returns void
language sql set search_path = '' as $$
  update public.negotiations set status = 'ended'
  where request_id = p_request_id and status in ('active', 'agreed');

  with closed as (
    update public.offers set status = 'closed'
    where request_id = p_request_id and status = 'active'
    returning id, provider_id
  )
  insert into public.notifications (user_id, audience, type, data)
  select
    c.provider_id, 'provider', 'offer_closed',
    jsonb_build_object('request_id', p_request_id, 'offer_id', c.id)
  from closed c;
$$;

revoke all on function
  private.setting(text),
  private.require_verified_provider(uuid),
  private.provider_debt(uuid),
  private.require_terms(bigint, bigint, bigint),
  private.require_arrival(uuid, uuid, timestamptz),
  private.lock_open_negotiation(uuid, uuid),
  private.notify_other_side(public.negotiations, uuid, text),
  private.close_offers(uuid)
from public, anon, authenticated;

-- Shared RPCs

create function public.propose(
  p_negotiation_id uuid, p_price_piasters bigint, p_arrival_at timestamptz, p_deposit_piasters bigint
) returns int
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_negotiation public.negotiations := private.lock_open_negotiation(p_negotiation_id, v_user_id);
  v_version     int;
begin
  perform private.require_terms(
    p_price_piasters, p_deposit_piasters,
    (select o.cancellation_fee_piasters from public.offers o where o.id = v_negotiation.offer_id)
  );
  perform private.require_arrival(
    v_negotiation.request_id, v_negotiation.provider_id, p_arrival_at
  );

  insert into public.proposals (
    negotiation_id, version, author_id, price_piasters, arrival_at, deposit_piasters
  )
  select
    p_negotiation_id, max(p.version) + 1, v_user_id,
    p_price_piasters, p_arrival_at, p_deposit_piasters
  from public.proposals p where p.negotiation_id = p_negotiation_id
  returning version into v_version;

  update public.negotiations set status = 'active' where id = p_negotiation_id;
  perform private.notify_other_side(v_negotiation, v_user_id, 'proposal_received');
  return v_version;
end;
$$;

-- Accepting the same version again does nothing, so a lost answer can be retried.
create function public.accept_proposal(p_negotiation_id uuid, p_version int) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_negotiation public.negotiations := private.lock_open_negotiation(p_negotiation_id, v_user_id);
  v_latest      public.proposals;
begin
  select * into v_latest from public.proposals p
  where p.negotiation_id = p_negotiation_id
  order by p.version desc
  limit 1;

  if p_version is distinct from v_latest.version then
    raise exception 'TERMS_CHANGED';
  end if;
  if v_latest.author_id = v_user_id then
    raise exception 'NOT_YOUR_TURN';
  end if;
  if v_negotiation.status = 'agreed' then
    return;
  end if;
  perform private.require_arrival(
    v_negotiation.request_id, v_negotiation.provider_id, v_latest.arrival_at
  );

  update public.negotiations set status = 'agreed' where id = p_negotiation_id;
  perform private.notify_other_side(v_negotiation, v_user_id, 'proposal_accepted');
end;
$$;

create function public.end_negotiation(p_negotiation_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_negotiation public.negotiations := private.lock_open_negotiation(p_negotiation_id, v_user_id);
begin
  update public.negotiations set status = 'ended' where id = p_negotiation_id;
  perform private.notify_other_side(v_negotiation, v_user_id, 'negotiation_ended');
end;
$$;

create function public.send_message(p_negotiation_id uuid, p_body text, p_image_path text)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_body        text := private.optional_text(p_body, 1000);
  v_negotiation public.negotiations;
begin
  -- The lock keeps the chat open until the message is saved. Two senders can hold it together.
  select * into v_negotiation from public.negotiations n
  where n.id = p_negotiation_id and v_user_id in (n.customer_id, n.provider_id)
  for share;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if p_negotiation_id not in (select private.open_chat_ids()) then
    raise exception 'CHAT_CLOSED';
  end if;
  if v_body is null and p_image_path is null
    or p_image_path is not null and (
      not private.owns_image(v_user_id, 'chat-media', p_image_path)
      or exists (select from public.chat_messages m where m.image_path = p_image_path)
    )
  then
    raise exception 'INVALID_INPUT';
  end if;

  insert into public.chat_messages (negotiation_id, sender_id, body, image_path)
  values (p_negotiation_id, v_user_id, v_body, p_image_path);

  -- One unread notification for a chat is enough.
  if not exists (
    select from public.notifications x
    where x.user_id in (v_negotiation.customer_id, v_negotiation.provider_id)
      and x.user_id <> v_user_id
      and x.type = 'message_received' and x.read_at is null
      and x.data ->> 'negotiation_id' = p_negotiation_id::text
  ) then
    perform private.notify_other_side(v_negotiation, v_user_id, 'message_received');
  end if;
end;
$$;

-- Customer RPCs

-- The rating fields are placeholders until reviews exist (F-07), as in list_providers.
create function public.list_offers(p_request_id uuid) returns table (
  offer_id uuid, provider_id uuid, provider_name text,
  rating numeric, reviews_count int, completed_count int, is_new boolean,
  price_piasters bigint, arrival_at timestamptz, deposit_piasters bigint,
  cancellation_fee_piasters bigint, status text, created_at timestamptz
)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  if not exists (
    select from public.service_requests r
    where r.id = p_request_id and r.customer_id = v_user_id
  ) then
    raise exception 'NOT_FOUND';
  end if;

  return query
  select o.id, o.provider_id, p.full_name, null::numeric, 0, 0, true,
    o.price_piasters, o.arrival_at, o.deposit_piasters,
    o.cancellation_fee_piasters, o.status, o.created_at
  from public.offers o
  join public.profiles p on p.id = o.provider_id
  where o.request_id = p_request_id and o.status in ('active', 'accepted')
  order by o.created_at, o.id;
end;
$$;

-- Starting again with the same offer returns the open negotiation, so a lost answer can be retried.
create function public.start_negotiation(p_offer_id uuid) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id        uuid := private.require_user();
  v_request_id     uuid;
  v_request_status text;
  v_offer          public.offers;
  v_open           public.negotiations;
  v_id             uuid;
begin
  select r.id, r.status into v_request_id, v_request_status
  from public.service_requests r
  where r.customer_id = v_user_id
    and r.id = (select o.request_id from public.offers o where o.id = p_offer_id)
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_request_status <> 'open' then
    raise exception 'REQUEST_NOT_OPEN';
  end if;

  select * into v_open from public.negotiations n
  where n.request_id = v_request_id and n.status in ('active', 'agreed');
  if v_open.offer_id = p_offer_id then
    return v_open.id;
  elsif v_open.id is not null then
    raise exception 'NEGOTIATION_ACTIVE';
  end if;

  select * into v_offer from public.offers o where o.id = p_offer_id for update;
  if v_offer.status <> 'active' then
    raise exception 'INVALID_TRANSITION';
  end if;

  insert into public.negotiations (
    request_id, offer_id, customer_id, provider_id, customer_name, provider_name
  )
  select v_request_id, p_offer_id, c.id, p.id, c.full_name, p.full_name
  from public.profiles c, public.profiles p
  where c.id = v_user_id and p.id = v_offer.provider_id
  returning id into v_id;

  insert into public.proposals (
    negotiation_id, version, author_id, price_piasters, arrival_at, deposit_piasters
  )
  values (
    v_id, 1, v_offer.provider_id,
    v_offer.price_piasters, v_offer.arrival_at, v_offer.deposit_piasters
  );
  return v_id;
end;
$$;

-- Also closes the offers and the negotiation.
create or replace function public.cancel_request(p_request_id uuid, p_reason text, p_note text)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_note    text := private.optional_text(p_note, 500);
  v_status  text;
begin
  if p_reason is null
    or p_reason not in ('schedule_changed', 'problem_solved', 'found_faster', 'other')
  then
    raise exception 'INVALID_INPUT';
  end if;

  select r.status into v_status from public.service_requests r
  where r.id = p_request_id and r.customer_id = v_user_id
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_status <> 'open' then
    raise exception 'REQUEST_NOT_OPEN';
  end if;

  update public.service_requests
  set status = 'cancelled', cancel_reason = p_reason, cancel_note = v_note
  where id = p_request_id;
  perform private.close_offers(p_request_id);
end;
$$;

-- Provider RPCs

-- Returns the id of the offer.
create function public.submit_offer(
  p_request_id uuid, p_price_piasters bigint, p_arrival_at timestamptz,
  p_deposit_piasters bigint, p_cancellation_fee_piasters bigint
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_request public.service_requests;
  v_id      uuid;
begin
  perform private.require_verified_provider(v_user_id);
  perform private.require_terms(
    p_price_piasters, p_deposit_piasters, p_cancellation_fee_piasters
  );

  select * into v_request from public.service_requests r where r.id = p_request_id for update;
  if not found or v_request.customer_id = v_user_id then
    raise exception 'NOT_FOUND';
  end if;
  if v_request.status <> 'open' then
    raise exception 'REQUEST_NOT_OPEN';
  end if;
  if exists (
    select from public.offers o
    where o.request_id = p_request_id and o.provider_id = v_user_id and o.status = 'active'
  ) then
    raise exception 'OFFER_EXISTS';
  end if;
  if not exists (
    select from private.request_matches m
    where m.request_id = p_request_id and m.provider_id = v_user_id
  ) then
    raise exception 'NOT_FOUND';
  end if;
  if private.provider_debt(v_user_id) >= private.setting('debt_limit_piasters') then
    raise exception 'PROVIDER_BLOCKED';
  end if;
  perform private.require_arrival(p_request_id, v_user_id, p_arrival_at);

  insert into public.offers (
    request_id, category_id, area_id, provider_id,
    price_piasters, arrival_at, deposit_piasters, cancellation_fee_piasters
  )
  values (
    p_request_id, v_request.category_id, v_request.area_id, v_user_id,
    p_price_piasters, p_arrival_at, p_deposit_piasters, p_cancellation_fee_piasters
  )
  returning id into v_id;

  insert into public.notifications (user_id, audience, type, data)
  values (
    v_request.customer_id, 'customer', 'offer_received',
    jsonb_build_object('request_id', p_request_id, 'offer_id', v_id)
  );
  return v_id;
end;
$$;

create function public.withdraw_offer(p_offer_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_status  text;
begin
  perform from public.service_requests r
  where r.id = (
    select o.request_id from public.offers o
    where o.id = p_offer_id and o.provider_id = v_user_id
  )
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;

  select o.status into v_status from public.offers o where o.id = p_offer_id for update;
  if v_status <> 'active' then
    raise exception 'INVALID_TRANSITION';
  end if;
  if exists (
    select from public.negotiations n
    where n.offer_id = p_offer_id and n.status in ('active', 'agreed')
  ) then
    raise exception 'NEGOTIATION_ACTIVE';
  end if;

  update public.offers set status = 'withdrawn' where id = p_offer_id;
end;
$$;

create function public.get_wallet() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_debt    bigint := private.provider_debt(v_user_id);
  v_limit   bigint := private.setting('debt_limit_piasters');
begin
  perform private.require_verified_provider(v_user_id);
  return jsonb_build_object(
    'debt_piasters', v_debt, 'limit_piasters', v_limit, 'is_blocked', v_debt >= v_limit
  );
end;
$$;

-- Now with the real has_my_offer.
create or replace function public.list_available_requests() returns table (
  request_id uuid, customer_name text, category_id uuid, area_id uuid, description text,
  window_start timestamptz, window_end timestamptz, created_at timestamptz, has_my_offer boolean
)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  perform private.require_verified_provider(v_user_id);

  return query
  select r.id, p.full_name, r.category_id, r.area_id, r.description,
    r.window_start, r.window_end, r.created_at,
    exists (
      select from public.offers o
      where o.request_id = r.id and o.provider_id = v_user_id and o.status = 'active'
    )
  from private.request_matches m
  join public.service_requests r on r.id = m.request_id
  join public.profiles p on p.id = r.customer_id
  where m.provider_id = v_user_id
  order by r.created_at desc, r.id;
end;
$$;

-- New functions are executable by everyone, so each RPC is revoked and then granted. The two
-- replaced functions keep the grants they have.
revoke all on function
  public.propose(uuid, bigint, timestamptz, bigint),
  public.accept_proposal(uuid, int),
  public.end_negotiation(uuid),
  public.send_message(uuid, text, text),
  public.list_offers(uuid),
  public.start_negotiation(uuid),
  public.submit_offer(uuid, bigint, timestamptz, bigint, bigint),
  public.withdraw_offer(uuid),
  public.get_wallet()
from public, anon, authenticated;

grant execute on function
  public.propose(uuid, bigint, timestamptz, bigint),
  public.accept_proposal(uuid, int),
  public.end_negotiation(uuid),
  public.send_message(uuid, text, text),
  public.list_offers(uuid),
  public.start_negotiation(uuid),
  public.submit_offer(uuid, bigint, timestamptz, bigint, bigint),
  public.withdraw_offer(uuid),
  public.get_wallet()
to authenticated;
