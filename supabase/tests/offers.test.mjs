import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import {
  asUser,
  createAdmin,
  createCustomer,
  createProvider,
  imagePath,
  rpc,
  upload,
} from './helpers/accounts.mjs';
import { createDatabase } from './helpers/database.mjs';
import {
  createNegotiation,
  createOffer,
  createRival,
  offerArgs,
  submitOffer,
} from './helpers/offers.mjs';
import {
  at,
  bookProvider,
  createRequest,
  insertBooking,
  minutesFromNow,
} from './helpers/requests.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const fails = (promise, message, note) => assert.rejects(promise, { message }, note);

async function query(userId, sql, parameters) {
  return (await asUser(db, userId, (tx) => tx.query(sql, parameters))).rows;
}

async function statusOf(table, id) {
  const { rows } = await db.query(`select status from public.${table} where id = $1`, [id]);
  return rows[0].status;
}

/** The notifications of a user about a request, oldest first, without request_available. */
async function notificationsOf(userId, requestId) {
  const { rows } = await db.query(
    `select audience, type, data - 'request_id' as data from public.notifications
     where user_id = $1 and data ->> 'request_id' = $2 and type <> 'request_available'
     order by created_at`,
    [userId, requestId],
  );
  return rows;
}

const start = (userId, offerId) => rpc(db, userId, 'start_negotiation', { p_offer_id: offerId });
const accept = (userId, id, version) =>
  rpc(db, userId, 'accept_proposal', { p_negotiation_id: id, p_version: version });
const end = (userId, id) => rpc(db, userId, 'end_negotiation', { p_negotiation_id: id });
const withdraw = (userId, id) => rpc(db, userId, 'withdraw_offer', { p_offer_id: id });
const propose = (userId, id, overrides = {}) =>
  rpc(db, userId, 'propose', {
    p_negotiation_id: id,
    p_price_piasters: 45000,
    p_arrival_at: at('10:30'),
    p_deposit_piasters: 0,
    ...overrides,
  });
const send = (userId, id, body, path = null) =>
  rpc(db, userId, 'send_message', { p_negotiation_id: id, p_body: body, p_image_path: path });
const cancel = (userId, requestId) =>
  rpc(db, userId, 'cancel_request', {
    p_request_id: requestId,
    p_reason: 'problem_solved',
    p_note: null,
  });
const setDebt = async (providerId, amount) =>
  db.query(
    `insert into public.commission_entries (provider_id, booking_id, kind, amount_piasters)
     values ($1, $2, 'commission', $3)`,
    [providerId, await insertBooking(db, providerId), amount],
  );

// Offers

test('an offer reaches the customer with the contract fields', async () => {
  const { provider, customer, requestId, offerId } = await createOffer(db);
  const [{ created_at: createdAt, ...offer }, ...others] = await rpc(
    db,
    customer.id,
    'list_offers',
    { p_request_id: requestId },
  );
  assert.deepEqual(others, []);
  assert.ok(createdAt instanceof Date);
  assert.deepEqual(offer, {
    offer_id: offerId,
    provider_id: provider.id,
    provider_name: 'فني تجريبي',
    rating: null,
    reviews_count: 0,
    completed_count: 0,
    is_new: true,
    price_piasters: 50000,
    arrival_at: new Date(at('11:00')),
    deposit_piasters: 10000,
    cancellation_fee_piasters: 5000,
    status: 'active',
  });
  assert.deepEqual(await notificationsOf(customer.id, requestId), [
    { audience: 'customer', type: 'offer_received', data: { offer_id: offerId } },
  ]);

  const [available] = await rpc(db, provider.id, 'list_available_requests');
  assert.equal(available.has_my_offer, true);
  const rival = await createRival(db, provider);
  const [other] = await rpc(db, rival.id, 'list_available_requests');
  assert.equal(other.has_my_offer, false);
});

