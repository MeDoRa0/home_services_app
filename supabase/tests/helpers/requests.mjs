import { createCustomer, rpc } from './accounts.mjs';

const minute = 60 * 1000;
const day = 24 * 60 * minute;

/** 9:00 UTC in two days, so every window around it is in the future. */
const nine = Math.floor(Date.now() / day + 2) * day + 9 * 60 * minute;

/** The ISO time of a clock time such as '8:30' on the day of the tests' requests. */
export function at(clock) {
  const [hours, minutes] = clock.split(':').map(Number);
  return new Date(nine + ((hours - 9) * 60 + minutes) * minute).toISOString();
}

export const minutesFromNow = (minutes) => new Date(Date.now() + minutes * minute).toISOString();

export function address(areaId, overrides = {}) {
  return { area_id: areaId, street: 'شارع 9', building: '12', ...overrides };
}

/** Valid create_request arguments that match a provider from createProvider. */
export function requestArgs(provider, overrides = {}) {
  return {
    p_category_id: provider.args.p_category_ids[0],
    p_description: 'حنفية المطبخ بتسرب',
    p_address: address(provider.args.p_area_ids[0]),
    p_window_start: at('10:00'),
    p_window_end: at('12:00'),
    p_media_paths: null,
    ...overrides,
  };
}

/** Creates a request that matches the provider, from a new customer unless one is given. */
export async function createRequest(db, provider, { customer, ...overrides } = {}) {
  const owner = customer ?? (await createCustomer(db));
  const id = await rpc(db, owner.id, 'create_request', requestArgs(provider, overrides));
  return { id, customer: owner };
}

/**
 * Gives the provider a confirmed booking for a new customer, without the steps that lead to it.
 * It does not block the provider's time. Returns the booking id.
 */
export async function insertBooking(db, providerId, startsAt = at('9:00')) {
  const customer = await createCustomer(db);
  const { rows } = await db.query(
    `with service as (
       select c.category_id, a.area_id
       from public.provider_categories c join public.provider_areas a using (provider_id)
       where c.provider_id = $1 limit 1
     ), request as (
       insert into public.service_requests (customer_id, category_id, area_id, description,
         street, building, window_start, window_end, status)
       select $2, category_id, area_id, 'x', 'x', '1',
         $3::timestamptz, $3::timestamptz + interval '1 hour', 'booked'
       from service returning id, category_id, area_id
     ), offer as (
       insert into public.offers (request_id, category_id, area_id, provider_id, price_piasters,
         arrival_at, deposit_piasters, cancellation_fee_piasters, status)
       select id, category_id, area_id, $1, 50000, $3, 0, 0, 'accepted'
       from request returning id
     ), negotiation as (
       insert into public.negotiations (request_id, offer_id, customer_id, provider_id,
         customer_name, provider_name, status)
       select r.id, o.id, $2, $1, 'x', 'x', 'confirmed' from request r, offer o returning id
     )
     insert into public.bookings (request_id, negotiation_id, category_id, area_id, customer_id,
       provider_id, customer_name, provider_name, price_piasters, appointment_at,
       deposit_piasters, cancellation_fee_piasters, payment_method)
     select r.id, n.id, r.category_id, r.area_id, $2, $1, 'x', 'x', 50000, $3, 0, 0, 'cash'
     from request r, negotiation n returning id`,
    [providerId, customer.id, startsAt],
  );
  return rows[0].id;
}

/** Books the provider at a time, like confirm_booking does. Returns the block id. */
export async function bookProvider(db, providerId, startsAt) {
  const { rows } = await db.query(
    `insert into public.provider_time_blocks (provider_id, booking_id, starts_at, slot)
     values ($1, $2, $3::timestamptz,
       tstzrange($3::timestamptz, $3::timestamptz + interval '60 minutes'))
     returning id`,
    [providerId, await insertBooking(db, providerId, startsAt), startsAt],
  );
  return rows[0].id;
}
