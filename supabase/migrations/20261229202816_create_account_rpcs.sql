-- Internal helpers. They run inside the RPCs below, with the RPC owner's rights.

create function private.require_user() returns uuid
language plpgsql stable set search_path = '' as $$
declare
  v_user_id uuid := auth.uid();
begin
  if v_user_id is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;
  return v_user_id;
end;
$$;

create function private.require_admin() returns uuid
language plpgsql stable set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  if not private.is_admin() then
    raise exception 'FORBIDDEN';
  end if;
  return v_user_id;
end;
$$;

-- Returns the trimmed text, or raises INVALID_INPUT when it is blank or too long.
create function private.require_text(p_value text, p_max_length int) returns text
language plpgsql immutable set search_path = '' as $$
declare
  v_value text := regexp_replace(p_value, '^\s+|\s+$', '', 'g');
begin
  if v_value is null or char_length(v_value) not between 1 and p_max_length then
    raise exception 'INVALID_INPUT';
  end if;
  return v_value;
end;
$$;

create function private.save_profile(p_user_id uuid, p_full_name text) returns void
language plpgsql set search_path = '' as $$
declare
  v_full_name text := private.require_text(p_full_name, 80);
  v_phone     text;
begin
  select nullif(u.phone, '') into v_phone from auth.users u where u.id = p_user_id;
  if not found then -- the account was deleted but its token has not expired yet
    raise exception 'NOT_AUTHENTICATED';
  end if;

  insert into public.profiles (id, full_name, phone)
  values (p_user_id, v_full_name, v_phone)
  on conflict (id) do update set full_name = excluded.full_name, phone = excluded.phone;
end;
$$;

create function private.owns_image(p_user_id uuid, p_bucket_id text, p_path text) returns boolean
language sql stable set search_path = '' as $$
  select exists (
    select from storage.objects o
    where o.bucket_id = p_bucket_id
      and o.name = p_path
      and (storage.foldername(o.name))[1] = p_user_id::text
  )
$$;

-- Replaces the provider's categories and areas. Every id must exist and be active.
create function private.save_provider_services(
  p_provider_id uuid, p_category_ids uuid[], p_area_ids uuid[]
) returns void
language plpgsql set search_path = '' as $$
begin
  if coalesce(cardinality(p_category_ids), 0) = 0
    or coalesce(cardinality(p_area_ids), 0) = 0
    or exists (
      select from unnest(p_category_ids) as chosen (id)
      where not exists (select from public.categories c where c.id = chosen.id and c.is_active)
    )
    or exists (
      select from unnest(p_area_ids) as chosen (id)
      where not exists (select from public.areas a where a.id = chosen.id and a.is_active)
    )
  then
    raise exception 'INVALID_INPUT';
  end if;

  delete from public.provider_categories where provider_id = p_provider_id;
  insert into public.provider_categories (provider_id, category_id)
  select distinct p_provider_id, chosen.id from unnest(p_category_ids) as chosen (id);

  delete from public.provider_areas where provider_id = p_provider_id;
  insert into public.provider_areas (provider_id, area_id)
  select distinct p_provider_id, chosen.id from unnest(p_area_ids) as chosen (id);
end;
$$;

-- Locks the caller's provider row until the transaction ends.
create function private.lock_verified_provider(p_user_id uuid) returns void
language plpgsql set search_path = '' as $$
begin
  perform from public.provider_profiles p
  where p.id = p_user_id and p.status = 'verified'
  for update;
  if not found then
    raise exception 'PROVIDER_NOT_VERIFIED';
  end if;
end;
$$;

create function private.provider_categories_json(p_provider_id uuid) returns jsonb
language sql stable set search_path = '' as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object('id', c.id, 'name_ar', c.name_ar, 'name_en', c.name_en)
      order by c.name_ar, c.id
    ),
    '[]'
  )
  from public.provider_categories pc
  join public.categories c on c.id = pc.category_id
  where pc.provider_id = p_provider_id
$$;

create function private.provider_areas_json(p_provider_id uuid) returns jsonb
language sql stable set search_path = '' as $$
  select coalesce(
    jsonb_agg(
      jsonb_build_object('id', a.id, 'name_ar', a.name_ar, 'name_en', a.name_en)
      order by a.name_ar, a.id
    ),
    '[]'
  )
  from public.provider_areas pa
  join public.areas a on a.id = pa.area_id
  where pa.provider_id = p_provider_id
$$;