test('submit_offer refuses invalid terms', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider);
  const cases = {
    'no price': { p_price_piasters: null },
    'a price of zero': { p_price_piasters: 0 },
    'a price above the limit': { p_price_piasters: 100000001 },
    'no deposit': { p_deposit_piasters: null },
    'a negative deposit': { p_deposit_piasters: -1 },
    'a deposit above the price': { p_deposit_piasters: 50001 },
    'no fee': { p_cancellation_fee_piasters: null },
    'a negative fee': { p_cancellation_fee_piasters: -1 },
    'a fee above the price': { p_cancellation_fee_piasters: 50001 },
    'no arrival': { p_arrival_at: null },
    'an endless arrival': { p_arrival_at: 'infinity' },
  };
  for (const [name, overrides] of Object.entries(cases)) {
    await fails(submitOffer(db, provider.id, id, overrides), 'INVALID_INPUT', name);
  }
  await submitOffer(db, provider.id, id, {
    p_deposit_piasters: 50000,
    p_cancellation_fee_piasters: 0,
  });
});

test('the arrival is inside the window, in the future, and free', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider);
  const offer = (arrival) => submitOffer(db, provider.id, id, { p_arrival_at: arrival });

  await fails(offer(at('9:59')), 'OUTSIDE_WINDOW');
  await fails(offer(at('12:00')), 'OUTSIDE_WINDOW');
  await bookProvider(db, provider.id, at('9:30'));
  await fails(offer(at('10:29')), 'PROVIDER_TIME_CONFLICT');
  await offer(at('10:30'));

  const { id: started } = await createRequest(db, provider, {
    p_window_start: minutesFromNow(-60),
    p_window_end: minutesFromNow(60),
  });
  await fails(
    submitOffer(db, provider.id, started, { p_arrival_at: minutesFromNow(-1) }),
    'ARRIVAL_PASSED',
  );
});

test('only a matching verified provider makes an offer, once at a time', async () => {
  const { provider, customer, requestId, offerId } = await createOffer(db);
  await fails(submitOffer(db, provider.id, requestId), 'OFFER_EXISTS');
  await fails(submitOffer(db, customer.id, requestId), 'PROVIDER_NOT_VERIFIED');
  const pending = await createProvider(db, {
    p_category_ids: provider.args.p_category_ids,
    p_area_ids: provider.args.p_area_ids,
    status: 'pending',
  });
  await fails(submitOffer(db, pending.id, requestId), 'PROVIDER_NOT_VERIFIED');
  await fails(submitOffer(db, (await createProvider(db)).id, requestId), 'NOT_FOUND');
  await fails(submitOffer(db, provider.id, randomUUID()), 'NOT_FOUND');
  const { id: own } = await createRequest(db, provider, { customer: provider });
  await fails(submitOffer(db, provider.id, own), 'NOT_FOUND');

  await fails(withdraw(customer.id, offerId), 'NOT_FOUND');
  await withdraw(provider.id, offerId);
  assert.equal(await statusOf('offers', offerId), 'withdrawn');
  await fails(withdraw(provider.id, offerId), 'INVALID_TRANSITION');
  await fails(start(customer.id, offerId), 'INVALID_TRANSITION');
  assert.deepEqual(await rpc(db, customer.id, 'list_offers', { p_request_id: requestId }), []);
  await submitOffer(db, provider.id, requestId);

  await cancel(customer.id, requestId);
  await fails(submitOffer(db, provider.id, requestId), 'REQUEST_NOT_OPEN');
});

test('a debt of 4999 piasters allows an offer, and 5000 does not', async () => {
  const provider = await createProvider(db);
  const wallet = (debt, isBlocked) => ({
    debt_piasters: debt,
    limit_piasters: 5000,
    is_blocked: isBlocked,
  });
  const { id } = await createRequest(db, provider);
  assert.deepEqual(await rpc(db, provider.id, 'get_wallet'), wallet(0, false));

  await setDebt(provider.id, 4999);
  assert.deepEqual(await rpc(db, provider.id, 'get_wallet'), wallet(4999, false));
  await withdraw(provider.id, await submitOffer(db, provider.id, id));

  await setDebt(provider.id, 1);
  assert.deepEqual(await rpc(db, provider.id, 'get_wallet'), wallet(5000, true));
  await fails(submitOffer(db, provider.id, id), 'PROVIDER_BLOCKED');
  assert.equal((await rpc(db, provider.id, 'list_available_requests')).length, 1);

  await db.query(
    `insert into public.commission_entries (provider_id, kind, amount_piasters)
     values ($1, 'settlement', -5000)`,
    [provider.id],
  );
  await submitOffer(db, provider.id, id);

  const sql = 'select amount_piasters from public.commission_entries where provider_id = $1';
  assert.equal((await query(provider.id, sql, [provider.id])).length, 3);
  assert.deepEqual(await query((await createProvider(db)).id, sql, [provider.id]), []);
  await fails(rpc(db, (await createCustomer(db)).id, 'get_wallet'), 'PROVIDER_NOT_VERIFIED');
});

