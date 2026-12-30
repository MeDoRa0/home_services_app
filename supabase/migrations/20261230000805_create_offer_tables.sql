-- Money is in piasters. The upper limit of one million pounds only stops typing mistakes.

-- An offer stays active during a negotiation. It is accepted when the booking is confirmed (F-06),
-- and closed when the request closes or goes to someone else.
create table public.offers (
  id                        uuid primary key default gen_random_uuid(),
  request_id                uuid not null references public.service_requests (id) on delete cascade,
  category_id               uuid not null references public.categories (id),
  area_id                   uuid not null references public.areas (id),
  provider_id               uuid not null references public.provider_profiles (id) on delete cascade,
  price_piasters            bigint not null check (price_piasters between 1 and 100000000),
  arrival_at                timestamptz not null check (isfinite(arrival_at)),
  deposit_piasters          bigint not null check (deposit_piasters >= 0),
  cancellation_fee_piasters bigint not null check (cancellation_fee_piasters >= 0),
  status                    text not null default 'active' check (
    status in ('active', 'accepted', 'withdrawn', 'closed')
  ),
  created_at                timestamptz not null default now(),
  check (deposit_piasters <= price_piasters),
  check (cancellation_fee_piasters <= price_piasters)
);
create index offers_request_id_created_at_idx on public.offers (request_id, created_at);
create index offers_provider_id_created_at_idx on public.offers (provider_id, created_at desc);
create index offers_category_id_idx on public.offers (category_id);
create index offers_area_id_idx on public.offers (area_id);
create unique index offers_one_active_idx on public.offers (request_id, provider_id)
  where status = 'active';

-- The names are copied, because users read only their own profile.
create table public.negotiations (
  id            uuid primary key default gen_random_uuid(),
  request_id    uuid not null references public.service_requests (id) on delete cascade,
  offer_id      uuid not null references public.offers (id) on delete cascade,
  customer_id   uuid not null references public.profiles (id) on delete cascade,
  provider_id   uuid not null references public.provider_profiles (id) on delete cascade,
  customer_name text not null,
  provider_name text not null,
  status        text not null default 'active' check (
    status in ('active', 'agreed', 'confirmed', 'ended')
  ),
  created_at    timestamptz not null default now(),
  check (customer_id <> provider_id)
);
create index negotiations_request_id_idx on public.negotiations (request_id);
create index negotiations_offer_id_idx on public.negotiations (offer_id);
create index negotiations_customer_id_idx on public.negotiations (customer_id);
create index negotiations_provider_id_idx on public.negotiations (provider_id);
create unique index negotiations_one_open_idx on public.negotiations (request_id)
  where status in ('active', 'agreed');

-- Version 1 is the offer itself. Only the latest version can be accepted.
create table public.proposals (
  negotiation_id   uuid not null references public.negotiations (id) on delete cascade,
  version          int not null check (version > 0),
  author_id        uuid not null references public.profiles (id) on delete cascade,
  price_piasters   bigint not null check (price_piasters between 1 and 100000000),
  arrival_at       timestamptz not null check (isfinite(arrival_at)),
  deposit_piasters bigint not null check (deposit_piasters >= 0),
  created_at       timestamptz not null default now(),
  primary key (negotiation_id, version),
  check (deposit_piasters <= price_piasters)
);
create index proposals_author_id_idx on public.proposals (author_id);

create table public.chat_messages (
  id             uuid primary key default gen_random_uuid(),
  negotiation_id uuid not null references public.negotiations (id) on delete cascade,
  sender_id      uuid not null references public.profiles (id) on delete cascade,
  body           text check (body !~ '^\s|\s$' and char_length(body) between 1 and 1000),
  image_path     text unique check (image_path ~ '^[0-9a-f-]{36}/[0-9a-f-]{36}\.jpg$'),
  created_at     timestamptz not null default now(),
  check (body is not null or image_path is not null)
);
create index chat_messages_negotiation_id_created_at_idx
  on public.chat_messages (negotiation_id, created_at desc);
create index chat_messages_sender_id_idx on public.chat_messages (sender_id);

-- A commission adds to the provider's debt, and a settlement is negative. Nothing writes here
-- until bookings are completed (F-07), but offers already depend on the debt.
create table public.commission_entries (
  id              uuid primary key default gen_random_uuid(),
  provider_id     uuid not null references public.provider_profiles (id) on delete cascade,
  booking_id      uuid unique, -- F-06 creates bookings and adds the foreign key
  kind            text not null check (kind in ('commission', 'settlement')),
  amount_piasters bigint not null,
  created_at      timestamptz not null default now(),
  check (
    kind = 'commission' and amount_piasters >= 0 and booking_id is not null
    or kind = 'settlement' and amount_piasters < 0 and booking_id is null
  )
);
create index commission_entries_provider_id_created_at_idx
  on public.commission_entries (provider_id, created_at desc);

alter publication supabase_realtime add table
  public.offers, public.negotiations, public.proposals, public.chat_messages;

-- Helpers of the policies

-- F-06 adds the requests where the caller has an unfinished booking.
create or replace function private.provider_request_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select m.request_id from private.request_matches m where m.provider_id = (select auth.uid())
  union
  select o.request_id from public.offers o
  where o.provider_id = (select auth.uid()) and o.status = 'active'
$$;

-- The negotiations of the caller whose chat is open. This is the only definition of the rule:
-- messages, their images, and send_message all read it. F-06 adds confirmed negotiations until
-- their booking ends.
create function private.open_chat_ids() returns setof uuid
language sql stable security definer set search_path = '' as $$
  select n.id from public.negotiations n
  where (select auth.uid()) in (n.customer_id, n.provider_id) and n.status in ('active', 'agreed')
$$;
revoke all on function private.open_chat_ids() from public, anon, authenticated;
grant execute on function private.open_chat_ids() to authenticated;

-- Access. Users only read; every write goes through an RPC.

alter table public.offers enable row level security;
alter table public.negotiations enable row level security;
alter table public.proposals enable row level security;
alter table public.chat_messages enable row level security;
alter table public.commission_entries enable row level security;

revoke all on
  public.offers, public.negotiations, public.proposals, public.chat_messages,
  public.commission_entries
from anon, authenticated;

grant select on
  public.offers, public.negotiations, public.proposals, public.chat_messages,
  public.commission_entries
to authenticated;

create policy "Customers and the provider read an offer" on public.offers
  for select to authenticated
  using (
    provider_id = (select auth.uid())
    or exists (
      select from public.service_requests r
      where r.id = request_id and r.customer_id = (select auth.uid())
    )
  );

create policy "Both sides read a negotiation" on public.negotiations
  for select to authenticated
  using (customer_id = (select auth.uid()) or provider_id = (select auth.uid()));

-- The policy of negotiations applies inside this one.
create policy "Both sides read the proposals" on public.proposals
  for select to authenticated
  using (exists (select from public.negotiations n where n.id = negotiation_id));

create policy "Both sides read an open chat" on public.chat_messages
  for select to authenticated
  using (negotiation_id in (select private.open_chat_ids()));

create policy "Whoever reads a message reads its image file" on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-media'
    and exists (select from public.chat_messages m where m.image_path = objects.name)
  );

create policy "Providers read their own commission" on public.commission_entries
  for select to authenticated using (provider_id = (select auth.uid()));
