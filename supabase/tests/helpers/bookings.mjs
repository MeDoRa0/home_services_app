import { rpc } from './accounts.mjs';
import { createNegotiation } from './offers.mjs';

/** The steps of the provider before `status`, in order. */
const steps = [
  ['on_the_way', 'start_trip'],
  ['arrived', 'confirm_arrival'],
  ['in_progress', 'start_work'],
  ['awaiting_confirmation', 'request_completion'],
];

export const confirmArgs = (negotiationId, overrides = {}) => ({
  p_negotiation_id: negotiationId,
  p_version: 1,
  p_payment_method: 'cash',
  ...overrides,
});

/** A negotiation where the customer accepted the offer. */
export async function createAgreement(db, overrides) {
  const negotiation = await createNegotiation(db, overrides);
  await rpc(db, negotiation.customer.id, 'accept_proposal', {
    p_negotiation_id: negotiation.id,
    p_version: 1,
  });
  return negotiation;
}

/** A booking that the real RPCs moved to `status`. */
export async function createBooking(db, { status = 'confirmed', ...overrides } = {}) {
  const { id: negotiationId, ...agreement } = await createAgreement(db, overrides);
  const id = await rpc(db, agreement.customer.id, 'confirm_booking', confirmArgs(negotiationId));
  const args = { p_booking_id: id };
  const count = steps.findIndex(([name]) => name === status) + 1;
  for (const [, step] of steps.slice(0, count)) {
    if (step === 'confirm_arrival') {
      const { code } = await rpc(db, agreement.customer.id, 'issue_arrival_code', args);
      await rpc(db, agreement.provider.id, step, { ...args, p_code: code });
    } else {
      await rpc(db, agreement.provider.id, step, args);
    }
  }
  return { ...agreement, negotiationId, id };
}