test('an offer keeps the request readable for a provider who no longer matches', async () => {
  const { provider, customer, requestId, offerId } = await createOffer(db);
  const read = () => rpc(db, provider.id, 'get_request', { p_request_id: requestId });
  // Busy for the whole window.
  await bookProvider(db, provider.id, at('10:00'));
  await bookProvider(db, provider.id, at('11:00'));
  await bookProvider(db, provider.id, at('12:00'));
  assert.deepEqual(await rpc(db, provider.id, 'list_available_requests'), []);
  assert.equal((await read()).id, requestId);

  await withdraw(provider.id, offerId);
  await fails(read(), 'NOT_FOUND');
  assert.equal(
    (await rpc(db, customer.id, 'get_request', { p_request_id: requestId })).id,
    requestId,
  );
});

// Negotiations

test('a negotiation starts with the terms of the offer, and only one is open', async () => {
  const { provider, customer, requestId, offerId, id } = await createNegotiation(db);
  const [negotiation] = await query(
    customer.id,
    `select request_id, offer_id, customer_id, provider_id, customer_name, provider_name, status
     from public.negotiations where id = $1`,
    [id],
  );
  assert.deepEqual(negotiation, {
    request_id: requestId,
    offer_id: offerId,
    customer_id: customer.id,
    provider_id: provider.id,
    customer_name: 'عميل تجريبي',
    provider_name: 'فني تجريبي',
    status: 'active',
  });
  const proposals = await query(
    provider.id,
    `select version, author_id, price_piasters, arrival_at, deposit_piasters
     from public.proposals where negotiation_id = $1`,
    [id],
  );
  assert.deepEqual(proposals, [
    {
      version: 1,
      author_id: provider.id,
      price_piasters: 50000,
      arrival_at: new Date(at('11:00')),
      deposit_piasters: 10000,
    },
  ]);

  assert.equal(await start(customer.id, offerId), id);
  const rival = await createRival(db, provider);
  const rivalOffer = await submitOffer(db, rival.id, requestId);
  await fails(start(customer.id, rivalOffer), 'NEGOTIATION_ACTIVE');
  await fails(start(provider.id, offerId), 'NOT_FOUND');
  await fails(withdraw(provider.id, offerId), 'NEGOTIATION_ACTIVE');

  // A failed negotiation leaves both offers available.
  await end(customer.id, id);
  assert.equal(await statusOf('offers', offerId), 'active');
  const second = await start(customer.id, rivalOffer);
  await end(rival.id, second);
  assert.notEqual(await start(customer.id, offerId), id);
});

test('the sides propose in turns until one accepts the latest version', async () => {
  const { provider, customer, requestId, id } = await createNegotiation(db);
  await fails(accept(provider.id, id, 1), 'NOT_YOUR_TURN');
  assert.equal(await propose(customer.id, id), 2);
  await fails(accept(customer.id, id, 1), 'TERMS_CHANGED');
  await fails(accept(provider.id, id, 1), 'TERMS_CHANGED');
  await fails(accept(provider.id, id, 3), 'TERMS_CHANGED');
  await fails(accept(provider.id, id, null), 'TERMS_CHANGED');
  await fails(accept(customer.id, id, 2), 'NOT_YOUR_TURN');

  await accept(provider.id, id, 2);
  await accept(provider.id, id, 2);
  assert.equal(await statusOf('negotiations', id), 'agreed');

  // A new proposal reopens it.
  assert.equal(await propose(provider.id, id, { p_price_piasters: 47000 }), 3);
  assert.equal(await statusOf('negotiations', id), 'active');
  await accept(customer.id, id, 3);

  const data = { negotiation_id: id };
  assert.deepEqual(await notificationsOf(provider.id, requestId), [
    { audience: 'provider', type: 'proposal_received', data },
    { audience: 'provider', type: 'proposal_accepted', data },
  ]);
  assert.deepEqual((await notificationsOf(customer.id, requestId)).slice(1), [
    { audience: 'customer', type: 'proposal_accepted', data },
    { audience: 'customer', type: 'proposal_received', data },
  ]);
});

