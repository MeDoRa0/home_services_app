-- Internal helpers

-- Locks a booking where the user is on the given side ('customer' or 'provider'), and which has
-- the given status.
create function private.lock_booking(
  p_booking_id uuid, p_user_id uuid, p_side text, p_status text
) returns public.bookings
language plpgsql set search_path = '' as $$
declare
  v_booking public.bookings;
begin
  select * into v_booking from public.bookings b
  where b.id = p_booking_id
    and p_user_id = case p_side when 'customer' then b.customer_id else b.provider_id end
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_booking.status <> p_status then
    raise exception 'INVALID_TRANSITION';
  end if;
  return v_booking;
end;
$$;

-- One step of the calling provider from a status to another, with a notification for the customer.
create function private.advance_booking(p_booking_id uuid, p_from text, p_to text) returns void
language plpgsql set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_booking public.bookings := private.lock_booking(p_booking_id, v_user_id, 'provider', p_from);
begin
  -- Every request for the customer's confirmation starts its own countdown, without an old answer.
  update public.bookings
  set status = p_to,
    completion_requested_at = case when p_to = 'awaiting_confirmation' then now() end,
    customer_said_done = null
  where id = p_booking_id;

  insert into public.notifications (user_id, audience, type, data)
  values (
    v_booking.customer_id, 'customer',
    case p_to
      when 'awaiting_confirmation' then 'completion_requested'
      else 'booking_status_changed'
    end,
    jsonb_build_object('request_id', v_booking.request_id, 'booking_id', p_booking_id)
  );
end;
$$;

-- The booking is a part of the hash, so equal codes of two bookings do not look equal.
create function private.arrival_code_hash(p_booking_id uuid, p_code text) returns bytea
language sql stable set search_path = '' as $$
  select sha256(convert_to(p_booking_id::text || p_code, 'UTF8'))
$$;

revoke all on function
  private.lock_booking(uuid, uuid, text, text),
  private.advance_booking(uuid, text, text),
  private.arrival_code_hash(uuid, text)
from public, anon, authenticated;

-- Customer RPCs

