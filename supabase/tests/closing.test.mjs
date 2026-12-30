import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import { asUser, createCustomer, rpc } from './helpers/accounts.mjs';
import { confirmArgs, createAgreement, createBooking } from './helpers/bookings.mjs';
import { createDatabase } from './helpers/database.mjs';
import { createNegotiation, createOffer, createRival, submitOffer } from './helpers/offers.mjs';
import { at, createRequest, insertBooking, minutesFromNow } from './helpers/requests.mjs';

const day = 24 * 60;

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const fails = (promise, message, note) => assert.rejects(promise, { message }, note);

async function rowOf(table, id) {
  return (await db.query(`select * from public.${table} where id = $1`, [id])).rows[0];
}

const statusOf = async (table, id) => (await rowOf(table, id)).status;

const cancel = (userId, id, reason = 'other', note = null) =>
  rpc(db, userId, 'cancel_booking', { p_booking_id: id, p_reason: reason, p_note: note });
const respond = (userId, id, done) =>
  rpc(db, userId, 'respond_completion', { p_booking_id: id, p_done: done });
const runTasks = () => db.query('select private.run_scheduled_tasks()');

/** The types of the notifications of a user about a request, oldest first. */
async function notificationsOf(userId, requestId) {
  const { rows } = await db.query(
    `select type from public.notifications
     where user_id = $1 and data ->> 'request_id' = $2 order by created_at`,
    [userId, requestId],
  );
  return rows.map((row) => row.type);
}

async function availableTo(providerId) {
  const requests = await rpc(db, providerId, 'list_available_requests');
  return requests.map((request) => request.request_id);
}

const commissionOf = async (bookingId) =>
  (
    await db.query('select * from public.commission_entries where booking_id = $1', [bookingId])
  ).rows.map((entry) => entry.amount_piasters);

const debtOf = async (providerId) => (await rpc(db, providerId, 'get_wallet')).debt_piasters;

/** Moves the window of a request to these minutes from now. */
const moveWindow = (requestId, start, end) =>
  db.query('update public.service_requests set window_start = $2, window_end = $3 where id = $1', [
    requestId,
    minutesFromNow(start),
    minutesFromNow(end),
  ]);

const setDeadline = (requestId, minutes) =>
  db.query('update public.service_requests set renewal_deadline = $2 where id = $1', [
    requestId,
    minutesFromNow(minutes),
  ]);

const setAppointment = (id, minutes) =>
  db.query('update public.bookings set appointment_at = $2 where id = $1', [
    id,
    minutesFromNow(minutes),
  ]);

const setCompletionRequested = (id, minutes) =>
  db.query('update public.bookings set completion_requested_at = $2 where id = $1', [
    id,
    minutesFromNow(minutes),
  ]);

/** Gives the provider a debt from another booking. */
const addDebt = async (providerId, piasters) =>
  db.query(
    `insert into public.commission_entries (provider_id, booking_id, kind, amount_piasters)
     values ($1, $2, 'commission', $3)`,
    [providerId, await insertBooking(db, providerId), piasters],
  );

// Cancelling

for (const status of ['confirmed', 'on_the_way', 'arrived', 'in_progress']) {
  test(`the customer cancels a booking that is ${status}, and the request closes`, async () => {
    const { provider, customer, requestId, negotiationId, offerId, id } = await createBooking(db, {
      status,
    });
    const rival = await createRival(db, provider);
    await cancel(customer.id, id, 'found_faster', '  سافرت ');

    const booking = await rowOf('bookings', id);
    assert.equal(booking.status, 'cancelled');
    assert.equal(booking.cancelled_by, 'customer');
    assert.equal(booking.cancel_reason, 'found_faster');
    assert.equal(booking.cancel_note, 'سافرت');
    const request = await rowOf('service_requests', requestId);
    assert.equal(request.status, 'cancelled');
    assert.equal(request.renewal_deadline, null);
    assert.equal(await statusOf('negotiations', negotiationId), 'ended');
    assert.equal(await statusOf('offers', offerId), 'closed');
    assert.equal((await notificationsOf(provider.id, requestId)).at(-1), 'booking_cancelled');
    assert.ok(!(await notificationsOf(customer.id, requestId)).includes('booking_cancelled'));

    assert.deepEqual(await commissionOf(id), []);
    assert.deepEqual(await availableTo(rival.id), []);
    await fails(rpc(db, provider.id, 'get_request', { p_request_id: requestId }), 'NOT_FOUND');
    await fails(
      rpc(db, customer.id, 'send_message', {
        p_negotiation_id: negotiationId,
        p_body: 'أهلًا',
        p_image_path: null,
      }),
      'CHAT_CLOSED',
    );
  });
}

