// Section 5.2 of the plan: who sees a request, and which bookings overlap.
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { asUser, createArea, createCategory, createProvider, rpc } from './helpers/accounts.mjs';
import { createDatabase } from './helpers/database.mjs';
import { at, bookProvider, createRequest, minutesFromNow } from './helpers/requests.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

/** Whether the user reads the request in the table, the details RPC, and the list, which agree. */
async function sees(userId, requestId) {
  const { rows } = await asUser(db, userId, (tx) =>
    tx.query('select id from public.service_requests where id = $1', [requestId]),
  );
  const inTable = rows.length === 1;
  const inDetails = await rpc(db, userId, 'get_request', { p_request_id: requestId }).then(
    () => true,
    (error) => {
      assert.equal(error.message, 'NOT_FOUND');
      return false;
    },
  );
  const inList = await rpc(db, userId, 'list_available_requests').then(
    (list) => list.some((request) => request.request_id === requestId),
    (error) => {
      assert.equal(error.message, 'PROVIDER_NOT_VERIFIED');
      return false;
    },
  );
  assert.equal(inDetails, inTable);
  assert.equal(inList, inTable);
  return inTable;
}

async function freeStart(providerId, from, to, now) {
  const { rows } = await db.query(
    `select private.has_free_start($1, $2, $3, $4, interval '60 minutes') as free`,
    [providerId, from, to, now],
  );
  return rows[0].free;
}

test('a verified provider sees a request of their category and area', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider);
  assert.equal(await sees(provider.id, id), true);
});

test('a pending or rejected provider sees nothing', async () => {
  for (const status of ['pending', 'rejected']) {
    const provider = await createProvider(db, { status });
    const { id } = await createRequest(db, provider);
    assert.equal(await sees(provider.id, id), false, status);
  }
});

test('another category or another area hides the request', async () => {
  const provider = await createProvider(db);
  const { id: inOtherCategory } = await createRequest(db, provider, {
    p_category_id: await createCategory(db),
  });
  const { id: inOtherArea } = await createRequest(db, provider, {
    p_address: { area_id: await createArea(db), street: 'شارع 9', building: '12' },
  });
  assert.equal(await sees(provider.id, inOtherCategory), false);
  assert.equal(await sees(provider.id, inOtherArea), false);
});

test('providers do not see their own request as a job', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider, { customer: provider });
  assert.deepEqual(await rpc(db, provider.id, 'list_available_requests'), []);
  // As its customer they still read it.
  assert.equal((await rpc(db, provider.id, 'get_request', { p_request_id: id })).id, id);
});

test('only open requests are shown', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider);
  for (const status of ['booked', 'completed', 'cancelled', 'expired']) {
    await db.query('update public.service_requests set status = $2 where id = $1', [id, status]);
    assert.equal(await sees(provider.id, id), false, status);
  }
});

test('a provider booked at 9:00 sees only windows with a free start', async () => {
  const provider = await createProvider(db);
  await bookProvider(db, provider.id, at('9:00'));
  const cases = [
    ['10:00', '12:00', true],
    ['9:00', '11:00', true],
    ['9:00', '10:00', false],
    ['8:30', '9:45', false],
    ['7:00', '9:00', true], // 7:00 to 8:00 is free
    ['8:00', '9:00', true], // exactly 8:00 is free
    ['8:01', '10:00', false],
  ];
  for (const [start, end, expected] of cases) {
    const { id } = await createRequest(db, provider, {
      p_window_start: at(start),
      p_window_end: at(end),
    });
    assert.equal(await sees(provider.id, id), expected, `${start} to ${end}`);
  }
});

test('two bookings can close a window that each one leaves open', async () => {
  const provider = await createProvider(db);
  await bookProvider(db, provider.id, at('9:00'));
  assert.equal(await freeStart(provider.id, at('9:30'), at('11:00'), at('1:00')), true);
  await bookProvider(db, provider.id, at('10:30'));
  // Only 10:00 is an hour from 9:00, and it is too close to 10:30.
  assert.equal(await freeStart(provider.id, at('9:30'), at('11:00'), at('1:00')), false);
});

