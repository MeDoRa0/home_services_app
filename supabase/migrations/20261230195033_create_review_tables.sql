-- The customer reviews a completed booking once, and the provider answers once. Neither changes
-- after that.
create table public.reviews (
  id              uuid primary key default gen_random_uuid(),
  booking_id      uuid not null unique references public.bookings (id) on delete cascade,
  provider_id     uuid not null references public.provider_profiles (id) on delete cascade,
  overall         int not null check (overall between 1 and 5),
  quality         int not null check (quality between 1 and 5),
  punctuality     int not null check (punctuality between 1 and 5),
  professionalism int not null check (professionalism between 1 and 5),
  comment         text check (comment !~ '^\s|\s$' and char_length(comment) between 1 and 1000),
  reply           text check (reply !~ '^\s|\s$' and char_length(reply) between 1 and 1000),
  created_at      timestamptz not null default now()
);
create index reviews_provider_id_created_at_idx on public.reviews (provider_id, created_at desc);

alter table public.bookings
  add column cancel_note text check (
    cancel_note !~ '^\s|\s$' and char_length(cancel_note) between 1 and 500
  );

-- For the task that completes these bookings after a while.
create index bookings_awaiting_confirmation_idx on public.bookings (completion_requested_at)
  where status = 'awaiting_confirmation';

-- Now without the providers who cancelled a booking of the request.
create or replace view private.request_matches as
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
  and not exists (
    select from public.bookings b
    where b.request_id = r.id and b.provider_id = p.id and b.cancelled_by = 'provider'
  )
  and private.has_free_start(
    p.id, r.window_start, r.window_end, now(),
    (
      select make_interval(mins => s.value::int)
      from public.settings s
      where s.key = 'slot_buffer_minutes'
    )
  );

-- Access. Users only read; every write goes through an RPC.

alter table public.reviews enable row level security;
revoke all on public.reviews from anon, authenticated;
grant select on public.reviews to authenticated;

create policy "Signed-in users read reviews" on public.reviews
  for select to authenticated using (true);

-- The note is left out, like the one of a cancelled request. It is not meant for the other side.
revoke select on public.bookings from authenticated;
grant select (
  id, request_id, negotiation_id, category_id, area_id, customer_id, provider_id, customer_name,
  provider_name, price_piasters, appointment_at, deposit_piasters, cancellation_fee_piasters,
  payment_method, status, completion_requested_at, customer_said_done, cancelled_by,
  cancel_reason, created_at
) on public.bookings to authenticated;
