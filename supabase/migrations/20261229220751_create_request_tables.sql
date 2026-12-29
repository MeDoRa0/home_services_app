-- Saved addresses. Users write these directly; is_default changes only through set_default_address.

create table public.addresses (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references public.profiles (id) on delete cascade,
  label      text not null check (label !~ '^\s|\s$' and char_length(label) between 1 and 40),
  area_id    uuid not null references public.areas (id),
  street     text not null check (street !~ '^\s|\s$' and char_length(street) between 1 and 200),
  building   text not null check (building !~ '^\s|\s$' and char_length(building) between 1 and 40),
  floor      text check (floor !~ '^\s|\s$' and char_length(floor) between 1 and 20),
  apartment  text check (apartment !~ '^\s|\s$' and char_length(apartment) between 1 and 20),
  landmark   text check (landmark !~ '^\s|\s$' and char_length(landmark) between 1 and 200),
  lat        double precision check (lat between -90 and 90),
  lng        double precision check (lng between -180 and 180),
  is_default boolean not null default false,
  created_at timestamptz not null default now(),
  check ((lat is null) = (lng is null))
);
create index addresses_user_id_idx on public.addresses (user_id);
create index addresses_area_id_idx on public.addresses (area_id);
create unique index addresses_one_default_idx on public.addresses (user_id) where is_default;

create function private.set_first_address_default() returns trigger
language plpgsql set search_path = '' as $$
begin
  new.is_default := not exists (
    select from public.addresses a where a.user_id = new.user_id and a.is_default
  );
  return new;
end;
$$;

create trigger set_first_address_default before insert on public.addresses
  for each row execute function private.set_first_address_default();

-- A request keeps its own copy of the address, so editing one never changes the other.

create table public.service_requests (
  id               uuid primary key default gen_random_uuid(),
  customer_id      uuid not null references public.profiles (id) on delete cascade,
  category_id      uuid not null references public.categories (id),
  description      text not null check (
    description !~ '^\s|\s$' and char_length(description) between 1 and 1000
  ),
  area_id          uuid not null references public.areas (id),
  street           text not null check (street !~ '^\s|\s$' and char_length(street) between 1 and 200),
  building         text not null check (building !~ '^\s|\s$' and char_length(building) between 1 and 40),
  floor            text check (floor !~ '^\s|\s$' and char_length(floor) between 1 and 20),
  apartment        text check (apartment !~ '^\s|\s$' and char_length(apartment) between 1 and 20),
  landmark         text check (landmark !~ '^\s|\s$' and char_length(landmark) between 1 and 200),
  lat              double precision check (lat between -90 and 90),
  lng              double precision check (lng between -180 and 180),
  window_start     timestamptz not null check (isfinite(window_start)),
  window_end       timestamptz not null check (isfinite(window_end)),
  status           text not null default 'open' check (
    status in ('open', 'booked', 'completed', 'cancelled', 'expired')
  ),
  renewal_deadline timestamptz,
  cancel_reason    text check (
    cancel_reason in ('schedule_changed', 'problem_solved', 'found_faster', 'other')
  ),
  cancel_note      text check (cancel_note !~ '^\s|\s$' and char_length(cancel_note) between 1 and 500),
  created_at       timestamptz not null default now(),
  check ((lat is null) = (lng is null)),
  check (window_start < window_end)
);
create index service_requests_customer_id_created_at_idx
  on public.service_requests (customer_id, created_at desc);
create index service_requests_area_id_idx on public.service_requests (area_id);
create index service_requests_category_id_idx on public.service_requests (category_id);
create index service_requests_open_idx
  on public.service_requests (category_id, area_id) where status = 'open';

