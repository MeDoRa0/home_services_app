-- Internal helpers

-- Like require_text, but blank text means that there is none.
create function private.optional_text(p_value text, p_max_length int) returns text
language sql immutable set search_path = '' as $$
  select case when p_value ~ '\S' then private.require_text(p_value, p_max_length) end
$$;

-- The window may have started already, but it must not be over.
create function private.require_window(p_start timestamptz, p_end timestamptz) returns void
language plpgsql stable set search_path = '' as $$
begin
  if p_start is null or p_end is null
    or not isfinite(p_start) or not isfinite(p_end)
    or p_start >= p_end or p_end <= now()
  then
    raise exception 'INVALID_INPUT';
  end if;
end;
$$;

create function private.notify_matching_providers(p_request_id uuid) returns void
language sql set search_path = '' as $$
  insert into public.notifications (user_id, audience, type, data)
  select m.provider_id, 'provider', 'request_available', jsonb_build_object('request_id', m.request_id)
  from private.request_matches m
  where m.request_id = p_request_id
$$;

revoke all on function
  private.optional_text(text, int),
  private.require_window(timestamptz, timestamptz),
  private.notify_matching_providers(uuid)
from public, anon, authenticated;

-- Shared RPCs

create function public.get_request(p_request_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_result  jsonb;
begin
  select jsonb_build_object(
    'id', r.id,
    'customer_id', r.customer_id,
    'customer_name', p.full_name,
    'category_id', r.category_id,
    'description', r.description,
    'area_id', r.area_id,
    'window_start', r.window_start,
    'window_end', r.window_end,
    'status', r.status,
    'renewal_deadline', r.renewal_deadline,
    'created_at', r.created_at,
    'address', jsonb_build_object(
      'area_id', r.area_id,
      'street', r.street,
      'building', r.building,
      'floor', r.floor,
      'apartment', r.apartment,
      'landmark', r.landmark,
      'lat', r.lat,
      'lng', r.lng
    ),
    'media_paths', coalesce(
      (
        select jsonb_agg(m.path order by m.position)
        from public.request_media m
        where m.request_id = r.id
      ),
      '[]'
    )
  ) into v_result
  from public.service_requests r
  join public.profiles p on p.id = r.customer_id
  where r.id = p_request_id
    and (r.customer_id = v_user_id or r.id in (select private.provider_request_ids()));

  if not found then
    raise exception 'NOT_FOUND';
  end if;
  return v_result;
end;
$$;

-- Customer RPCs

create function public.set_default_address(p_address_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  -- Locks all of the user's addresses, so simultaneous calls run one after the other.
  perform from public.addresses a where a.user_id = v_user_id order by a.id for update;
  if not exists (
    select from public.addresses a where a.id = p_address_id and a.user_id = v_user_id
  ) then
    raise exception 'NOT_FOUND';
  end if;

  -- Two statements, because the unique index is checked row by row.
  update public.addresses set is_default = false
  where user_id = v_user_id and is_default and id <> p_address_id;
  update public.addresses set is_default = true where id = p_address_id;
end;
$$;

create function public.create_request(
  p_category_id uuid, p_description text, p_address jsonb,
  p_window_start timestamptz, p_window_end timestamptz, p_media_paths text[]
) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id     uuid := private.require_user();
  v_description text := private.require_text(p_description, 1000);
  v_media_count int := coalesce(cardinality(p_media_paths), 0);
  v_area_id     uuid;
  v_lat         double precision;
  v_lng         double precision;
  v_request_id  uuid;
begin
  perform private.require_window(p_window_start, p_window_end);

  begin
    v_area_id := (p_address ->> 'area_id')::uuid;
    v_lat := (p_address ->> 'lat')::double precision;
    v_lng := (p_address ->> 'lng')::double precision;
  exception when data_exception then
    raise exception 'INVALID_INPUT';
  end;

  if (v_lat is null) <> (v_lng is null)
    or v_lat not between -90 and 90
    or v_lng not between -180 and 180
    or not exists (select from public.profiles p where p.id = v_user_id)
    or not exists (select from public.categories c where c.id = p_category_id and c.is_active)
    or not exists (select from public.areas a where a.id = v_area_id and a.is_active)
    or v_media_count > 5
    or v_media_count <> (select count(distinct media.path) from unnest(p_media_paths) as media (path))
    or exists (
      select from unnest(p_media_paths) as media (path)
      where not private.owns_image(v_user_id, 'request-media', media.path)
        or exists (select from public.request_media m where m.path = media.path)
    )
  then
    raise exception 'INVALID_INPUT';
  end if;

  insert into public.service_requests (
    customer_id, category_id, description, area_id,
    street, building, floor, apartment, landmark, lat, lng,
    window_start, window_end
  )
  values (
    v_user_id, p_category_id, v_description, v_area_id,
    private.require_text(p_address ->> 'street', 200),
    private.require_text(p_address ->> 'building', 40),
    private.optional_text(p_address ->> 'floor', 20),
    private.optional_text(p_address ->> 'apartment', 20),
    private.optional_text(p_address ->> 'landmark', 200),
    v_lat, v_lng,
    p_window_start, p_window_end
  )
  returning id into v_request_id;

  insert into public.request_media (request_id, position, path)
  select v_request_id, media.position, media.path
  from unnest(p_media_paths) with ordinality as media (path, position);

  perform private.notify_matching_providers(v_request_id);
  return v_request_id;
end;
$$;

-- F-05 also closes the offers and the negotiation of the request.
create function public.cancel_request(p_request_id uuid, p_reason text, p_note text) returns void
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
end;
$$;

-- Only for a request that a provider cancelled, which has a renewal_deadline (F-07).
create function public.reschedule_request(
  p_request_id uuid, p_window_start timestamptz, p_window_end timestamptz
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id  uuid := private.require_user();
  v_status   text;
  v_deadline timestamptz;
begin
  perform private.require_window(p_window_start, p_window_end);

  select r.status, r.renewal_deadline into v_status, v_deadline from public.service_requests r
  where r.id = p_request_id and r.customer_id = v_user_id
  for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_status <> 'open' or v_deadline <= now() then
    raise exception 'REQUEST_NOT_OPEN';
  end if;
  if v_deadline is null then
    raise exception 'INVALID_TRANSITION';
  end if;

  update public.service_requests
  set window_start = p_window_start, window_end = p_window_end, renewal_deadline = null
  where id = p_request_id;
  perform private.notify_matching_providers(p_request_id);
end;
$$;

-- Provider RPCs

-- has_my_offer is a placeholder until offers exist (F-05).
create function public.list_available_requests() returns table (
  request_id uuid, customer_name text, category_id uuid, area_id uuid, description text,
  window_start timestamptz, window_end timestamptz, created_at timestamptz, has_my_offer boolean
)
language plpgsql stable security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  if not exists (
    select from public.provider_profiles pp where pp.id = v_user_id and pp.status = 'verified'
  ) then
    raise exception 'PROVIDER_NOT_VERIFIED';
  end if;

  return query
  select r.id, p.full_name, r.category_id, r.area_id, r.description,
    r.window_start, r.window_end, r.created_at, false
  from private.request_matches m
  join public.service_requests r on r.id = m.request_id
  join public.profiles p on p.id = r.customer_id
  where m.provider_id = v_user_id
  order by r.created_at desc, r.id;
end;
$$;

-- New functions are executable by everyone, so each RPC is revoked and then granted.
revoke all on function
  public.get_request(uuid),
  public.set_default_address(uuid),
  public.create_request(uuid, text, jsonb, timestamptz, timestamptz, text[]),
  public.cancel_request(uuid, text, text),
  public.reschedule_request(uuid, timestamptz, timestamptz),
  public.list_available_requests()
from public, anon, authenticated;

grant execute on function
  public.get_request(uuid),
  public.set_default_address(uuid),
  public.create_request(uuid, text, jsonb, timestamptz, timestamptz, text[]),
  public.cancel_request(uuid, text, text),
  public.reschedule_request(uuid, timestamptz, timestamptz),
  public.list_available_requests()
to authenticated;