test('a proposal follows the rules of an offer', async () => {
  const { provider, customer, id } = await createNegotiation(db);
  for (const [message, overrides] of [
    ['INVALID_INPUT', { p_price_piasters: 0 }],
    ['INVALID_INPUT', { p_deposit_piasters: 45001 }],
    ['INVALID_INPUT', { p_price_piasters: 4999 }], // less than the cancellation fee
    ['INVALID_INPUT', { p_arrival_at: null }],
    ['OUTSIDE_WINDOW', { p_arrival_at: at('12:00') }],
  ]) {
    await fails(propose(customer.id, id, overrides), message, JSON.stringify(overrides));
  }
  // The provider got another booking after the offer.
  await bookProvider(db, provider.id, at('11:30'));
  await fails(propose(customer.id, id, { p_arrival_at: at('11:00') }), 'PROVIDER_TIME_CONFLICT');
  await fails(accept(customer.id, id, 1), 'PROVIDER_TIME_CONFLICT');
  await accept(provider.id, id, await propose(customer.id, id));
});

test('a proposal whose time has passed cannot be accepted', async () => {
  const { customer, id } = await createNegotiation(db);
  await db.query('update public.proposals set arrival_at = $2 where negotiation_id = $1', [
    id,
    minutesFromNow(-1),
  ]);
  await fails(accept(customer.id, id, 1), 'ARRIVAL_PASSED');
});

test('an ended negotiation takes no more steps', async () => {
  const { provider, customer, requestId, id } = await createNegotiation(db);
  await end(provider.id, id);
  assert.deepEqual((await notificationsOf(customer.id, requestId)).at(-1), {
    audience: 'customer',
    type: 'negotiation_ended',
    data: { negotiation_id: id },
  });
  await fails(end(customer.id, id), 'INVALID_TRANSITION');
  await fails(propose(customer.id, id), 'INVALID_TRANSITION');
  await fails(accept(customer.id, id, 1), 'INVALID_TRANSITION');
  await fails(send(customer.id, id, 'أهلًا'), 'CHAT_CLOSED');
});

test('cancelling the request closes its offers and negotiation', async () => {
  const { provider, customer, requestId, offerId, id } = await createNegotiation(db);
  const rival = await createRival(db, provider);
  const rivalOffer = await submitOffer(db, rival.id, requestId);
  const left = await createRival(db, provider);
  const withdrawn = await submitOffer(db, left.id, requestId);
  await withdraw(left.id, withdrawn);

  await cancel(customer.id, requestId);
  assert.equal(await statusOf('negotiations', id), 'ended');
  for (const [user, offer] of [
    [provider, offerId],
    [rival, rivalOffer],
  ]) {
    assert.equal(await statusOf('offers', offer), 'closed');
    assert.deepEqual(await notificationsOf(user.id, requestId), [
      { audience: 'provider', type: 'offer_closed', data: { offer_id: offer } },
    ]);
    await fails(rpc(db, user.id, 'get_request', { p_request_id: requestId }), 'NOT_FOUND');
  }
  assert.equal(await statusOf('offers', withdrawn), 'withdrawn');
  assert.deepEqual(await notificationsOf(left.id, requestId), []);
  await fails(start(customer.id, offerId), 'REQUEST_NOT_OPEN');
});

// Chat

test('both sides chat with texts and images while the negotiation is open', async () => {
  const { provider, customer, requestId, id } = await createNegotiation(db);
  const path = await upload(db, customer.id, 'chat-media');
  await send(customer.id, id, '  السباكة قديمة \n');
  await send(customer.id, id, ' ', path);
  await send(provider.id, id, 'تمام');

  const read = async (userId) => ({
    messages: await query(
      userId,
      `select sender_id, body, image_path from public.chat_messages
       where negotiation_id = $1 order by created_at`,
      [id],
    ),
    files: await query(userId, 'select name from storage.objects where name = $1', [path]),
  });
  const everything = {
    messages: [
      { sender_id: customer.id, body: 'السباكة قديمة', image_path: null },
      { sender_id: customer.id, body: null, image_path: path },
      { sender_id: provider.id, body: 'تمام', image_path: null },
    ],
    files: [{ name: path }],
  };
  const nothing = { messages: [], files: [] };
  assert.deepEqual(await read(customer.id), everything);
  assert.deepEqual(await read(provider.id), everything);
  for (const stranger of [await createRival(db, provider), await createAdmin(db)]) {
    assert.deepEqual(await read(stranger.id), nothing);
  }
  assert.deepEqual(await read(null), nothing);

  await accept(customer.id, id, 1);
  assert.deepEqual(await read(provider.id), everything);
  await cancel(customer.id, requestId);
  assert.deepEqual(await read(customer.id), nothing);
  assert.deepEqual(await read(provider.id), nothing);
});

