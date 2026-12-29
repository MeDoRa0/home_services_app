-- Helpers in this schema are not exposed by the Data API. Only is_admin is granted to users,
-- because RLS policies run it as the caller.
create schema private;
grant usage on schema private to authenticated;

create table public.settings (
  key   text primary key,
  value bigint not null
);

insert into public.settings (key, value) values
  ('commission_bps', 200),
  ('debt_limit_piasters', 5000),
  ('completion_timeout_minutes', 60),
  ('slot_buffer_minutes', 60),
  ('renewal_hours', 24),
  ('absent_wait_minutes', 15),
  ('arrival_code_ttl_seconds', 120),
  ('max_portfolio_images', 6);

-- Text columns reject blank values and surrounding whitespace, and have a length limit.

create table public.categories (
  id        uuid primary key default gen_random_uuid(),
  name_ar   text not null check (name_ar !~ '^\s|\s$' and char_length(name_ar) between 1 and 80),
  name_en   text not null check (name_en !~ '^\s|\s$' and char_length(name_en) between 1 and 80),
  icon      text not null check (icon !~ '^\s|\s$' and char_length(icon) between 1 and 80),
  is_active boolean not null default true
);

create table public.areas (
  id        uuid primary key default gen_random_uuid(),
  name_ar   text not null check (name_ar !~ '^\s|\s$' and char_length(name_ar) between 1 and 80),
  name_en   text not null check (name_en !~ '^\s|\s$' and char_length(name_en) between 1 and 80),
  is_active boolean not null default true
);

create table public.profiles (
  id        uuid primary key references auth.users (id) on delete cascade,
  full_name text not null check (full_name !~ '^\s|\s$' and char_length(full_name) between 1 and 80),
  phone     text, -- copied from auth.users; null for accounts that sign in by email
  is_admin  boolean not null default false
);

create table public.provider_profiles (
  id               uuid primary key references public.profiles (id) on delete cascade,
  bio              text not null check (bio !~ '^\s|\s$' and char_length(bio) between 1 and 1000),
  status           text not null default 'pending' check (status in ('pending', 'verified', 'rejected')),
  rejection_reason text check (
    rejection_reason !~ '^\s|\s$' and char_length(rejection_reason) between 1 and 500
  ),
  submitted_at     timestamptz not null default now(),
  check ((status = 'rejected') = (rejection_reason is not null))
);
create index provider_profiles_status_submitted_at_idx on public.provider_profiles (status, submitted_at);

create table public.provider_verifications (
  provider_id   uuid primary key references public.provider_profiles (id) on delete cascade,
  id_front_path text not null check (id_front_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'),
  id_back_path  text not null check (id_back_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'),
  check (id_front_path <> id_back_path)
);

create table public.provider_categories (
  provider_id uuid not null references public.provider_profiles (id) on delete cascade,
  category_id uuid not null references public.categories (id),
  primary key (provider_id, category_id)
);
create index provider_categories_category_id_idx on public.provider_categories (category_id);

create table public.provider_areas (
  provider_id uuid not null references public.provider_profiles (id) on delete cascade,
  area_id     uuid not null references public.areas (id),
  primary key (provider_id, area_id)
);
create index provider_areas_area_id_idx on public.provider_areas (area_id);

create table public.portfolio_images (
  id          uuid primary key default gen_random_uuid(),
  provider_id uuid not null references public.provider_profiles (id) on delete cascade,
  path        text not null unique check (path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'),
  created_at  timestamptz not null default now()
);
create index portfolio_images_provider_id_idx on public.portfolio_images (provider_id);

create table public.notifications (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles (id) on delete cascade,
  audience   text not null,
  type       text not null,
  data       jsonb not null default '{}' check (jsonb_typeof(data) = 'object'),
  read_at    timestamptz,
  created_at timestamptz not null default now(),
  check (
    type in ('proposal_received', 'proposal_accepted', 'negotiation_ended', 'message_received')
      and audience in ('customer', 'provider')
    or audience = 'customer' and type in (
      'offer_received', 'request_needs_new_time',
      'request_expired_no_offers', 'request_expired_no_agreement', 'request_expired_no_new_time',
      'booking_status_changed', 'completion_requested', 'booking_cancelled'
    )
    or audience = 'provider' and type in (
      'request_available', 'offer_closed', 'request_reopened',
      'booking_confirmed', 'customer_not_done', 'booking_cancelled',
      'account_verified', 'account_rejected',
      'review_received', 'debt_limit_reached'
    )
  )
);
create index notifications_user_id_audience_created_at_idx
  on public.notifications (user_id, audience, created_at desc);

alter publication supabase_realtime add table public.notifications;

create function private.is_admin() returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (
    select from public.profiles p where p.id = (select auth.uid()) and p.is_admin
  )
$$;
revoke all on function private.is_admin() from public, anon, authenticated;
grant execute on function private.is_admin() to authenticated;

-- Access. Hosted projects may grant new tables to the API roles automatically, so everything is
-- revoked first. Users only read; every write goes through an RPC.

alter table public.settings enable row level security;
alter table public.categories enable row level security;
alter table public.areas enable row level security;
alter table public.profiles enable row level security;
alter table public.provider_profiles enable row level security;
alter table public.provider_verifications enable row level security;
alter table public.provider_categories enable row level security;
alter table public.provider_areas enable row level security;
alter table public.portfolio_images enable row level security;
alter table public.notifications enable row level security;

revoke all on
  public.settings, public.categories, public.areas, public.profiles, public.provider_profiles,
  public.provider_verifications, public.provider_categories, public.provider_areas,
  public.portfolio_images, public.notifications
from anon, authenticated;
-- service_role is an API role too, and it bypasses RLS. Without this it could change is_admin.
revoke all on public.profiles from service_role;

grant select on
  public.settings, public.categories, public.areas, public.profiles, public.provider_profiles,
  public.provider_verifications, public.provider_categories, public.provider_areas,
  public.portfolio_images, public.notifications
to authenticated;

create policy "Signed-in users read settings" on public.settings
  for select to authenticated using (true);

create policy "Signed-in users read categories" on public.categories
  for select to authenticated using (true);

create policy "Signed-in users read areas" on public.areas
  for select to authenticated using (true);

create policy "Users read their own profile" on public.profiles
  for select to authenticated using (id = (select auth.uid()));

create policy "Providers and admins read provider profiles" on public.provider_profiles
  for select to authenticated
  using (id = (select auth.uid()) or (select private.is_admin()));

create policy "Admins read verifications" on public.provider_verifications
  for select to authenticated using ((select private.is_admin()));

create policy "Providers and admins read provider categories" on public.provider_categories
  for select to authenticated
  using (provider_id = (select auth.uid()) or (select private.is_admin()));

create policy "Providers and admins read provider areas" on public.provider_areas
  for select to authenticated
  using (provider_id = (select auth.uid()) or (select private.is_admin()));

create policy "Signed-in users read portfolio images" on public.portfolio_images
  for select to authenticated using (true);

create policy "Users read their own notifications" on public.notifications
  for select to authenticated using (user_id = (select auth.uid()));
