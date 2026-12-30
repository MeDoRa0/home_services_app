-- The final terms of a confirmed negotiation. A request can be booked again after its provider
-- cancels, so it can have several bookings, but only one that is not cancelled. The names are
-- copied, because users read only their own profile.
create table public.bookings (
  id                        uuid primary key default gen_random_uuid(),
  request_id                uuid not null references public.service_requests (id) on delete cascade,
  negotiation_id            uuid not null unique references public.negotiations (id) on delete cascade,
  category_id               uuid not null references public.categories (id),
  area_id                   uuid not null references public.areas (id),
  customer_id               uuid not null references public.profiles (id) on delete cascade,
  provider_id               uuid not null references public.provider_profiles (id) on delete cascade,
  customer_name             text not null,
  provider_name             text not null,
  price_piasters            bigint not null check (price_piasters between 1 and 100000000),
  appointment_at            timestamptz not null check (isfinite(appointment_at)),
  deposit_piasters          bigint not null check (deposit_piasters >= 0),
  cancellation_fee_piasters bigint not null check (cancellation_fee_piasters >= 0),
  payment_method            text not null check (payment_method in ('cash', 'instapay')),
  status                    text not null default 'confirmed' check (
    status in (
      'confirmed', 'on_the_way', 'arrived', 'in_progress', 'awaiting_confirmation',
      'completed', 'cancelled'
    )
  ),
  completion_requested_at   timestamptz,
  customer_said_done        boolean, -- null until the customer answers
  cancelled_by              text check (cancelled_by in ('customer', 'provider')),
  cancel_reason             text,
  created_at                timestamptz not null default now(),
  check (customer_id <> provider_id),
  check (deposit_piasters <= price_piasters),
  check (cancellation_fee_piasters <= price_piasters),
  check (status <> 'awaiting_confirmation' or completion_requested_at is not null),
  check ((status = 'cancelled') = (cancelled_by is not null)),
  check ((cancelled_by is null) = (cancel_reason is null)),
  check (
    case cancelled_by
      when 'customer' then
        cancel_reason in ('schedule_changed', 'problem_solved', 'found_faster', 'other')
      when 'provider' then
        cancel_reason in (
          'emergency', 'health', 'cannot_reach', 'time_misjudged', 'customer_absent', 'other'
        )
    end
  )
);
create unique index bookings_one_per_request_idx on public.bookings (request_id)
  where status <> 'cancelled';
create index bookings_request_id_idx on public.bookings (request_id);
create index bookings_customer_id_idx on public.bookings (customer_id);
create index bookings_provider_id_appointment_at_idx
  on public.bookings (provider_id, appointment_at);
create index bookings_category_id_idx on public.bookings (category_id);
create index bookings_area_id_idx on public.bookings (area_id);

-- These two were created before bookings.
alter table public.provider_time_blocks
  add foreign key (booking_id) references public.bookings (id) on delete cascade;
alter table public.commission_entries
  add foreign key (booking_id) references public.bookings (id) on delete cascade;

-- The current code of a booking. Users have no access: only the customer gets the code itself,
-- from issue_arrival_code, and only its hash is kept.
create table public.arrival_codes (
  booking_id      uuid primary key references public.bookings (id) on delete cascade,
  code_hash       bytea not null,
  expires_at      timestamptz not null,
  failed_attempts int not null default 0 check (failed_attempts >= 0)
);

alter publication supabase_realtime add table public.bookings;

-- Helpers of the policies, now with bookings

create or replace function private.provider_request_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.request_id from private.request_matches m where m.provider_id = (select auth.uid())
  union
  select o.request_id from public.offers o
  where o.provider_id = (select auth.uid()) and o.status = 'active'
  union
  select b.request_id from public.bookings b
  where b.provider_id = (select auth.uid()) and b.status not in ('completed', 'cancelled')
$$;

-- The negotiations of the caller whose chat is open. This is the only definition of the rule:
-- messages, their images, and send_message all read it.
create or replace function private.open_chat_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select n.id from public.negotiations n
  where (select auth.uid()) in (n.customer_id, n.provider_id)
    and (
      n.status in ('active', 'agreed')
      or exists (
        select from public.bookings b
        where b.negotiation_id = n.id and b.status not in ('completed', 'cancelled')
      )
    )
$$;

-- Access. Users only read; every write goes through an RPC.

alter table public.bookings enable row level security;
alter table public.arrival_codes enable row level security;

revoke all on public.bookings, public.arrival_codes from anon, authenticated;
grant select on public.bookings to authenticated;

create policy "Both sides read a booking" on public.bookings
  for select to authenticated
  using (customer_id = (select auth.uid()) or provider_id = (select auth.uid()));
