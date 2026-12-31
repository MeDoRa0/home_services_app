import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import { asUser, createAdmin, createCustomer, rpc } from './helpers/accounts.mjs';
import { confirmArgs, createAgreement, createBooking } from './helpers/bookings.mjs';
import { createDatabase } from './helpers/database.mjs';
import { createNegotiation, createRival, submitOffer } from './helpers/offers.mjs';
import { at, createRequest, insertBooking, minutesFromNow } from './helpers/requests.mjs';

const statuses = [
  'confirmed',
  'on_the_way',
  'arrived',
  'in_progress',
  'awaiting_confirmation',
  'completed',
  'cancelled',
];

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const fails = (promise, message, note) => assert.rejects(promise, { message }, note);

async function query(userId, sql, parameters) {
  return (await asUser(db, userId, (tx) => tx.query(sql, parameters))).rows;
}

async function rowOf(table, id) {
  return (await db.query(`select * from public.${table} where id = $1`, [id])).rows[0];
}

const statusOf = async (table, id) => (await rowOf(table, id)).status;

/** Moves a booking to any status directly, also to the ones that no RPC reaches yet. */
const setStatus = (id, status) =>
  db.query(
    `update public.bookings set status = $2,
       completion_requested_at = case when $2 = 'awaiting_confirmation' then now() end,
       cancelled_by = case when $2 = 'cancelled' then 'customer' end,
       cancel_reason = case when $2 = 'cancelled' then 'other' end
     where id = $1`,
    [id, status],
  );

/** The types and data of the notifications about a booking, oldest first. */
async function notificationsOf(userId, bookingId) {
  const { rows } = await db.query(
    `select audience, type, data ->> 'request_id' as request_id from public.notifications
     where user_id = $1 and data ->> 'booking_id' = $2 order by created_at`,
    [userId, bookingId],
  );
  return rows;
}

const confirm = (userId, id, overrides) =>
  rpc(db, userId, 'confirm_booking', confirmArgs(id, overrides));
const issue = (userId, id) => rpc(db, userId, 'issue_arrival_code', { p_booking_id: id });
const arrive = (userId, id, code) =>
  rpc(db, userId, 'confirm_arrival', { p_booking_id: id, p_code: code });
const step = (userId, name, id) => rpc(db, userId, name, { p_booking_id: id });
/** Another code with 8 digits. */
const wrong = (code) => String((Number(code) + 1) % 100000000).padStart(8, '0');
const refused = (error) => ({ ok: false, error });

// Confirming

test('confirming books the agreed terms and closes everything else', async () => {
  const { provider, customer, requestId, offerId, id } = await createNegotiation(db);
  const rival = await createRival(db, provider);
  const rivalOffer = await submitOffer(db, rival.id, requestId);
  await rpc(db, customer.id, 'propose', {
    p_negotiation_id: id,
    p_price_piasters: 45000,
    p_arrival_at: at('10:30'),
    p_deposit_piasters: 2000,
  });
  await rpc(db, provider.id, 'accept_proposal', { p_negotiation_id: id, p_version: 2 });

  const bookingId = await confirm(customer.id, id, { p_version: 2, p_payment_method: 'instapay' });
  const { created_at: createdAt, ...booking } = await rowOf('bookings', bookingId);
  assert.ok(createdAt instanceof Date);
  assert.deepEqual(booking, {
    id: bookingId,
    request_id: requestId,
    negotiation_id: id,
    category_id: provider.args.p_category_ids[0],
    area_id: provider.args.p_area_ids[0],
    customer_id: customer.id,
    provider_id: provider.id,
    customer_name: 'عميل تجريبي',
    provider_name: 'فني تجريبي',
    price_piasters: 45000,
    appointment_at: new Date(at('10:30')),
    deposit_piasters: 2000,
    cancellation_fee_piasters: 5000,
    payment_method: 'instapay',
    status: 'confirmed',
    completion_requested_at: null,
    customer_said_done: null,
    cancelled_by: null,
    cancel_reason: null,
    cancel_note: null,
  });

  assert.equal(await statusOf('service_requests', requestId), 'booked');
  assert.equal(await statusOf('negotiations', id), 'confirmed');
  assert.equal(await statusOf('offers', offerId), 'accepted');
  assert.equal(await statusOf('offers', rivalOffer), 'closed');
  assert.deepEqual(await notificationsOf(provider.id, bookingId), [
    { audience: 'provider', type: 'booking_confirmed', request_id: requestId },
  ]);
  const { rows: closed } = await db.query(
    `select user_id from public.notifications
     where type = 'offer_closed' and data ->> 'request_id' = $1`,
    [requestId],
  );
  assert.deepEqual(closed, [{ user_id: rival.id }]);

  // The request is not available to anyone any more.
  assert.deepEqual(await rpc(db, rival.id, 'list_available_requests'), []);
  await fails(submitOffer(db, rival.id, requestId), 'REQUEST_NOT_OPEN');
});

