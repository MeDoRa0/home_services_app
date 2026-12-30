import { createProvider, rpc } from './accounts.mjs';
import { at, createRequest } from './requests.mjs';

/** Valid submit_offer arguments for a request from createRequest. */
export function offerArgs(requestId, overrides = {}) {
  return {
    p_request_id: requestId,
    p_price_piasters: 50000,
    p_arrival_at: at('11:00'),
    p_deposit_piasters: 10000,
    p_cancellation_fee_piasters: 5000,
    ...overrides,
  };
}

export const submitOffer = (db, providerId, requestId, overrides) =>
  rpc(db, providerId, 'submit_offer', offerArgs(requestId, overrides));

/** Another provider with the same categories and areas. */
export const createRival = (db, { args }) =>
  createProvider(db, { p_category_ids: args.p_category_ids, p_area_ids: args.p_area_ids });

/** A request with an offer from a new provider. */
export async function createOffer(db, overrides) {
  const provider = await createProvider(db);
  const { id: requestId, customer } = await createRequest(db, provider);
  const offerId = await submitOffer(db, provider.id, requestId, overrides);
  return { provider, customer, requestId, offerId };
}

/** A request with an offer that the customer negotiates. */
export async function createNegotiation(db, overrides) {
  const offer = await createOffer(db, overrides);
  const id = await rpc(db, offer.customer.id, 'start_negotiation', { p_offer_id: offer.offerId });
  return { ...offer, id };
}