for (const status of ['confirmed', 'on_the_way', 'arrived']) {
  test(`the provider cancels a booking that is ${status}, and the request opens again`, async () => {
    const { provider, customer, requestId, offerId, id } = await createBooking(db, { status });
    const rival = await createRival(db, provider);
    await cancel(provider.id, id, 'emergency');

    assert.equal((await rowOf('bookings', id)).cancelled_by, 'provider');
    const request = await rowOf('service_requests', requestId);
    assert.equal(request.status, 'open');
    assert.ok(Math.abs(request.renewal_deadline - new Date(minutesFromNow(day))) < 60000);
    assert.equal((await notificationsOf(customer.id, requestId)).at(-1), 'booking_cancelled');

    // The old offer does not come back.
    assert.equal(await statusOf('offers', offerId), 'closed');
    assert.deepEqual(await rpc(db, customer.id, 'list_offers', { p_request_id: requestId }), []);

    // The one who cancelled never sees the request again, and the others hear about it.
    assert.deepEqual(await availableTo(provider.id), []);
    await fails(rpc(db, provider.id, 'get_request', { p_request_id: requestId }), 'NOT_FOUND');
    await fails(submitOffer(db, provider.id, requestId), 'NOT_FOUND');
    assert.ok(!(await notificationsOf(provider.id, requestId)).includes('request_reopened'));
    assert.deepEqual(await notificationsOf(rival.id, requestId), ['request_reopened']);
    assert.deepEqual(await availableTo(rival.id), [requestId]);
  });
}

test('a request that was opened again can be booked with someone else', async () => {
  const { provider, customer, requestId, id } = await createBooking(db);
  const rival = await createRival(db, provider);
  await cancel(provider.id, id);
  const offerId = await submitOffer(db, rival.id, requestId);
  const negotiationId = await rpc(db, customer.id, 'start_negotiation', { p_offer_id: offerId });
  await rpc(db, customer.id, 'accept_proposal', { p_negotiation_id: negotiationId, p_version: 1 });
  const second = await rpc(db, customer.id, 'confirm_booking', confirmArgs(negotiationId));
  assert.notEqual(second, id);
  assert.equal(await statusOf('bookings', id), 'cancelled');
  const request = await rowOf('service_requests', requestId);
  assert.equal(request.status, 'booked');
  assert.equal(request.renewal_deadline, null);
});

test('cancelling gives the time back to the provider', async () => {
  const { provider, customer, id } = await createBooking(db); // at 11:00
  const { id: other } = await createRequest(db, provider, {
    p_window_start: at('10:30'),
    p_window_end: at('11:30'),
  });
  assert.deepEqual(await availableTo(provider.id), []);
  await cancel(customer.id, id);
  assert.deepEqual(await availableTo(provider.id), [other]);
  await submitOffer(db, provider.id, other, { p_arrival_at: at('11:00') });
});

test('a cancelled booking forgets its arrival code', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'on_the_way' });
  const { code } = await rpc(db, customer.id, 'issue_arrival_code', { p_booking_id: id });
  await cancel(customer.id, id);
  await fails(
    rpc(db, provider.id, 'confirm_arrival', { p_booking_id: id, p_code: code }),
    'INVALID_TRANSITION',
  );
  const { rows } = await db.query('select from public.arrival_codes where booking_id = $1', [id]);
  assert.equal(rows.length, 0);
});

test('after the window the customer is asked for a new one, which the provider never sees', async () => {
  const { provider, customer, requestId, id } = await createBooking(db);
  const rival = await createRival(db, provider);
  await moveWindow(requestId, -120, -1);
  await cancel(provider.id, id, 'time_misjudged');
  const notifications = await notificationsOf(customer.id, requestId);
  assert.equal(notifications.at(-1), 'request_needs_new_time');
  assert.ok(!notifications.includes('booking_cancelled'));
  assert.deepEqual(await notificationsOf(rival.id, requestId), []);

  await rpc(db, customer.id, 'reschedule_request', {
    p_request_id: requestId,
    p_window_start: at('14:00'),
    p_window_end: at('16:00'),
  });
  assert.equal((await rowOf('service_requests', requestId)).renewal_deadline, null);
  assert.deepEqual(await notificationsOf(rival.id, requestId), ['request_available']);
  assert.deepEqual(await availableTo(provider.id), []);
});

