-- Whatever ends a booking locks the request first, then the booking, then the negotiation, and then
-- the provider. The lock on the negotiation keeps send_message from saving a message in a chat that
-- is closing.

-- Internal helpers

create function private.lock_request_of_booking(p_booking_id uuid) returns void
language sql set search_path = '' as $$
  select from public.service_requests r
  where r.id = (select b.request_id from public.bookings b where b.id = p_booking_id)
  for update
$$;

create function private.notify_matching_providers(p_request_id uuid, p_type text) returns void
language sql set search_path = '' as $$
  insert into public.notifications (user_id, audience, type, data)
  select m.provider_id, 'provider', p_type, jsonb_build_object('request_id', m.request_id)
  from private.request_matches m
  where m.request_id = p_request_id
$$;

create or replace function private.notify_matching_providers(p_request_id uuid) returns void
language sql set search_path = '' as $$
  select private.notify_matching_providers(p_request_id, 'request_available')
$$;

-- p_side is who cancels: 'customer' or 'provider'.
create function private.require_cancellable(
  p_booking public.bookings, p_side text, p_reason text
) returns void
language plpgsql stable set search_path = '' as $$
declare
  v_reasons  constant text[] := case p_side
    when 'customer' then array['schedule_changed', 'problem_solved', 'found_faster', 'other']
    else array[
      'emergency', 'health', 'cannot_reach', 'time_misjudged', 'customer_absent', 'other'
    ]
  end;
  v_statuses constant text[] := case
    when p_side = 'customer' then array['confirmed', 'on_the_way', 'arrived', 'in_progress']
    -- After the arrival code the customer cannot be absent, and before the trip nobody knows.
    when p_reason = 'customer_absent' then array['on_the_way']
    else array['confirmed', 'on_the_way', 'arrived']
  end;
begin
  if p_reason is null or p_reason <> all (v_reasons) then
    raise exception 'INVALID_INPUT';
  end if;
  if p_booking.status <> all (v_statuses) then
    raise exception 'INVALID_TRANSITION';
  end if;
  if p_reason = 'customer_absent' and now() < p_booking.appointment_at
    + make_interval(mins => private.setting('absent_wait_minutes')::int)
  then
    raise exception 'TOO_EARLY';
  end if;
end;
$$;

-- Frees the provider's time, and closes what belongs to a cancelled booking.
create function private.release_booking(p_booking public.bookings) returns void
language sql set search_path = '' as $$
  update public.negotiations set status = 'ended' where id = p_booking.negotiation_id;
  update public.offers set status = 'closed'
  where id = (select n.offer_id from public.negotiations n where n.id = p_booking.negotiation_id);
  update public.provider_time_blocks set active = false where booking_id = p_booking.id;
  delete from public.arrival_codes where booking_id = p_booking.id;
$$;

-- Opens the request again after its provider cancelled. The customer can choose a new window until
-- renewal_deadline, and has to when the old one is over.
create function private.reopen_request(p_booking public.bookings) returns void
language plpgsql set search_path = '' as $$
declare
  v_window_end timestamptz;
begin
  update public.service_requests
  set status = 'open',
    renewal_deadline = now() + make_interval(hours => private.setting('renewal_hours')::int)
  where id = p_booking.request_id
  returning window_end into v_window_end;

  insert into public.notifications (user_id, audience, type, data)
  values (
    p_booking.customer_id, 'customer',
    case when v_window_end <= now() then 'request_needs_new_time' else 'booking_cancelled' end,
    jsonb_build_object('request_id', p_booking.request_id, 'booking_id', p_booking.id)
  );
  perform private.notify_matching_providers(p_booking.request_id, 'request_reopened');
end;
$$;

-- The caller has locked the request and the booking, which waits for confirmation. The commission
-- is rounded down to a whole piaster.
create function private.complete_booking(p_booking public.bookings) returns void
language plpgsql set search_path = '' as $$
declare
  v_commission bigint := p_booking.price_piasters * private.setting('commission_bps') / 10000;
  v_limit      bigint := private.setting('debt_limit_piasters');
  v_debt       bigint;