-- Books the terms of p_version, which must be the latest and agreed. Like the RPCs of offers, it
-- locks the request first. Confirming again returns the same booking, so a lost answer can be
-- retried.
create function public.confirm_booking(
  p_negotiation_id uuid, p_version int, p_payment_method text
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_request     public.service_requests;
  v_negotiation public.negotiations;
  v_terms       public.proposals;
  v_booking_id  uuid;
begin
  if p_payment_method is null or p_payment_method not in ('cash', 'instapay') then
    raise exception 'INVALID_INPUT';
  end if;

  select * into v_request from public.service_requests r
  where r.id = (
    select n.request_id from public.negotiations n
    where n.id = p_negotiation_id and n.customer_id = v_user_id
  )
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  select * into v_negotiation from public.negotiations n where n.id = p_negotiation_id for update;

  select b.id into v_booking_id from public.bookings b where b.negotiation_id = p_negotiation_id;
  if found then
    return v_booking_id;
  end if;
  if v_request.status <> 'open' then
    raise exception 'REQUEST_NOT_OPEN';
  end if;
  if v_negotiation.status not in ('active', 'agreed') then
    raise exception 'INVALID_TRANSITION';
  end if;

  select * into v_terms from public.proposals p
  where p.negotiation_id = p_negotiation_id
  order by p.version desc
  limit 1;
  if p_version is distinct from v_terms.version then
    raise exception 'TERMS_CHANGED';
  end if;
  if v_negotiation.status <> 'agreed' then
    raise exception 'NOT_AGREED';
  end if;
  if private.provider_debt(v_negotiation.provider_id) >= private.setting('debt_limit_piasters') then
    raise exception 'PROVIDER_BLOCKED';
  end if;
  perform private.require_arrival(v_request.id, v_negotiation.provider_id, v_terms.arrival_at);

  insert into public.bookings (
    request_id, negotiation_id, category_id, area_id,
    customer_id, provider_id, customer_name, provider_name,
    price_piasters, appointment_at, deposit_piasters, cancellation_fee_piasters, payment_method
  )
  select
    v_request.id, p_negotiation_id, v_request.category_id, v_request.area_id,
    v_user_id, v_negotiation.provider_id, v_negotiation.customer_name, v_negotiation.provider_name,
    v_terms.price_piasters, v_terms.arrival_at, v_terms.deposit_piasters,
    o.cancellation_fee_piasters, p_payment_method
  from public.offers o where o.id = v_negotiation.offer_id
  returning id into v_booking_id;

  -- require_arrival does not see a booking that another customer is confirming at this moment. The
  -- constraint of the table does.
  begin
    insert into public.provider_time_blocks (provider_id, booking_id, starts_at, slot)
    values (
      v_negotiation.provider_id, v_booking_id, v_terms.arrival_at,
      tstzrange(
        v_terms.arrival_at,
        v_terms.arrival_at + make_interval(mins => private.setting('slot_buffer_minutes')::int)
      )
    );
  exception when exclusion_violation then
    raise exception 'PROVIDER_TIME_CONFLICT';
  end;

  -- These two are not open any more when close_offers handles the rest.
  update public.negotiations set status = 'confirmed' where id = p_negotiation_id;
  update public.offers set status = 'accepted' where id = v_negotiation.offer_id;
  perform private.close_offers(v_request.id);
  update public.service_requests set status = 'booked', renewal_deadline = null
  where id = v_request.id;

  insert into public.notifications (user_id, audience, type, data)
  values (
    v_negotiation.provider_id, 'provider', 'booking_confirmed',
    jsonb_build_object('request_id', v_request.id, 'booking_id', v_booking_id)
  );
  return v_booking_id;
end;
$$;

-- Returns {code, expires_at}. A new code replaces the old one.
create function public.issue_arrival_code(p_booking_id uuid) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id    uuid := private.require_user();
  v_code       text;
  v_expires_at timestamptz :=
    now() + make_interval(secs => private.setting('arrival_code_ttl_seconds'));
begin
  perform private.lock_booking(p_booking_id, v_user_id, 'customer', 'on_the_way');

  -- Eight digits, which are easy to type. The first 48 bits of the uuid are all random.
  v_code := lpad(
    (
      ('x' || left(replace(gen_random_uuid()::text, '-', ''), 12))::bit(48)::bigint % 100000000
    )::text,
    8, '0'
  );
  insert into public.arrival_codes (booking_id, code_hash, expires_at)
  values (p_booking_id, private.arrival_code_hash(p_booking_id, v_code), v_expires_at)
  on conflict (booking_id) do update
    set code_hash = excluded.code_hash, expires_at = excluded.expires_at, failed_attempts = 0;
  return jsonb_build_object('code', v_code, 'expires_at', v_expires_at);
end;
$$;

-- Provider RPCs

create function public.start_trip(p_booking_id uuid) returns void
language sql security definer set search_path = '' as $$
  select private.advance_booking(p_booking_id, 'confirmed', 'on_the_way')
$$;

-- Returns {ok, error}. A wrong code is not raised, because that would undo counting the attempt.
create function public.confirm_arrival(p_booking_id uuid, p_code text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id      uuid := private.require_user();
  v_max_attempts constant int := 5;
  v_code         public.arrival_codes;
begin
  perform private.lock_booking(p_booking_id, v_user_id, 'provider', 'on_the_way');

  select * into v_code from public.arrival_codes c where c.booking_id = p_booking_id;
  -- After too many attempts the code is as good as expired: the customer has to show a new one.
  if v_code.expires_at <= now() or v_code.failed_attempts >= v_max_attempts then
    return jsonb_build_object('ok', false, 'error', 'CODE_EXPIRED');
  end if;
  if v_code.code_hash is distinct from private.arrival_code_hash(p_booking_id, p_code)
    or p_code is null
  then
    update public.arrival_codes set failed_attempts = failed_attempts + 1
    where booking_id = p_booking_id;
    return jsonb_build_object('ok', false, 'error', 'CODE_INVALID');
  end if;

  delete from public.arrival_codes where booking_id = p_booking_id;
  perform private.advance_booking(p_booking_id, 'on_the_way', 'arrived');
  return jsonb_build_object('ok', true, 'error', null);
end;
$$;

create function public.start_work(p_booking_id uuid) returns void
language sql security definer set search_path = '' as $$
  select private.advance_booking(p_booking_id, 'arrived', 'in_progress')
$$;

create function public.request_completion(p_booking_id uuid) returns void
language sql security definer set search_path = '' as $$
  select private.advance_booking(p_booking_id, 'in_progress', 'awaiting_confirmation')
$$;

create function public.resume_work(p_booking_id uuid) returns void
language sql security definer set search_path = '' as $$
  select private.advance_booking(p_booking_id, 'awaiting_confirmation', 'in_progress')
$$;

-- New functions are executable by everyone, so each RPC is revoked and then granted.
revoke all on function
  public.confirm_booking(uuid, int, text),
  public.issue_arrival_code(uuid),
  public.start_trip(uuid),
  public.confirm_arrival(uuid, text),
  public.start_work(uuid),
  public.request_completion(uuid),
  public.resume_work(uuid)
from public, anon, authenticated;

grant execute on function
  public.confirm_booking(uuid, int, text),
  public.issue_arrival_code(uuid),
  public.start_trip(uuid),
  public.confirm_arrival(uuid, text),
  public.start_work(uuid),
  public.request_completion(uuid),
  public.resume_work(uuid)
to authenticated;