test('confirming again returns the same booking', async () => {
  const { provider, customer, id } = await createAgreement(db);
  const bookingId = await confirm(customer.id, id);
  assert.equal(await confirm(customer.id, id), bookingId);
  assert.equal(await confirm(customer.id, id, { p_payment_method: 'instapay' }), bookingId);
  assert.equal((await rowOf('bookings', bookingId)).payment_method, 'cash');
  assert.equal((await notificationsOf(provider.id, bookingId)).length, 1);
});

test('only the latest agreed terms can be confirmed, by the customer', async () => {
  const { provider, customer, id } = await createNegotiation(db);
  await fails(confirm(customer.id, id), 'NOT_AGREED');
  await rpc(db, customer.id, 'accept_proposal', { p_negotiation_id: id, p_version: 1 });
  for (const stranger of [provider, await createCustomer(db), await createAdmin(db)]) {
    await fails(confirm(stranger.id, id), 'NOT_FOUND');
  }
  await fails(confirm(customer.id, randomUUID()), 'NOT_FOUND');
  await fails(confirm(customer.id, id, { p_version: null }), 'TERMS_CHANGED');
  await fails(confirm(customer.id, id, { p_version: 2 }), 'TERMS_CHANGED');
  for (const method of [null, '', 'card']) {
    await fails(confirm(customer.id, id, { p_payment_method: method }), 'INVALID_INPUT');
  }

  // The provider changes the terms while the customer looks at the old ones.
  await rpc(db, provider.id, 'propose', {
    p_negotiation_id: id,
    p_price_piasters: 60000,
    p_arrival_at: at('11:00'),
    p_deposit_piasters: 0,
  });
  await fails(confirm(customer.id, id), 'TERMS_CHANGED');
  await fails(confirm(customer.id, id, { p_version: 2 }), 'NOT_AGREED');
});

test('an ended negotiation or a cancelled request cannot be confirmed', async () => {
  const { customer, requestId, id } = await createAgreement(db);
  await rpc(db, customer.id, 'end_negotiation', { p_negotiation_id: id });
  await fails(confirm(customer.id, id), 'INVALID_TRANSITION');
  await rpc(db, customer.id, 'cancel_request', {
    p_request_id: requestId,
    p_reason: 'problem_solved',
    p_note: null,
  });
  await fails(confirm(customer.id, id), 'REQUEST_NOT_OPEN');
});

test('a provider in debt or an arrival in the past cannot be confirmed', async () => {
  const { provider, customer, id } = await createAgreement(db);
  await db.query(
    `insert into public.commission_entries (provider_id, booking_id, kind, amount_piasters)
     values ($1, $2, 'commission', 5000)`,
    [provider.id, await insertBooking(db, provider.id)],
  );
  await fails(confirm(customer.id, id), 'PROVIDER_BLOCKED');
  await db.query('delete from public.commission_entries where provider_id = $1', [provider.id]);

  await db.query('update public.proposals set arrival_at = $2 where negotiation_id = $1', [
    id,
    minutesFromNow(-1),
  ]);
  await fails(confirm(customer.id, id), 'ARRIVAL_PASSED');
});

/** Another request of a new customer, agreed with the same provider. */
async function agreeAgain(provider, arrival) {
  const { id: requestId, customer } = await createRequest(db, provider);
  const offerId = await submitOffer(db, provider.id, requestId, { p_arrival_at: arrival });
  const id = await rpc(db, customer.id, 'start_negotiation', { p_offer_id: offerId });
  await rpc(db, customer.id, 'accept_proposal', { p_negotiation_id: id, p_version: 1 });
  return { customer, requestId, offerId, id };
}

test('of two bookings at conflicting times only the first succeeds', async () => {
  const { provider, customer, id } = await createAgreement(db); // at 11:00
  const second = await agreeAgain(provider, at('11:30'));
  const third = await agreeAgain(provider, at('10:00'));
  await confirm(customer.id, id);
  await fails(confirm(second.customer.id, second.id), 'PROVIDER_TIME_CONFLICT');

  // Nothing of the failed booking stays, and exactly an hour away is free.
  assert.equal(await statusOf('service_requests', second.requestId), 'open');
  assert.equal(await statusOf('negotiations', second.id), 'agreed');
  assert.equal(await statusOf('offers', second.offerId), 'active');
  await confirm(third.customer.id, third.id);
  const { rows } = await db.query(
    `select starts_at, slot::text, active from public.provider_time_blocks
     where provider_id = $1 order by starts_at`,
    [provider.id],
  );
  assert.deepEqual(
    rows.map((block) => [block.starts_at, block.active]),
    [
      [new Date(at('10:00')), true],
      [new Date(at('11:00')), true],
    ],
  );
});