test('an absent customer closes the request, 15 minutes after the appointment', async () => {
  const { provider, customer, requestId, id } = await createBooking(db, { status: 'on_the_way' });
  const absent = () => cancel(provider.id, id, 'customer_absent');
  await setAppointment(id, -14);
  await fails(absent(), 'TOO_EARLY');
  assert.equal(await statusOf('bookings', id), 'on_the_way');
  await setAppointment(id, -15);
  await absent();
  assert.equal((await rowOf('bookings', id)).cancel_reason, 'customer_absent');
  const request = await rowOf('service_requests', requestId);
  assert.equal(request.status, 'cancelled');
  assert.equal(request.renewal_deadline, null);
  assert.equal((await notificationsOf(customer.id, requestId)).at(-1), 'booking_cancelled');

  for (const status of ['confirmed', 'arrived']) {
    const other = await createBooking(db, { status });
    await setAppointment(other.id, -60);
    await fails(cancel(other.provider.id, other.id, 'customer_absent'), 'INVALID_TRANSITION');
  }
});

test('each side cancels only its own way', async () => {
  const { provider, customer, id } = await createBooking(db);
  for (const reason of [null, '', 'emergency', 'customer_absent']) {
    await fails(cancel(customer.id, id, reason), 'INVALID_INPUT', reason);
  }
  for (const reason of [null, '', 'found_faster', 'schedule_changed']) {
    await fails(cancel(provider.id, id, reason), 'INVALID_INPUT', reason);
  }
  await fails(cancel(customer.id, id, 'other', 'x'.repeat(501)), 'INVALID_INPUT');
  await fails(cancel((await createRival(db, provider)).id, id), 'NOT_FOUND');
  await fails(cancel(customer.id, randomUUID()), 'NOT_FOUND');
  assert.equal(await statusOf('bookings', id), 'confirmed');
});

test('nobody cancels too late', async () => {
  const working = await createBooking(db, { status: 'in_progress' });
  await fails(cancel(working.provider.id, working.id), 'INVALID_TRANSITION');
  const waiting = await createBooking(db, { status: 'awaiting_confirmation' });
  const done = await createBooking(db, { status: 'awaiting_confirmation' });
  await respond(done.customer.id, done.id, true);
  const cancelled = await createBooking(db);
  await cancel(cancelled.customer.id, cancelled.id);
  for (const { provider, customer, id } of [waiting, done, cancelled]) {
    await fails(cancel(customer.id, id), 'INVALID_TRANSITION');
    await fails(cancel(provider.id, id), 'INVALID_TRANSITION');
  }
});

test('neither side reads the note of a cancellation', async () => {
  const { provider, customer, id } = await createBooking(db);
  await cancel(customer.id, id, 'other', 'سبب خاص');
  for (const user of [provider, customer]) {
    const read = (column) =>
      asUser(db, user.id, (tx) =>
        tx.query(`select ${column} as value from public.bookings where id = $1`, [id]),
      );
    assert.equal((await read('cancel_reason')).rows[0].value, 'other');
    await assert.rejects(read('cancel_note'), /permission denied for table bookings/);
  }
});

// Completing

test('a customer who confirms closes the booking at once, with a commission of 2%', async () => {
  const { provider, customer, requestId, negotiationId, id } = await createBooking(db, {
    status: 'awaiting_confirmation',
  });
  await respond(customer.id, id, true);
  const booking = await rowOf('bookings', id);
  assert.equal(booking.status, 'completed');
  assert.equal(booking.customer_said_done, true);
  assert.equal(await statusOf('service_requests', requestId), 'completed');
  assert.deepEqual(await commissionOf(id), [1000]); // of 50000
  assert.equal(await debtOf(provider.id), 1000);

  await fails(rpc(db, provider.id, 'get_request', { p_request_id: requestId }), 'NOT_FOUND');
  await fails(
    rpc(db, provider.id, 'send_message', {
      p_negotiation_id: negotiationId,
      p_body: 'شكرًا',
      p_image_path: null,
    }),
    'CHAT_CLOSED',
  );
  for (const done of [true, false]) {
    await fails(respond(customer.id, id, done), 'INVALID_TRANSITION');
  }
  assert.equal(await debtOf(provider.id), 1000);
});

test('the commission is rounded down to a whole piaster', async () => {
  for (const [price, commission] of [
    [49, 0],
    [50, 1],
    [12399, 247],
  ]) {
    const { customer, id } = await createBooking(db, {
      status: 'awaiting_confirmation',
      p_price_piasters: price,
      p_deposit_piasters: 0,
      p_cancellation_fee_piasters: 0,
    });
    await respond(customer.id, id, true);
    assert.deepEqual(await commissionOf(id), [commission]);
  }
});

