import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import { asUser, createCustomer, rpc } from './helpers/accounts.mjs';
import { createBooking } from './helpers/bookings.mjs';
import { createDatabase } from './helpers/database.mjs';
import { createRival, submitOffer } from './helpers/offers.mjs';
import { at, createRequest, insertBooking } from './helpers/requests.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const fails = (promise, message, note) => assert.rejects(promise, { message }, note);

async function createCompleted() {
  const booking = await createBooking(db, { status: 'awaiting_confirmation' });
  await rpc(db, booking.customer.id, 'respond_completion', {
    p_booking_id: booking.id,
    p_done: true,
  });
  return booking;
}

const review = (userId, bookingId, overrides) =>
  rpc(db, userId, 'submit_review', {
    p_booking_id: bookingId,
    p_overall: 4,
    p_quality: 5,
    p_punctuality: 3,
    p_professionalism: 1,
    p_comment: null,
    ...overrides,
  });

const reply = (userId, reviewId, body = 'شكرًا لك') =>
  rpc(db, userId, 'reply_review', { p_review_id: reviewId, p_body: body });

const reviewOf = async (bookingId) =>
  (await db.query('select * from public.reviews where booking_id = $1', [bookingId])).rows[0];

/** Completes another booking of the provider with a review of `overall` stars. */
async function addReview(providerId, overall) {
  const id = await insertBooking(db, providerId);
  const { rows } = await db.query(
    `update public.bookings set status = 'completed' where id = $1 returning customer_id`,
    [id],
  );
  await review(rows[0].customer_id, id, { p_overall: overall });
}

test('the customer reviews a completed booking once', async () => {
  const { provider, customer, id } = await createCompleted();
  await review(customer.id, id, { p_comment: '  شغل ممتاز ' });
  const { id: reviewId, created_at: createdAt, ...saved } = await reviewOf(id);
  assert.ok(createdAt instanceof Date);
  assert.deepEqual(saved, {
    booking_id: id,
    provider_id: provider.id,
    overall: 4,
    quality: 5,
    punctuality: 3,
    professionalism: 1,
    comment: 'شغل ممتاز',
    reply: null,
  });
  const { rows } = await db.query(
    `select data from public.notifications where user_id = $1 and type = 'review_received'`,
    [provider.id],
  );
  assert.deepEqual(rows, [{ data: { booking_id: id, review_id: reviewId } }]);

  await fails(review(customer.id, id, { p_overall: 1 }), 'ALREADY_REVIEWED');
  assert.equal((await reviewOf(id)).overall, 4);
});

test('a review needs four ratings from 1 to 5, and the comment is optional', async () => {
  const { customer, id } = await createCompleted();
  for (const name of ['p_overall', 'p_quality', 'p_punctuality', 'p_professionalism']) {
    for (const stars of [null, 0, 6]) {
      await fails(review(customer.id, id, { [name]: stars }), 'INVALID_INPUT', `${name} ${stars}`);
    }
  }
  await fails(review(customer.id, id, { p_comment: 'x'.repeat(1001) }), 'INVALID_INPUT');
  await review(customer.id, id, { p_comment: ' \n ' });
  assert.equal((await reviewOf(id)).comment, null);
});

test('nobody else reviews, and not before the booking is completed', async () => {
  const waiting = await createBooking(db, { status: 'awaiting_confirmation' });
  await fails(review(waiting.customer.id, waiting.id), 'INVALID_TRANSITION');
  const cancelled = await createBooking(db);
  await rpc(db, cancelled.customer.id, 'cancel_booking', {
    p_booking_id: cancelled.id,
    p_reason: 'other',
    p_note: null,
  });
  await fails(review(cancelled.customer.id, cancelled.id), 'INVALID_TRANSITION');

  const { provider, customer, id } = await createCompleted();
  await fails(review(provider.id, id), 'NOT_FOUND');
  await fails(review((await createCustomer(db)).id, id), 'NOT_FOUND');
  await fails(review(customer.id, randomUUID()), 'NOT_FOUND');
});

test('the provider answers a review once', async () => {
  const { provider, customer, id } = await createCompleted();
  await review(customer.id, id);
  const { id: reviewId } = await reviewOf(id);
  for (const user of [customer, await createRival(db, provider)]) {
    await fails(reply(user.id, reviewId), 'NOT_FOUND');
  }
  await fails(reply(provider.id, randomUUID()), 'NOT_FOUND');
  for (const body of [null, ' ', 'x'.repeat(1001)]) {
    await fails(reply(provider.id, reviewId, body), 'INVALID_INPUT');
  }
  await reply(provider.id, reviewId, ' شكرًا لك ');
  await fails(reply(provider.id, reviewId, 'رد آخر'), 'ALREADY_REPLIED');
  assert.equal((await reviewOf(id)).reply, 'شكرًا لك');
});

test('everyone who is signed in reads reviews, and nobody changes one directly', async () => {
  const { customer, id } = await createCompleted();
  await review(customer.id, id);
  const stranger = await createCustomer(db);
  const { rows } = await asUser(db, stranger.id, (tx) =>
    tx.query('select overall, comment, reply from public.reviews where booking_id = $1', [id]),
  );
  assert.deepEqual(rows, [{ overall: 4, comment: null, reply: null }]);
  for (const sql of [
    'update public.reviews set overall = 5',
    'delete from public.reviews',
    `insert into public.reviews (booking_id) values ('${id}')`,
  ]) {
    await assert.rejects(
      asUser(db, customer.id, (tx) => tx.query(sql)),
      /permission denied for table reviews/,
    );
  }
});

test('the reputation is the same in the list, the page, and the offers', async () => {
  const { provider, customer, id } = await createCompleted();
  const { id: requestId, customer: other } = await createRequest(db, provider);
  // The completed booking still holds its hour at 11:00.
  await submitOffer(db, provider.id, requestId, { p_arrival_at: at('10:00') });

  const pick = ({ rating, reviews_count, completed_count, is_new }) => [
    rating === null ? null : Number(rating),
    reviews_count,
    completed_count,
    is_new,
  ];
  const expectEverywhere = async (expected) => {
    const listed = await rpc(db, customer.id, 'list_providers', {
      p_category_id: provider.args.p_category_ids[0],
      p_area_id: null,
    });
    const page = await rpc(db, customer.id, 'get_provider_public', { p_provider_id: provider.id });
    const offers = await rpc(db, other.id, 'list_offers', { p_request_id: requestId });
    assert.deepEqual([listed[0], page, offers[0]].map(pick), [expected, expected, expected]);
  };

  // Completed, but without a review.
  await expectEverywhere([null, 0, 1, false]);
  await review(customer.id, id); // 4 stars
  await expectEverywhere([4, 1, 1, false]);
  await addReview(provider.id, 5);
  await addReview(provider.id, 5);
  await expectEverywhere([4.67, 3, 3, false]);
});