create table public.request_media (
  request_id uuid not null references public.service_requests (id) on delete cascade,
  position   int not null check (position between 1 and 5),
  path       text not null unique check (path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'),
  primary key (request_id, position)
);

-- One row per booking. The constraint refuses two overlapping active bookings of a provider even
-- when they arrive at the same moment.
create table public.provider_time_blocks (
  id          uuid primary key default gen_random_uuid(),
  provider_id uuid not null references public.provider_profiles (id) on delete cascade,
  booking_id  uuid not null, -- F-06 creates bookings and adds the foreign key
  starts_at   timestamptz not null,
  slot        tstzrange not null, -- [starts_at, starts_at + slot_buffer_minutes)
  active      boolean not null default true,
  exclude using gist (provider_id with =, slot with &&) where (active)
);
create index provider_time_blocks_booking_id_idx on public.provider_time_blocks (booking_id);

alter publication supabase_realtime add table public.service_requests;

-- Matching

-- Whether the provider can still start a job inside [p_from, p_to). A start is free when it is at
-- least p_buffer away from the start of every active booking.
create function private.has_free_start(
  p_provider_id uuid, p_from timestamptz, p_to timestamptz, p_now timestamptz, p_buffer interval
) returns boolean
language sql stable set search_path = '' as $$
  select case
    when p_to <= p_now or p_to <= p_from then false
    else
      tstzmultirange(tstzrange(greatest(p_from, p_now), p_to, '[)'))
      - coalesce(
          (
            select range_agg(tstzrange(b.starts_at - p_buffer, b.starts_at + p_buffer, '()'))
            from public.provider_time_blocks b
            where b.provider_id = p_provider_id and b.active
          ),
          '{}'::tstzmultirange
        )
      <> '{}'::tstzmultirange
  end
$$;

-- Which open requests each verified provider may see and make an offer on. This is the only
-- definition of the rule: lists, policies, and notifications all read it.
create view private.request_matches as
select p.id as provider_id, r.id as request_id
from public.service_requests r
join public.provider_profiles p on p.status = 'verified' and p.id <> r.customer_id
where r.status = 'open'
  and exists (
    select from public.provider_categories pc
    where pc.provider_id = p.id and pc.category_id = r.category_id
  )
  and exists (
    select from public.provider_areas pa
    where pa.provider_id = p.id and pa.area_id = r.area_id
  )
  and private.has_free_start(
    p.id, r.window_start, r.window_end, now(),
    (
      select make_interval(mins => s.value::int)
      from public.settings s
      where s.key = 'slot_buffer_minutes'
    )
  );

-- The requests of other people that the caller may read as a provider. F-05 and F-06 add the ones
-- where the caller has an active offer, negotiation, or booking.
create function private.provider_request_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.request_id from private.request_matches m where m.provider_id = (select auth.uid())
$$;

revoke all on private.request_matches from public, anon, authenticated, service_role;
revoke all on function
  private.set_first_address_default(),
  private.has_free_start(uuid, timestamptz, timestamptz, timestamptz, interval),
  private.provider_request_ids()
from public, anon, authenticated;
grant execute on function private.provider_request_ids() to authenticated;

-- Access

alter table public.addresses enable row level security;
alter table public.service_requests enable row level security;
alter table public.request_media enable row level security;
alter table public.provider_time_blocks enable row level security;

revoke all on
  public.addresses, public.service_requests, public.request_media, public.provider_time_blocks
from anon, authenticated;

grant select, delete on public.addresses to authenticated;
grant insert (label, area_id, street, building, floor, apartment, landmark, lat, lng),
  update (label, area_id, street, building, floor, apartment, landmark, lat, lng)
on public.addresses to authenticated;

-- The address and the cancellation are left out. get_request returns the address.
grant select (
  id, customer_id, category_id, description, area_id, window_start, window_end, status,
  renewal_deadline, created_at
) on public.service_requests to authenticated;
grant select on public.request_media to authenticated;

create policy "Users read their own addresses" on public.addresses
  for select to authenticated using (user_id = (select auth.uid()));

create policy "Users add their own addresses" on public.addresses
  for insert to authenticated with check (user_id = (select auth.uid()));

create policy "Users change their own addresses" on public.addresses
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

create policy "Users delete their own addresses" on public.addresses
  for delete to authenticated using (user_id = (select auth.uid()));

create policy "Customers and matching providers read requests" on public.service_requests
  for select to authenticated
  using (
    customer_id = (select auth.uid())
    or id in (select private.provider_request_ids())
  );

-- The policy of service_requests applies inside this one.
create policy "Whoever reads a request reads its images" on public.request_media
  for select to authenticated
  using (exists (select from public.service_requests r where r.id = request_id));

create policy "Whoever reads a request reads its image files" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'request-media'
    and exists (select from public.request_media m where m.path = objects.name)
  );