begin
  perform from public.negotiations n where n.id = p_booking.negotiation_id for update;
  update public.bookings set status = 'completed' where id = p_booking.id;
  update public.service_requests set status = 'completed' where id = p_booking.request_id;

  -- Bookings of one provider are added to the debt one after the other, so exactly one of them
  -- notices that it reaches the limit.
  perform from public.provider_profiles p where p.id = p_booking.provider_id for no key update;
  v_debt := private.provider_debt(p_booking.provider_id);
  insert into public.commission_entries (provider_id, booking_id, kind, amount_piasters)
  values (p_booking.provider_id, p_booking.id, 'commission', v_commission);
  if v_debt < v_limit and v_debt + v_commission >= v_limit then
    insert into public.notifications (user_id, audience, type)
    values (p_booking.provider_id, 'provider', 'debt_limit_reached');
  end if;
end;
$$;

-- One row. A provider is new until the first completed booking, and has no rating before the first
-- review.
create function private.provider_reputation(p_provider_id uuid) returns table (
  rating numeric, reviews_count int, completed_count int, is_new boolean
)
language sql stable set search_path = '' as $$
  select review.rating, review.total, booking.total, booking.total = 0
  from (
    select round(avg(r.overall), 2), count(*)::int
    from public.reviews r
    where r.provider_id = p_provider_id
  ) as review (rating, total),
  (
    select count(*)::int
    from public.bookings b
    where b.provider_id = p_provider_id and b.status = 'completed'
  ) as booking (total)
$$;

-- Scheduled tasks. They skip what someone is changing at this moment, and find it in the next run.

create function private.complete_overdue_bookings() returns void
language plpgsql set search_path = '' as $$
declare
  v_booking public.bookings;
begin
  for v_booking in
    select b.*
    from public.bookings b
    join public.service_requests r on r.id = b.request_id
    where b.status = 'awaiting_confirmation'
      and b.completion_requested_at
        <= now() - make_interval(mins => private.setting('completion_timeout_minutes')::int)
    for update of r, b skip locked
  loop
    perform private.complete_booking(v_booking);
    insert into public.notifications (user_id, audience, type, data)
    values (
      v_booking.customer_id, 'customer', 'booking_status_changed',
      jsonb_build_object('request_id', v_booking.request_id, 'booking_id', v_booking.id)
    );
  end loop;
end;
$$;

-- When a provider cancels early, the window can end later without another booking.
create function private.ask_for_new_times() returns void
language sql set search_path = '' as $$
  insert into public.notifications (user_id, audience, type, data)
  select
    r.customer_id, 'customer', 'request_needs_new_time', jsonb_build_object('request_id', r.id)
  from public.service_requests r
  where r.status = 'open' and r.window_end <= now() and r.renewal_deadline > now()
    and not exists (
      select from public.notifications x
      where x.user_id = r.customer_id
        and x.audience = 'customer'
        and x.type = 'request_needs_new_time'
        and x.data ->> 'request_id' = r.id::text
        and x.created_at >= r.window_end
    )
$$;

-- A request waits when its terms are agreed, or when the customer can still choose a new window.
create function private.expire_requests() returns void
language plpgsql set search_path = '' as $$
declare
  v_request public.service_requests;
  v_type    text;
begin
  for v_request in
    select r.*
    from public.service_requests r
    where r.status = 'open'
      and r.window_end <= now()
      and (r.renewal_deadline is null or r.renewal_deadline <= now())
      and not exists (
        select from public.negotiations n where n.request_id = r.id and n.status = 'agreed'
      )
    for update of r skip locked
  loop
    v_type := case
      when v_request.renewal_deadline > v_request.window_end then 'request_expired_no_new_time'
      when exists (
        select from public.offers o where o.request_id = v_request.id and o.status = 'active'
      ) then 'request_expired_no_agreement'
      else 'request_expired_no_offers'
    end;
    update public.service_requests set status = 'expired' where id = v_request.id;
    perform private.close_offers(v_request.id);
    insert into public.notifications (user_id, audience, type, data)
    values (
      v_request.customer_id, 'customer', v_type, jsonb_build_object('request_id', v_request.id)
    );
  end loop;
end;
$$;

-- pg_cron runs this every minute. It is not in public, so the Data API does not expose it.
create function private.run_scheduled_tasks() returns void
language sql set search_path = '' as $$
  select private.complete_overdue_bookings();
  select private.ask_for_new_times();
  select private.expire_requests();