test('the part of a window that has passed does not count', async () => {
  const provider = await createProvider(db);
  const from = at('10:00');
  const to = at('12:00');
  assert.equal(await freeStart(provider.id, from, to, at('11:59')), true);
  assert.equal(await freeStart(provider.id, from, to, to), false);
  await bookProvider(db, provider.id, at('12:00'));
  assert.equal(await freeStart(provider.id, from, to, at('11:00')), true);
  assert.equal(await freeStart(provider.id, from, to, at('11:01')), false);
});

test('the request comes back when the booking is cancelled', async () => {
  const provider = await createProvider(db);
  const { id } = await createRequest(db, provider);
  const blockId = await bookProvider(db, provider.id, at('11:00'));
  await db.query(
    'update public.service_requests set window_start = $2, window_end = $3 where id = $1',
    [id, at('10:30'), at('11:30')],
  );
  assert.equal(await sees(provider.id, id), false);
  await db.query('update public.provider_time_blocks set active = false where id = $1', [blockId]);
  assert.equal(await sees(provider.id, id), true);
});

test('one provider cannot hold overlapping bookings', async () => {
  const provider = await createProvider(db);
  const other = await createProvider(db);
  const blockId = await bookProvider(db, provider.id, at('9:00'));
  for (const clock of ['8:01', '8:30', '9:00', '9:59']) {
    await assert.rejects(
      bookProvider(db, provider.id, at(clock)),
      /conflicting key value violates exclusion constraint/,
      clock,
    );
  }
  await bookProvider(db, provider.id, at('8:00'));
  await bookProvider(db, provider.id, at('10:00'));
  await bookProvider(db, other.id, at('9:00'));

  await db.query('update public.provider_time_blocks set active = false where id = $1', [blockId]);
  await bookProvider(db, provider.id, at('9:00'));
});

test('a new request notifies the matching providers only', async () => {
  const provider = await createProvider(db);
  const services = {
    p_category_ids: provider.args.p_category_ids,
    p_area_ids: provider.args.p_area_ids,
  };
  const second = await createProvider(db, services);
  const pending = await createProvider(db, { ...services, status: 'pending' });
  const busy = await createProvider(db, services);
  await bookProvider(db, busy.id, at('11:00'));
  const stranger = await createProvider(db);

  // The second provider is the customer here.
  const { id } = await createRequest(db, provider, {
    customer: second,
    p_window_start: at('10:30'),
    p_window_end: at('11:30'),
  });
  const { rows } = await db.query(
    `select user_id, audience, data from public.notifications
     where type = 'request_available' and user_id = any ($1)`,
    [[provider.id, second.id, pending.id, busy.id, stranger.id]],
  );
  assert.deepEqual(rows, [
    { user_id: provider.id, audience: 'provider', data: { request_id: id } },
  ]);
});

test('the list has the contract fields, newest first', async () => {
  const provider = await createProvider(db);
  const { id: older } = await createRequest(db, provider);
  const { id: newer } = await createRequest(db, provider, {
    p_window_start: minutesFromNow(-30),
    p_window_end: minutesFromNow(30),
  });
  const list = await rpc(db, provider.id, 'list_available_requests');
  assert.deepEqual(
    list.map((request) => request.request_id),
    [newer, older],
  );
  const { created_at: createdAt, ...request } = list[1];
  assert.ok(createdAt instanceof Date);
  assert.deepEqual(request, {
    request_id: older,
    customer_name: 'عميل تجريبي',
    category_id: provider.args.p_category_ids[0],
    area_id: provider.args.p_area_ids[0],
    description: 'حنفية المطبخ بتسرب',
    window_start: new Date(at('10:00')),
    window_end: new Date(at('12:00')),
    has_my_offer: false,
  });
});
