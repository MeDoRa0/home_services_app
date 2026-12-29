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

/** Books the provider at a time, like confirm_booking will do (F-06). Returns the block id. */
export async function bookProvider(db, providerId, startsAt) {
  const { rows } = await db.query(
    `insert into public.provider_time_blocks (provider_id, booking_id, starts_at, slot)
     values ($1, gen_random_uuid(), $2::timestamptz,
       tstzrange($2::timestamptz, $2::timestamptz + interval '60 minutes'))
     returning id`,
    [providerId, startsAt],
  );
  return rows[0].id;
}