test('"not done" is recorded and told once, and does not move the deadline', async () => {
  const { provider, customer, requestId, id } = await createBooking(db, {
    status: 'awaiting_confirmation',
  });
  await setCompletionRequested(id, -59);
  const before = await rowOf('bookings', id);
  await respond(customer.id, id, false);
  await respond(customer.id, id, false);
  const answered = await rowOf('bookings', id);
  assert.deepEqual(answered, { ...before, customer_said_done: false });
  const told = (await notificationsOf(provider.id, requestId)).filter(
    (type) => type === 'customer_not_done',
  );
  assert.equal(told.length, 1);

  await runTasks();
  assert.equal(await statusOf('bookings', id), 'awaiting_confirmation');
  await setCompletionRequested(id, -60);
  await runTasks();
  assert.equal(await statusOf('bookings', id), 'completed');
  assert.deepEqual(await commissionOf(id), [1000]);
});

test('a customer can still confirm after "not done"', async () => {
  const { customer, id } = await createBooking(db, { status: 'awaiting_confirmation' });
  await respond(customer.id, id, false);
  await respond(customer.id, id, true);
  assert.equal(await statusOf('bookings', id), 'completed');
});

test('only the customer answers, and only while the provider waits', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'in_progress' });
  await fails(respond(customer.id, id, true), 'INVALID_TRANSITION');
  await rpc(db, provider.id, 'request_completion', { p_booking_id: id });
  await fails(respond(provider.id, id, true), 'NOT_FOUND');
  await fails(respond((await createCustomer(db)).id, id, true), 'NOT_FOUND');
  await fails(respond(customer.id, randomUUID(), true), 'NOT_FOUND');
  await fails(respond(customer.id, id, null), 'INVALID_INPUT');
  assert.equal(await statusOf('bookings', id), 'awaiting_confirmation');
});

test('without an answer the booking completes after an hour, once', async () => {
  const { provider, customer, requestId, id } = await createBooking(db, {
    status: 'awaiting_confirmation',
  });
  const working = await createBooking(db, { status: 'in_progress' });
  await runTasks();
  assert.equal(await statusOf('bookings', id), 'awaiting_confirmation');

  await setCompletionRequested(id, -61);
  await runTasks();
  await runTasks();
  const booking = await rowOf('bookings', id);
  assert.equal(booking.status, 'completed');
  assert.equal(booking.customer_said_done, null);
  assert.equal(await statusOf('service_requests', requestId), 'completed');
  assert.equal(await debtOf(provider.id), 1000);
  assert.deepEqual((await notificationsOf(customer.id, requestId)).slice(-2), [
    'completion_requested',
    'booking_status_changed',
  ]);
  assert.equal(await statusOf('bookings', working.id), 'in_progress');
});

// The debt

test('a debt of 4999 allows an offer, and 5000 does not until it is settled', async () => {
  const { provider } = await createBooking(db, { status: 'awaiting_confirmation' });
  const { id: requestId } = await createRequest(db, provider, {
    p_window_start: at('14:00'),
    p_window_end: at('16:00'),
  });
  const offer = () => submitOffer(db, provider.id, requestId, { p_arrival_at: at('15:00') });
  await addDebt(provider.id, 5000);
  await fails(offer(), 'PROVIDER_BLOCKED');

  await rpc(db, provider.id, 'settle_debt_demo');
  await rpc(db, provider.id, 'settle_debt_demo'); // nothing is left to settle
  assert.equal(await debtOf(provider.id), 0);
  const { rows } = await db.query(
    `select amount_piasters from public.commission_entries
     where provider_id = $1 and kind = 'settlement'`,
    [provider.id],
  );
  assert.deepEqual(rows, [{ amount_piasters: -5000 }]);

  await addDebt(provider.id, 4999);
  await offer();
});

test('the provider is told only when the debt reaches the limit', async () => {
  const { provider, customer, id } = await createBooking(db, { status: 'awaiting_confirmation' });
  const told = async () =>
    (
      await db.query(
        `select from public.notifications where user_id = $1 and type = 'debt_limit_reached'`,
        [provider.id],
      )
    ).rows.length;
  await addDebt(provider.id, 3999);
  await respond(customer.id, id, true);
  assert.equal(await debtOf(provider.id), 4999);
  assert.equal(await told(), 0);

  await rpc(db, provider.id, 'settle_debt_demo');
  await addDebt(provider.id, 4000);
  const complete = async () => {
    const bookingId = await insertBooking(db, provider.id);
    await db.query(
      `update public.bookings
       set status = 'awaiting_confirmation', completion_requested_at = now() where id = $1`,
      [bookingId],
    );
    const { customer_id: customerId } = await rowOf('bookings', bookingId);
    await respond(customerId, bookingId, true);
  };
  await complete();
  assert.equal(await debtOf(provider.id), 5000);
  assert.equal(await told(), 1);
  await complete();
  assert.equal(await told(), 1);
});