test('the constraint refuses a conflict that the check before it missed', async () => {
  const { provider, customer, id } = await createAgreement(db); // at 11:00
  const second = await agreeAgain(provider, at('11:30'));
  await confirm(customer.id, id);
  // A shorter buffer lets the check pass, while the first booking still holds a full hour. This
  // stands for two customers who confirm at the same moment.
  const setBuffer = (minutes) =>
    db.query(`update public.settings set value = $1 where key = 'slot_buffer_minutes'`, [minutes]);
  await setBuffer(10);
  try {
    await fails(confirm(second.customer.id, second.id), 'PROVIDER_TIME_CONFLICT');
  } finally {
    await setBuffer(60);
  }
});

test('the database itself refuses a second booking of a request', async () => {
  const { id } = await createBooking(db);
  const { negotiationId } = await createBooking(db);
  const copy = (columns) =>
    db.query(
      `insert into public.bookings (request_id, negotiation_id, category_id, area_id, customer_id,
         provider_id, customer_name, provider_name, price_piasters, appointment_at,
         deposit_piasters, cancellation_fee_piasters, payment_method)
       select ${columns}, category_id, area_id, customer_id, provider_id, customer_name,
         provider_name, price_piasters, appointment_at, deposit_piasters,
         cancellation_fee_piasters, payment_method
       from public.bookings where id = $1`,
      [id],
    );
  await assert.rejects(copy('request_id, negotiation_id'), /duplicate key/);
  await db.query('delete from public.bookings where negotiation_id = $1', [negotiationId]);
  await assert.rejects(copy(`request_id, '${negotiationId}'`), /bookings_one_per_request_idx/);
  await setStatus(id, 'cancelled');
  await copy(`request_id, '${negotiationId}'`);
});

// Steps

test('the provider takes the booking from step to step, and the customer is told', async () => {
  const { provider, customer, requestId, id } = await createBooking(db);
  await step(provider.id, 'start_trip', id);
  assert.equal(await statusOf('bookings', id), 'on_the_way');
  const { code } = await issue(customer.id, id);
  assert.deepEqual(await arrive(provider.id, id, code), { ok: true, error: null });
  assert.equal(await statusOf('bookings', id), 'arrived');
  await step(provider.id, 'start_work', id);
  assert.equal(await statusOf('bookings', id), 'in_progress');

  await step(provider.id, 'request_completion', id);
  const waiting = await rowOf('bookings', id);
  assert.equal(waiting.status, 'awaiting_confirmation');
  assert.ok(Math.abs(waiting.completion_requested_at - Date.now()) < 60000);

  // Going back to work forgets the request and the answer to it.
  await db.query('update public.bookings set customer_said_done = false where id = $1', [id]);
  await step(provider.id, 'resume_work', id);
  const resumed = await rowOf('bookings', id);
  assert.equal(resumed.status, 'in_progress');
  assert.equal(resumed.completion_requested_at, null);
  assert.equal(resumed.customer_said_done, null);
  await step(provider.id, 'request_completion', id);

  const changed = 'booking_status_changed';
  const requested = 'completion_requested';
  assert.deepEqual(
    await notificationsOf(customer.id, id),
    [changed, changed, changed, requested, changed, requested].map((type) => ({
      audience: 'customer',
      type,
      request_id: requestId,
    })),
  );
});

test('every step refuses the wrong status and the wrong user', async () => {
  const { provider, customer, id } = await createBooking(db);
  const stranger = await createRival(db, provider);
  const steps = {
    start_trip: ['confirmed', provider, customer],
    issue_arrival_code: ['on_the_way', customer, provider],
    confirm_arrival: ['on_the_way', provider, customer],
    start_work: ['arrived', provider, customer],
    request_completion: ['in_progress', provider, customer],
    resume_work: ['awaiting_confirmation', provider, customer],
  };
  for (const [name, [from, user, otherSide]] of Object.entries(steps)) {
    const args = { p_booking_id: id, ...(name === 'confirm_arrival' && { p_code: '1' }) };
    for (const status of statuses.filter((value) => value !== from)) {
      await setStatus(id, status);
      await fails(rpc(db, user.id, name, args), 'INVALID_TRANSITION', `${name} from ${status}`);
      assert.equal(await statusOf('bookings', id), status);
    }
    await setStatus(id, from);
    for (const other of [otherSide, stranger]) {
      await fails(rpc(db, other.id, name, args), 'NOT_FOUND', name);
    }
    await fails(rpc(db, user.id, name, { ...args, p_booking_id: randomUUID() }), 'NOT_FOUND');
    assert.equal(await statusOf('bookings', id), from);
  }
});

// The arrival code

