import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import {
  asUser,
  createAccount,
  createAdmin,
  createArea,
  createCategory,
  createCustomer,
  createProvider,
  imagePath,
  rpc,
  upload,
} from './helpers/accounts.mjs';
import { createDatabase } from './helpers/database.mjs';
import { address, at, createRequest, minutesFromNow, requestArgs } from './helpers/requests.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const fails = (promise, message, note) => assert.rejects(promise, { message }, note);

async function query(userId, sql, parameters) {
  return (await asUser(db, userId, (tx) => tx.query(sql, parameters))).rows;
}

async function addAddress(userId, label = 'المنزل') {
  const rows = await query(
    userId,
    `insert into public.addresses (label, area_id, street, building)
     values ($1, $2, 'شارع 9', '12') returning id, is_default`,
    [label, await createArea(db)],
  );
  return rows[0];
}

async function defaultIds(userId) {
  const rows = await query(userId, 'select id from public.addresses where is_default');
  return rows.map((row) => row.id);
}

async function requestRow(id) {
  return (await db.query('select * from public.service_requests where id = $1', [id])).rows[0];
}

test('the first address is the default, and set_default_address moves it', async () => {
  const user = await createCustomer(db);
  const first = await addAddress(user.id);
  const second = await addAddress(user.id, 'الشغل');
  assert.equal(first.is_default, true);
  assert.equal(second.is_default, false);

  for (let i = 0; i < 2; i += 1) {
    await rpc(db, user.id, 'set_default_address', { p_address_id: second.id });
    assert.deepEqual(await defaultIds(user.id), [second.id]);
  }

  await query(user.id, 'delete from public.addresses where id = $1', [second.id]);
  assert.deepEqual(await defaultIds(user.id), []);
  assert.equal((await addAddress(user.id)).is_default, true);
});

test('users reach only their own addresses', async () => {
  const user = await createCustomer(db);
  const other = await createCustomer(db);
  const { id } = await addAddress(user.id);

  assert.deepEqual(await query(other.id, 'select id from public.addresses'), []);
  const change = "update public.addresses set label = 'x' where id = $1 returning id";
  assert.deepEqual(await query(other.id, change, [id]), []);
  assert.deepEqual(await query(user.id, change, [id]), [{ id }]);
  const remove = 'delete from public.addresses where id = $1 returning id';
  assert.deepEqual(await query(other.id, remove, [id]), []);
  await fails(rpc(db, other.id, 'set_default_address', { p_address_id: id }), 'NOT_FOUND');
  assert.deepEqual(await defaultIds(user.id), [id]);
});

test('the owner and the default flag of an address cannot be written directly', async () => {
  const user = await createCustomer(db);
  const { id } = await addAddress(user.id);
  for (const column of ['user_id = auth.uid()', 'is_default = false', 'id = gen_random_uuid()']) {
    await assert.rejects(
      query(user.id, `update public.addresses set ${column} where id = $1`, [id]),
      /permission denied/,
      column,
    );
  }
  await assert.rejects(
    query(
      user.id,
      `insert into public.addresses (user_id, label, area_id, street, building)
       select auth.uid(), 'x', area_id, 'x', '1' from public.addresses`,
    ),
    /permission denied/,
  );
});

test('create_request stores a trimmed copy of the address and the images in order', async () => {
  const provider = await createProvider(db);
  const customer = await createCustomer(db, 'منى');
  const paths = [];
  for (let i = 0; i < 5; i += 1) paths.push(await upload(db, customer.id, 'request-media'));
  const areaId = provider.args.p_area_ids[0];

  const { id } = await createRequest(db, provider, {
    customer,
    p_description: '  حنفية \n',
    p_address: address(areaId, {
      street: ' شارع 9 ',
      floor: '3',
      apartment: '  ',
      lat: 29.96,
      lng: 31.25,
      label: 'ignored',
    }),
    p_media_paths: paths,
  });

  const expected = {
    id,
    customer_id: customer.id,
    customer_name: 'منى',
    category_id: provider.args.p_category_ids[0],
    description: 'حنفية',
    area_id: areaId,
    status: 'open',
    renewal_deadline: null,
    address: {
      area_id: areaId,
      street: 'شارع 9',
      building: '12',
      floor: '3',
      apartment: null,
      landmark: null,
      lat: 29.96,
      lng: 31.25,
    },
    media_paths: paths,
  };
  for (const userId of [customer.id, provider.id]) {
    const {
      window_start: start,
      window_end: end,
      created_at: createdAt,
      ...details
    } = await rpc(db, userId, 'get_request', { p_request_id: id });
    assert.deepEqual(details, expected);
    assert.equal(new Date(start).toISOString(), at('10:00'));
    assert.equal(new Date(end).toISOString(), at('12:00'));
    assert.ok(Date.parse(createdAt) <= Date.now() + 1000);
  }
});