test('only a verified provider settles a debt', async () => {
  await fails(rpc(db, (await createCustomer(db)).id, 'settle_debt_demo'), 'PROVIDER_NOT_VERIFIED');
});

// Expiring

test('a request expires after its window, and says why', async () => {
  const { provider, customer, requestId, offerId } = await createOffer(db);
  const { id: quietId, customer: quiet } = await createRequest(db, provider);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'open');

  await moveWindow(requestId, -60, 0);
  await moveWindow(quietId, -60, 0);
  await runTasks();
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'expired');
  assert.equal(await statusOf('offers', offerId), 'closed');
  assert.deepEqual(await notificationsOf(customer.id, requestId), [
    'offer_received',
    'request_expired_no_agreement',
  ]);
  assert.equal((await notificationsOf(provider.id, requestId)).at(-1), 'offer_closed');
  assert.deepEqual(await notificationsOf(quiet.id, quietId), ['request_expired_no_offers']);
});

for (const [status, create] of [
  ['active', createNegotiation],
  ['agreed', createAgreement],
]) {
  test(`a negotiation that is ${status} ends with the request`, async () => {
    const { provider, customer, requestId, offerId, id } = await create(db);
    await moveWindow(requestId, -60, 1);
    await runTasks();
    assert.equal(await statusOf('service_requests', requestId), 'open');
    assert.equal(await statusOf('negotiations', id), status);

    await moveWindow(requestId, -60, 0);
    await runTasks();
    assert.equal(await statusOf('service_requests', requestId), 'expired');
    assert.equal(await statusOf('negotiations', id), 'ended');
    assert.equal(await statusOf('offers', offerId), 'closed');
    assert.equal(
      (await notificationsOf(customer.id, requestId)).at(-1),
      'request_expired_no_agreement',
    );
    assert.equal((await notificationsOf(provider.id, requestId)).at(-1), 'offer_closed');
  });
}

test('agreed terms wait while the customer can still choose a new window', async () => {
  const { requestId, id } = await createAgreement(db);
  await moveWindow(requestId, -60, 0);
  await setDeadline(requestId, 60);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'open');
  assert.equal(await statusOf('negotiations', id), 'agreed');

  await setDeadline(requestId, 0);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'expired');
  assert.equal(await statusOf('negotiations', id), 'ended');
});

test('a booked request does not expire', async () => {
  const { requestId } = await createBooking(db);
  await moveWindow(requestId, -60, 0);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'booked');
});

test('after a cancellation the request waits for a new time, and asks for it once', async () => {
  const { provider, customer, requestId, id } = await createBooking(db);
  await cancel(provider.id, id);
  await runTasks();
  assert.equal((await notificationsOf(customer.id, requestId)).at(-1), 'booking_cancelled');

  await moveWindow(requestId, -60, 0);
  await runTasks();
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'open');
  assert.deepEqual((await notificationsOf(customer.id, requestId)).slice(-2), [
    'booking_cancelled',
    'request_needs_new_time',
  ]);

  await setDeadline(requestId, 0);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'expired');
  assert.equal(
    (await notificationsOf(customer.id, requestId)).at(-1),
    'request_expired_no_new_time',
  );
});

test('a cancellation after the window is not followed by a second question', async () => {
  const { provider, customer, requestId, id } = await createBooking(db);
  await moveWindow(requestId, -60, -1);
  await cancel(provider.id, id);
  await runTasks();
  const asked = (await notificationsOf(customer.id, requestId)).filter(
    (type) => type === 'request_needs_new_time',
  );
  assert.equal(asked.length, 1);
});

test('a window that ends after the deadline still counts', async () => {
  const { provider, customer, requestId, id } = await createBooking(db); // in two days
  await cancel(provider.id, id);
  await setDeadline(requestId, -1);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'open');
  await moveWindow(requestId, -60, 0);
  await runTasks();
  assert.equal(await statusOf('service_requests', requestId), 'expired');
  assert.equal((await notificationsOf(customer.id, requestId)).at(-1), 'request_expired_no_offers');
});

test('users cannot run the scheduled tasks', async () => {
  const customer = await createCustomer(db);
  await assert.rejects(
    asUser(db, customer.id, (tx) => tx.query('select private.run_scheduled_tasks()')),
    /permission denied for function run_scheduled_tasks/,
  );
});