test('a code has 8 digits, lasts ten minutes, and is stored only as a hash', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'on_the_way' });
  const { code, expires_at: expiresAt } = await issue(customer.id, id);
  assert.match(code, /^\d{8}$/);
  assert.ok(Math.abs(new Date(expiresAt) - Date.now() - 600000) < 10000);

  const { rows } = await db.query('select * from public.arrival_codes where booking_id = $1', [id]);
  assert.equal(rows.length, 1);
  assert.ok(!JSON.stringify(rows[0]).includes(code));
  assert.ok(!Buffer.from(rows[0].code_hash).toString('latin1').includes(code));
  for (const user of [provider, customer]) {
    await assert.rejects(
      query(user.id, 'select * from public.arrival_codes'),
      /permission denied for table arrival_codes/,
    );
  }
});

test('a wrong, replaced, expired, or used code is refused', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'on_the_way' });
  assert.deepEqual(await arrive(provider.id, id, '12345678'), refused('CODE_INVALID'));
  assert.deepEqual(await arrive(provider.id, id, null), refused('CODE_INVALID'));

  const { code: first } = await issue(customer.id, id);
  assert.deepEqual(await arrive(provider.id, id, wrong(first)), refused('CODE_INVALID'));
  assert.deepEqual(await arrive(provider.id, id, null), refused('CODE_INVALID'));
  const { code: second } = await issue(customer.id, id);
  assert.deepEqual(await arrive(provider.id, id, first), refused('CODE_INVALID'));

  await db.query('update public.arrival_codes set expires_at = now() where booking_id = $1', [id]);
  assert.deepEqual(await arrive(provider.id, id, second), refused('CODE_EXPIRED'));
  assert.equal(await statusOf('bookings', id), 'on_the_way');

  const { code: third } = await issue(customer.id, id);
  assert.equal((await arrive(provider.id, id, third)).ok, true);
  await fails(arrive(provider.id, id, third), 'INVALID_TRANSITION');
  const { rows } = await db.query('select from public.arrival_codes where booking_id = $1', [id]);
  assert.equal(rows.length, 0);
});

test('five wrong attempts cancel the code until the customer shows a new one', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'on_the_way' });
  const { code } = await issue(customer.id, id);
  for (let attempt = 1; attempt <= 5; attempt += 1) {
    assert.deepEqual(await arrive(provider.id, id, wrong(code)), refused('CODE_INVALID'));
  }
  assert.deepEqual(await arrive(provider.id, id, code), refused('CODE_EXPIRED'));
  const { code: renewed } = await issue(customer.id, id);
  assert.equal((await arrive(provider.id, id, renewed)).ok, true);
});

test('the code of one booking does not work for another', async () => {
  const one = await createBooking(db, { status: 'on_the_way' });
  const two = await createBooking(db, { status: 'on_the_way' });
  const { code } = await issue(one.customer.id, one.id);
  await issue(two.customer.id, two.id);
  assert.deepEqual(await arrive(two.provider.id, two.id, code), refused('CODE_INVALID'));
});

// Access

test('only both sides read a booking', async () => {
  const { provider, customer, id } = await createBooking(db);
  const count = async (userId) =>
    (await query(userId, 'select id from public.bookings where id = $1', [id])).length;
  assert.equal(await count(customer.id), 1);
  assert.equal(await count(provider.id), 1);
  assert.equal(await count((await createRival(db, provider)).id), 0);
  assert.equal(await count((await createAdmin(db)).id), 0);
  assert.equal(await count(null), 0);
});

test('the chat and the address stay open to the provider until the booking ends', async () => {
  const { provider, customer, requestId, negotiationId, id } = await createBooking(db);
  const send = (userId) =>
    rpc(db, userId, 'send_message', {
      p_negotiation_id: negotiationId,
      p_body: 'أهلًا',
      p_image_path: null,
    });
  const messages = async (userId) =>
    (
      await query(userId, 'select id from public.chat_messages where negotiation_id = $1', [
        negotiationId,
      ])
    ).length;
  const address = () => rpc(db, provider.id, 'get_request', { p_request_id: requestId });

  let sent = 0;
  for (const status of statuses.slice(0, 5)) {
    await setStatus(id, status);
    await send(customer.id);
    await send(provider.id);
    sent += 2;
    assert.equal(await messages(customer.id), sent, status);
    assert.equal(await messages(provider.id), sent, status);
    assert.equal((await address()).address.street, 'شارع 9');
  }
  for (const status of ['completed', 'cancelled']) {
    await setStatus(id, status);
    for (const user of [customer, provider]) {
      await fails(send(user.id), 'CHAT_CLOSED', status);
      assert.equal(await messages(user.id), 0, status);
    }
    await fails(address(), 'NOT_FOUND', status);
  }
});