test('create_request refuses invalid input', async () => {
  const provider = await createProvider(db);
  const customer = await createCustomer(db);
  const other = await createCustomer(db);
  const areaId = provider.args.p_area_ids[0];
  const own = await upload(db, customer.id, 'request-media');
  const used = await upload(db, customer.id, 'request-media');
  await createRequest(db, provider, { customer, p_media_paths: [used] });
  const six = [];
  for (let i = 0; i < 6; i += 1) six.push(await upload(db, customer.id, 'request-media'));

  const cases = {
    'no category': { p_category_id: null },
    'unknown category': { p_category_id: randomUUID() },
    'inactive category': { p_category_id: await createCategory(db, { isActive: false }) },
    'blank description': { p_description: ' \n' },
    'long description': { p_description: 'x'.repeat(1001) },
    'no address': { p_address: null },
    'address that is not an object': { p_address: '[]' },
    'unknown area': { p_address: address(randomUUID()) },
    'area that is not an id': { p_address: address('maadi') },
    'inactive area': { p_address: address(await createArea(db, { isActive: false })) },
    'no street': { p_address: address(areaId, { street: undefined }) },
    'blank building': { p_address: address(areaId, { building: ' ' }) },
    'long floor': { p_address: address(areaId, { floor: 'x'.repeat(21) }) },
    'half a pin': { p_address: address(areaId, { lat: 30 }) },
    'pin outside the world': { p_address: address(areaId, { lat: 91, lng: 31 }) },
    'pin that is not a number': { p_address: address(areaId, { lat: 'NaN', lng: 31 }) },
    'pin that is text': { p_address: address(areaId, { lat: 'north', lng: 31 }) },
    'no start': { p_window_start: null },
    'no end': { p_window_end: null },
    'end before the start': { p_window_start: at('12:00'), p_window_end: at('10:00') },
    'empty window': { p_window_start: at('10:00'), p_window_end: at('10:00') },
    'window in the past': {
      p_window_start: minutesFromNow(-120),
      p_window_end: minutesFromNow(-1),
    },
    'endless window': { p_window_end: 'infinity' },
    'six images': { p_media_paths: six },
    'an image twice': { p_media_paths: [own, own] },
    'no image path': { p_media_paths: [null] },
    'an image that was not uploaded': { p_media_paths: [imagePath(customer.id)] },
    'an image of someone else': {
      p_media_paths: [await upload(db, other.id, 'request-media')],
    },
    'an image of another bucket': { p_media_paths: [await upload(db, customer.id, 'identity')] },
    'an image of another request': { p_media_paths: [used] },
  };
  for (const [name, overrides] of Object.entries(cases)) {
    await fails(
      rpc(db, customer.id, 'create_request', requestArgs(provider, overrides)),
      'INVALID_INPUT',
      name,
    );
  }

  const nameless = await createAccount(db);
  await fails(rpc(db, nameless.id, 'create_request', requestArgs(provider)), 'INVALID_INPUT');
});

test('changing a saved address does not change the request, and the reverse', async () => {
  const provider = await createProvider(db);
  const customer = await createCustomer(db);
  const saved = await addAddress(customer.id);
  const { id } = await createRequest(db, provider, { customer });

  await query(customer.id, "update public.addresses set street = 'x' where id = $1", [saved.id]);
  assert.equal((await requestRow(id)).street, 'شارع 9');
  await db.query("update public.service_requests set street = 'y' where id = $1", [id]);
  const rows = await query(customer.id, 'select street from public.addresses');
  assert.deepEqual(rows, [{ street: 'x' }]);
});