test('messages make one unread notification until it is read', async () => {
  const { provider, customer, requestId, id } = await createNegotiation(db);
  const count = async () =>
    (await notificationsOf(provider.id, requestId)).filter(
      (item) => item.type === 'message_received',
    ).length;
  await send(customer.id, id, '1');
  await send(customer.id, id, '2');
  assert.equal(await count(), 1);
  await rpc(db, provider.id, 'mark_notifications_read', { p_audience: 'provider', p_ids: null });
  await send(customer.id, id, '3');
  assert.equal(await count(), 2);
});

test('send_message refuses invalid messages', async () => {
  const { provider, customer, id } = await createNegotiation(db);
  const used = await upload(db, customer.id, 'chat-media');
  await send(customer.id, id, null, used);
  const cases = {
    'nothing at all': [null, null],
    'a blank text': [' \n', null],
    'a long text': ['x'.repeat(1001), null],
    'an image that was not uploaded': [null, imagePath(customer.id)],
    'an image of another bucket': [null, await upload(db, customer.id, 'request-media')],
    'an image of someone else': [null, await upload(db, provider.id, 'chat-media')],
    'an image that was sent before': [null, used],
  };
  for (const [name, [body, path]] of Object.entries(cases)) {
    await fails(send(customer.id, id, body, path), 'INVALID_INPUT', name);
  }
});

// Access

test('strangers reach neither the offers nor the negotiation', async () => {
  const { provider, customer, requestId, offerId, id } = await createNegotiation(db);
  const rows = async (userId) => [
    (await query(userId, 'select id from public.offers where id = $1', [offerId])).length,
    (await query(userId, 'select id from public.negotiations where id = $1', [id])).length,
    (await query(userId, 'select version from public.proposals where negotiation_id = $1', [id]))
      .length,
  ];
  assert.deepEqual(await rows(customer.id), [1, 1, 1]);
  assert.deepEqual(await rows(provider.id), [1, 1, 1]);
  assert.deepEqual(await rows(null), [0, 0, 0]);

  // A competitor who can read the request itself must not learn the prices of others.
  const strangers = [
    await createRival(db, provider),
    await createCustomer(db),
    await createAdmin(db),
  ];
  for (const { id: stranger } of strangers) {
    assert.deepEqual(await rows(stranger), [0, 0, 0]);
    for (const call of [
      rpc(db, stranger, 'list_offers', { p_request_id: requestId }),
      start(stranger, offerId),
      withdraw(stranger, offerId),
      propose(stranger, id),
      accept(stranger, id, 1),
      end(stranger, id),
      send(stranger, id, 'x'),
    ]) {
      await fails(call, 'NOT_FOUND');
    }
  }
  await fails(rpc(db, provider.id, 'list_offers', { p_request_id: requestId }), 'NOT_FOUND');
});

test('the database itself refuses a second active offer or open negotiation', async () => {
  const { provider, requestId, offerId } = await createNegotiation(db);
  const args = offerArgs(requestId);
  await assert.rejects(
    db.query(
      `insert into public.offers (request_id, category_id, area_id, provider_id,
         price_piasters, arrival_at, deposit_piasters, cancellation_fee_piasters)
       values ($1, $2, $3, $4, 1, $5, 0, 0)`,
      [
        requestId,
        provider.args.p_category_ids[0],
        provider.args.p_area_ids[0],
        provider.id,
        args.p_arrival_at,
      ],
    ),
    /offers_one_active_idx/,
  );
  await assert.rejects(
    db.query(
      `insert into public.negotiations (request_id, offer_id, customer_id, provider_id,
         customer_name, provider_name)
       select request_id, offer_id, customer_id, provider_id, customer_name, provider_name
       from public.negotiations where offer_id = $1`,
      [offerId],
    ),
    /negotiations_one_open_idx/,
  );
});