$$;

revoke all on function
  private.lock_request_of_booking(uuid),
  private.notify_matching_providers(uuid, text),
  private.require_cancellable(public.bookings, text, text),
  private.release_booking(public.bookings),
  private.reopen_request(public.bookings),
  private.complete_booking(public.bookings),
  private.provider_reputation(uuid),
  private.complete_overdue_bookings(),
  private.ask_for_new_times(),
  private.expire_requests(),
  private.run_scheduled_tasks()
from public, anon, authenticated;

-- Shared RPCs

-- The customer's cancellation closes the request too, and so does the customer's absence. Any other
-- cancellation of the provider opens it again.
create function public.cancel_booking(p_booking_id uuid, p_reason text, p_note text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_note    text := private.optional_text(p_note, 500);
  v_booking public.bookings;
  v_side    text;
begin
  perform private.lock_request_of_booking(p_booking_id);
  select * into v_booking from public.bookings b
  where b.id = p_booking_id and v_user_id in (b.customer_id, b.provider_id)
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  v_side := case v_user_id when v_booking.customer_id then 'customer' else 'provider' end;
  perform private.require_cancellable(v_booking, v_side, p_reason);

  update public.bookings
  set status = 'cancelled', cancelled_by = v_side, cancel_reason = p_reason, cancel_note = v_note
  where id = p_booking_id;
  perform private.release_booking(v_booking);

  if v_side = 'provider' and p_reason <> 'customer_absent' then
    perform private.reopen_request(v_booking);
    return;
  end if;
  update public.service_requests set status = 'cancelled' where id = v_booking.request_id;
  insert into public.notifications (user_id, audience, type, data)
  select other.id, other.audience, 'booking_cancelled',
    jsonb_build_object('request_id', v_booking.request_id, 'booking_id', p_booking_id)
  from (
    values (v_booking.customer_id, 'customer'), (v_booking.provider_id, 'provider')
  ) as other (id, audience)
  where other.audience <> v_side;
end;
$$;

-- Customer RPCs

-- "Not done" is only recorded: it does not stop the countdown.
create function public.respond_completion(p_booking_id uuid, p_done boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_booking public.bookings;
begin
  if p_done is null then
    raise exception 'INVALID_INPUT';
  end if;
  perform private.lock_request_of_booking(p_booking_id);
  v_booking := private.lock_booking(p_booking_id, v_user_id, 'customer', 'awaiting_confirmation');

  update public.bookings set customer_said_done = p_done where id = p_booking_id;
  if p_done then
    perform private.complete_booking(v_booking);
  elsif v_booking.customer_said_done is null then
    insert into public.notifications (user_id, audience, type, data)
    values (
      v_booking.provider_id, 'provider', 'customer_not_done',
      jsonb_build_object('request_id', v_booking.request_id, 'booking_id', p_booking_id)
    );
  end if;
end;
$$;

create function public.submit_review(
  p_booking_id uuid, p_overall int, p_quality int, p_punctuality int, p_professionalism int,
  p_comment text
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id   uuid := private.require_user();
  v_comment   text := private.optional_text(p_comment, 1000);
  v_booking   public.bookings;
  v_review_id uuid;
begin
  if exists (
    select from unnest(array[p_overall, p_quality, p_punctuality, p_professionalism]) as stars (count)
    where stars.count is null or stars.count not between 1 and 5
  ) then
    raise exception 'INVALID_INPUT';
  end if;
  -- The lock makes a second review wait, and then see the first.
  v_booking := private.lock_booking(p_booking_id, v_user_id, 'customer', 'completed');
  if exists (select from public.reviews r where r.booking_id = p_booking_id) then
    raise exception 'ALREADY_REVIEWED';
  end if;

  insert into public.reviews (
    booking_id, provider_id, overall, quality, punctuality, professionalism, comment
  )
  values (
    p_booking_id, v_booking.provider_id,
    p_overall, p_quality, p_punctuality, p_professionalism, v_comment
  )
  returning id into v_review_id;

  insert into public.notifications (user_id, audience, type, data)
  values (
    v_booking.provider_id, 'provider', 'review_received',
    jsonb_build_object('booking_id', p_booking_id, 'review_id', v_review_id)
  );
end;
$$;

-- Provider RPCs

create function public.reply_review(p_review_id uuid, p_body text) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_body    text := private.require_text(p_body, 1000);
  v_reply   text;
begin
  select r.reply into v_reply from public.reviews r
  where r.id = p_review_id and r.provider_id = v_user_id
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_reply is not null then
    raise exception 'ALREADY_REPLIED';
  end if;
  update public.reviews set reply = v_body where id = p_review_id;
end;
$$;

-- Pays nothing: the demo has no payments. Without a debt it does nothing.
create function public.settle_debt_demo() returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_debt    bigint;
begin
  -- The lock keeps two simultaneous calls from settling the same debt twice.
  perform private.lock_verified_provider(v_user_id);
  v_debt := private.provider_debt(v_user_id);
  if v_debt > 0 then
    insert into public.commission_entries (provider_id, kind, amount_piasters)
    values (v_user_id, 'settlement', -v_debt);
  end if;
end;
$$;

-- The functions below were created with placeholders, and now have the real reputation.

create or replace function public.list_providers(p_category_id uuid, p_area_id uuid) returns table (
  provider_id uuid, full_name text, bio text, categories jsonb,
  rating numeric, reviews_count int, completed_count int, is_new boolean
)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_user();

  return query
  select pp.id, p.full_name, pp.bio, private.provider_categories_json(pp.id),
    reputation.rating, reputation.reviews_count, reputation.completed_count, reputation.is_new
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
  cross join lateral private.provider_reputation(pp.id) as reputation
  where pp.status = 'verified'
    and (p_category_id is null or exists (
      select from public.provider_categories pc
      where pc.provider_id = pp.id and pc.category_id = p_category_id
    ))
    and (p_area_id is null or exists (
      select from public.provider_areas pa
      where pa.provider_id = pp.id and pa.area_id = p_area_id
    ))
  order by private.daily_provider_order(pp.id, now()), pp.id;
end;
$$;

create or replace function public.get_provider_public(p_provider_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_result  jsonb;
begin
  select jsonb_build_object(
    'provider_id', pp.id,
    'full_name', p.full_name,
    'bio', pp.bio,
    'categories', private.provider_categories_json(pp.id),
    'areas', private.provider_areas_json(pp.id),
    'portfolio', coalesce(
      (
        select jsonb_agg(jsonb_build_object('id', i.id, 'path', i.path) order by i.created_at, i.id)
        from public.portfolio_images i
        where i.provider_id = pp.id
      ),
      '[]'
    ),
    'rating', reputation.rating,
    'reviews_count', reputation.reviews_count,
    'completed_count', reputation.completed_count,
    'is_new', reputation.is_new
  ) into v_result
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
  cross join lateral private.provider_reputation(pp.id) as reputation
  where pp.id = p_provider_id and (pp.status = 'verified' or pp.id = v_user_id);

  if not found then
    raise exception 'NOT_FOUND';
  end if;
  return v_result;
end;
$$;

create or replace function public.list_offers(p_request_id uuid) returns table (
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
  select o.id, o.provider_id, p.full_name,
    reputation.rating, reputation.reviews_count, reputation.completed_count, reputation.is_new,
    o.price_piasters, o.arrival_at, o.deposit_piasters,
    o.cancellation_fee_piasters, o.status, o.created_at
  from public.offers o
  join public.profiles p on p.id = o.provider_id
  cross join lateral private.provider_reputation(o.provider_id) as reputation
  where o.request_id = p_request_id and o.status in ('active', 'accepted')
  order by o.created_at, o.id;
end;
$$;

-- New functions are executable by everyone, so each RPC is revoked and then granted. The replaced
-- functions keep the grants they have.
revoke all on function
  public.cancel_booking(uuid, text, text),
  public.respond_completion(uuid, boolean),
  public.submit_review(uuid, int, int, int, int, text),
  public.reply_review(uuid, text),
  public.settle_debt_demo()
from public, anon, authenticated;

grant execute on function
  public.cancel_booking(uuid, text, text),
  public.respond_completion(uuid, boolean),
  public.submit_review(uuid, int, int, int, int, text),
  public.reply_review(uuid, text),
  public.settle_debt_demo()
to authenticated;