test('strangers and admins do not read a request, its images, or its files', async () => {
  const provider = await createProvider(db);
  const customer = await createCustomer(db);
  const path = await upload(db, customer.id, 'request-media');
  const { id } = await createRequest(db, provider, { customer, p_media_paths: [path] });

  const read = async (userId) => ({
    requests: await query(userId, 'select id from public.service_requests where id = $1', [id]),
    media: await query(userId, 'select path from public.request_media where request_id = $1', [id]),
    files: await query(userId, 'select name from storage.objects where name = $1', [path]),
  });
  const everything = { requests: [{ id }], media: [{ path }], files: [{ name: path }] };
  const nothing = { requests: [], media: [], files: [] };

  assert.deepEqual(await read(customer.id), everything);
  assert.deepEqual(await read(provider.id), everything);
  const strangers = [await createCustomer(db), await createAdmin(db), await createProvider(db)];
  for (const stranger of strangers) {
    assert.deepEqual(await read(stranger.id), nothing);
    await fails(rpc(db, stranger.id, 'get_request', { p_request_id: id }), 'NOT_FOUND');
  }
  // A token without a user id must not match every provider.
  assert.deepEqual(await read(null), nothing);

  // After the request closes, the provider loses the address and the images.
  await rpc(db, customer.id, 'cancel_request', {
    p_request_id: id,
    p_reason: 'problem_solved',
    p_note: null,
  });
  assert.deepEqual(await read(provider.id), nothing);
  assert.deepEqual(await read(customer.id), everything);
});

test('the address and the time blocks cannot be read from the tables', async () => {
  const provider = await createProvider(db);
  await createRequest(db, provider);
  for (const sql of [
    'select street from public.service_requests',
    'select lat from public.service_requests',
    'select cancel_note from public.service_requests',
    'select * from public.provider_time_blocks',
    'select * from private.request_matches',
  ]) {
    await assert.rejects(query(provider.id, sql), /permission denied/, sql);
  }
});

test('cancel_request closes an open request with a reason', async () => {
  const provider = await createProvider(db);
  const { id, customer } = await createRequest(db, provider);
  const cancel = (userId, reason, note = null) =>
    rpc(db, userId, 'cancel_request', { p_request_id: id, p_reason: reason, p_note: note });

  for (const reason of [null, '', 'customer_absent']) {
    await fails(cancel(customer.id, reason), 'INVALID_INPUT');
  }
  await fails(cancel(customer.id, 'other', 'x'.repeat(501)), 'INVALID_INPUT');
  await fails(cancel(provider.id, 'other'), 'NOT_FOUND');

  await cancel(customer.id, 'other', '  سافرت ');
  const row = await requestRow(id);
  assert.deepEqual(
    [row.status, row.cancel_reason, row.cancel_note],
    ['cancelled', 'other', 'سافرت'],
  );
  await fails(cancel(customer.id, 'other'), 'REQUEST_NOT_OPEN');
});

test('reschedule_request needs a renewal deadline that has not passed', async () => {
  const provider = await createProvider(db);
  const { id, customer } = await createRequest(db, provider);
  const reschedule = (userId, start = at('14:00'), end = at('16:00')) =>
    rpc(db, userId, 'reschedule_request', {
      p_request_id: id,
      p_window_start: start,
      p_window_end: end,
    });
  const set = (deadline, status = 'open') =>
    db.query(
      'update public.service_requests set renewal_deadline = $2, status = $3 where id = $1',
      [id, deadline, status],
    );

  await fails(reschedule(customer.id), 'INVALID_TRANSITION');
  await set(minutesFromNow(-1));
  await fails(reschedule(customer.id), 'REQUEST_NOT_OPEN');
  await set(minutesFromNow(60), 'booked');
  await fails(reschedule(customer.id), 'REQUEST_NOT_OPEN');
  await set(minutesFromNow(60));
  await fails(reschedule(provider.id), 'NOT_FOUND');
  await fails(reschedule(customer.id, at('16:00'), at('14:00')), 'INVALID_INPUT');

  await db.query('delete from public.notifications where user_id = $1', [provider.id]);
  await reschedule(customer.id);
  const row = await requestRow(id);
  assert.equal(row.window_start.toISOString(), at('14:00'));
  assert.equal(row.window_end.toISOString(), at('16:00'));
  assert.equal(row.renewal_deadline, null);
  const { rows } = await db.query(
    'select type, data from public.notifications where user_id = $1',
    [provider.id],
  );
  assert.deepEqual(rows, [{ type: 'request_available', data: { request_id: id } }]);
});