-- Sort key that shuffles providers once per Cairo day, so no provider is always first.
create function private.daily_provider_order(p_provider_id uuid, p_at timestamptz) returns text
language sql stable set search_path = '' as $$
  select md5(p_provider_id::text || to_char(p_at at time zone 'Africa/Cairo', 'YYYY-MM-DD'))
$$;

revoke all on all functions in schema private from public, anon, authenticated;
grant execute on function private.is_admin() to authenticated;

-- Shared RPCs

create function public.complete_profile(p_full_name text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  perform private.save_profile(v_user_id, p_full_name);
  return (
    select jsonb_build_object(
      'id', p.id, 'full_name', p.full_name, 'phone', p.phone, 'is_admin', p.is_admin
    )
    from public.profiles p
    where p.id = v_user_id
  );
end;
$$;

create function public.mark_notifications_read(p_audience text, p_ids uuid[]) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  if p_audience is null or p_audience not in ('customer', 'provider') then
    raise exception 'INVALID_INPUT';
  end if;

  update public.notifications n set read_at = now()
  where n.user_id = v_user_id
    and n.audience = p_audience
    and n.read_at is null
    and (p_ids is null or n.id = any (p_ids));
end;
$$;

-- Provider RPCs

create function public.submit_provider_profile(
  p_full_name text, p_bio text, p_category_ids uuid[], p_area_ids uuid[],
  p_id_front_path text, p_id_back_path text
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
  v_bio     text := private.require_text(p_bio, 1000);
  v_status  text;
begin
  -- This also locks the profile row, so simultaneous submissions run one after the other.
  perform private.save_profile(v_user_id, p_full_name);

  select p.status into v_status from public.provider_profiles p where p.id = v_user_id for update;
  if v_status <> 'rejected' then
    raise exception 'INVALID_TRANSITION';
  end if;

  if p_id_front_path = p_id_back_path
    or not private.owns_image(v_user_id, 'identity', p_id_front_path)
    or not private.owns_image(v_user_id, 'identity', p_id_back_path)
  then
    raise exception 'INVALID_INPUT';
  end if;

  insert into public.provider_profiles (id, bio) values (v_user_id, v_bio)
  on conflict (id) do update
    set bio = excluded.bio, status = 'pending', rejection_reason = null, submitted_at = now();

  insert into public.provider_verifications (provider_id, id_front_path, id_back_path)
  values (v_user_id, p_id_front_path, p_id_back_path)
  on conflict (provider_id) do update
    set id_front_path = excluded.id_front_path, id_back_path = excluded.id_back_path;

  perform private.save_provider_services(v_user_id, p_category_ids, p_area_ids);
end;
$$;

create function public.update_provider_profile(
  p_bio text, p_category_ids uuid[], p_area_ids uuid[]
) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  perform private.lock_verified_provider(v_user_id);
  update public.provider_profiles set bio = private.require_text(p_bio, 1000) where id = v_user_id;
  perform private.save_provider_services(v_user_id, p_category_ids, p_area_ids);
end;
$$;

create function public.add_portfolio_image(p_path text) returns uuid
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id  uuid := private.require_user();
  v_limit    bigint;
  v_image_id uuid;
begin
  -- The lock makes simultaneous calls count one after the other, so they cannot pass the limit.
  perform private.lock_verified_provider(v_user_id);

  if not private.owns_image(v_user_id, 'portfolio', p_path)
    or exists (select from public.portfolio_images i where i.path = p_path)
  then
    raise exception 'INVALID_INPUT';
  end if;

  select s.value into strict v_limit from public.settings s where s.key = 'max_portfolio_images';
  if (select count(*) from public.portfolio_images i where i.provider_id = v_user_id) >= v_limit then
    raise exception 'LIMIT_REACHED';
  end if;

  insert into public.portfolio_images (provider_id, path) values (v_user_id, p_path)
  returning id into v_image_id;
  return v_image_id;
end;
$$;

create function public.delete_portfolio_image(p_id uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_user_id uuid := private.require_user();
begin
  perform private.lock_verified_provider(v_user_id);
  delete from public.portfolio_images i where i.id = p_id and i.provider_id = v_user_id;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
end;
$$;

-- Admin RPCs

create function public.admin_list_providers(p_status text) returns table (
  provider_id uuid, full_name text, phone text, status text, submitted_at timestamptz
)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_admin();
  if p_status not in ('pending', 'verified', 'rejected') then
    raise exception 'INVALID_INPUT';
  end if;

  return query
  select pp.id, p.full_name, p.phone, pp.status, pp.submitted_at
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
  where p_status is null or pp.status = p_status
  order by pp.submitted_at, pp.id;
end;
$$;

create function public.admin_get_provider(p_provider_id uuid) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  v_result jsonb;
begin
  perform private.require_admin();

  select jsonb_build_object(
    'provider_id', pp.id,
    'full_name', p.full_name,
    'phone', p.phone,
    'bio', pp.bio,
    'status', pp.status,
    'rejection_reason', pp.rejection_reason,
    'submitted_at', pp.submitted_at,
    'categories', private.provider_categories_json(pp.id),
    'areas', private.provider_areas_json(pp.id),
    'id_front_path', v.id_front_path,
    'id_back_path', v.id_back_path
  ) into v_result
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
  join public.provider_verifications v on v.provider_id = pp.id
  where pp.id = p_provider_id;

  if not found then
    raise exception 'NOT_FOUND';
  end if;
  return v_result;
end;
$$;

create function public.admin_review_provider(p_provider_id uuid, p_approve boolean, p_reason text)
returns void
language plpgsql security definer set search_path = '' as $$
declare
  v_admin_id uuid := private.require_admin();
  v_reason   text;
  v_status   text;
begin
  if p_provider_id = v_admin_id then
    raise exception 'FORBIDDEN';
  end if;
  if p_approve is null then
    raise exception 'INVALID_INPUT';
  end if;
  if not p_approve then
    v_reason := private.require_text(p_reason, 500);
  end if;

  select p.status into v_status from public.provider_profiles p where p.id = p_provider_id for update;
  if not found then
    raise exception 'NOT_FOUND';
  end if;
  if v_status <> 'pending' then
    raise exception 'INVALID_TRANSITION';
  end if;

  update public.provider_profiles
  set status = case when p_approve then 'verified' else 'rejected' end, rejection_reason = v_reason
  where id = p_provider_id;

  insert into public.notifications (user_id, audience, type)
  values (
    p_provider_id, 'provider', case when p_approve then 'account_verified' else 'account_rejected' end
  );
end;
$$;

-- Browsing providers. rating, reviews_count, completed_count, and is_new are placeholders until
-- reviews and bookings exist (F-07).

create function public.list_providers(p_category_id uuid, p_area_id uuid) returns table (
  provider_id uuid, full_name text, bio text, categories jsonb,
  rating numeric, reviews_count int, completed_count int, is_new boolean
)
language plpgsql stable security definer set search_path = '' as $$
begin
  perform private.require_user();

  return query
  select pp.id, p.full_name, pp.bio, private.provider_categories_json(pp.id),
    null::numeric, 0, 0, true
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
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

create function public.get_provider_public(p_provider_id uuid) returns jsonb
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
    'rating', null,
    'reviews_count', 0,
    'completed_count', 0,
    'is_new', true
  ) into v_result
  from public.provider_profiles pp
  join public.profiles p on p.id = pp.id
  where pp.id = p_provider_id and (pp.status = 'verified' or pp.id = v_user_id);

  if not found then
    raise exception 'NOT_FOUND';
  end if;
  return v_result;
end;
$$;

-- New functions are executable by everyone, so each RPC is revoked and then granted.
revoke all on function
  public.complete_profile(text),
  public.mark_notifications_read(text, uuid[]),
  public.submit_provider_profile(text, text, uuid[], uuid[], text, text),
  public.update_provider_profile(text, uuid[], uuid[]),
  public.add_portfolio_image(text),
  public.delete_portfolio_image(uuid),
  public.admin_list_providers(text),
  public.admin_get_provider(uuid),
  public.admin_review_provider(uuid, boolean, text),
  public.list_providers(uuid, uuid),
  public.get_provider_public(uuid)
from public, anon, authenticated;

grant execute on function
  public.complete_profile(text),
  public.mark_notifications_read(text, uuid[]),
  public.submit_provider_profile(text, text, uuid[], uuid[], text, text),
  public.update_provider_profile(text, uuid[], uuid[]),
  public.add_portfolio_image(text),
  public.delete_portfolio_image(uuid),
  public.admin_list_providers(text),
  public.admin_get_provider(uuid),
  public.admin_review_provider(uuid, boolean, text),
  public.list_providers(uuid, uuid),
  public.get_provider_public(uuid)
to authenticated;
