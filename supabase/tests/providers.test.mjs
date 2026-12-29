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
  registration,
  rpc,
  upload,
} from './helpers/accounts.mjs';
import { createDatabase } from './helpers/database.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

const submit = (userId, args) => rpc(db, userId, 'submit_provider_profile', args);

const review = (adminId, providerId, approve, reason = null) =>
  rpc(db, adminId, 'admin_review_provider', {
    p_provider_id: providerId,
    p_approve: approve,
    p_reason: reason,
  });

const update = (userId, args) => rpc(db, userId, 'update_provider_profile', args);

const listProviders = (userId, categoryId = null, areaId = null) =>
  rpc(db, userId, 'list_providers', { p_category_id: categoryId, p_area_id: areaId });

const getPublic = (userId, providerId) =>
  rpc(db, userId, 'get_provider_public', { p_provider_id: providerId });

const addImage = (userId, path) => rpc(db, userId, 'add_portfolio_image', { p_path: path });

const addNewImage = async (userId) => addImage(userId, await upload(db, userId, 'portfolio'));

/** What the provider app reads about its own account. */
async function ownState(userId) {
  const { rows } = await asUser(db, userId, (tx) =>
    tx.query('select status, rejection_reason from public.provider_profiles where id = $1', [
      userId,
    ]),
  );
  return rows[0];
}

async function notificationTypes(userId) {
  const { rows } = await asUser(db, userId, (tx) =>
    tx.query("select type from public.notifications where audience = 'provider' order by created_at"),
  );
  return rows.map((row) => row.type);
}

async function withImageLimit(limit, callback) {
  const set = (value) =>
    db.query("update public.settings set value = $1 where key = 'max_portfolio_images'", [value]);
  await set(limit);
  try {
    await callback();
  } finally {
    await set(6);
  }
}

test('a provider registers, is rejected, resubmits, and is approved', async () => {
  const customer = await createCustomer(db, 'اسم قديم');
  const admin = await createAdmin(db);

  await submit(customer.id, await registration(db, customer.id));
  assert.deepEqual(await ownState(customer.id), { status: 'pending', rejection_reason: null });
  assert.deepEqual(await notificationTypes(customer.id), []);

  await review(admin.id, customer.id, false, '  الصورة غير واضحة \n');
  assert.deepEqual(await ownState(customer.id), {
    status: 'rejected',
    rejection_reason: 'الصورة غير واضحة',
  });
  assert.deepEqual(await notificationTypes(customer.id), ['account_rejected']);

  const second = await registration(db, customer.id, { p_full_name: 'اسم جديد', p_bio: 'نبذة' });
  await submit(customer.id, second);
  assert.deepEqual(await ownState(customer.id), { status: 'pending', rejection_reason: null });

  const details = await rpc(db, admin.id, 'admin_get_provider', { p_provider_id: customer.id });
  assert.ok(details.submitted_at);
  delete details.submitted_at;
  assert.deepEqual(details, {
    provider_id: customer.id,
    full_name: 'اسم جديد',
    phone: customer.phone,
    bio: 'نبذة',
    status: 'pending',
    rejection_reason: null,
    categories: [{ id: second.p_category_ids[0], name_ar: 'سباكة', name_en: 'Plumbing' }],
    areas: [{ id: second.p_area_ids[0], name_ar: 'المعادي', name_en: 'Maadi' }],
    id_front_path: second.p_id_front_path,
    id_back_path: second.p_id_back_path,
  });

  await review(admin.id, customer.id, true);
  assert.deepEqual(await ownState(customer.id), { status: 'verified', rejection_reason: null });
  assert.deepEqual(await notificationTypes(customer.id), ['account_rejected', 'account_verified']);
});

test('a pending or verified provider cannot submit again', async () => {
  for (const status of ['pending', 'verified']) {
    const provider = await createProvider(db, { status });
    await assert.rejects(submit(provider.id, await registration(db, provider.id)), {
      message: 'INVALID_TRANSITION',
    });
    assert.equal((await ownState(provider.id)).status, status);
  }
});

test('only a pending provider can be reviewed, and only once', async () => {
  const admin = await createAdmin(db);
  for (const status of ['verified', 'rejected']) {
    const provider = await createProvider(db, { status });
    for (const approve of [true, false]) {
      await assert.rejects(review(admin.id, provider.id, approve, 'سبب'), {
        message: 'INVALID_TRANSITION',
      });
    }
    assert.equal((await ownState(provider.id)).status, status);
    assert.deepEqual(await notificationTypes(provider.id), [`account_${status}`]);
  }
});

test('rejecting needs a reason, and a decision is required', async () => {
  const admin = await createAdmin(db);
  const provider = await createProvider(db, { status: 'pending' });
  for (const reason of [null, '', ' \n\t', 'a'.repeat(501)]) {
    await assert.rejects(review(admin.id, provider.id, false, reason), { message: 'INVALID_INPUT' });
  }
  await assert.rejects(review(admin.id, provider.id, null, 'سبب'), { message: 'INVALID_INPUT' });
  assert.deepEqual(await ownState(provider.id), { status: 'pending', rejection_reason: null });
  assert.deepEqual(await notificationTypes(provider.id), []);
});

test('nobody approves themselves, not even an admin', async () => {
  const provider = await createProvider(db, { status: 'pending' });
  await assert.rejects(review(provider.id, provider.id, true), { message: 'FORBIDDEN' });

  const admin = await createAdmin(db);
  await submit(admin.id, await registration(db, admin.id));
  await assert.rejects(review(admin.id, admin.id, true), { message: 'FORBIDDEN' });
  assert.equal((await ownState(admin.id)).status, 'pending');

  const secondAdmin = await createAdmin(db);
  await review(secondAdmin.id, admin.id, true);
  assert.equal((await ownState(admin.id)).status, 'verified');
});

test('admin RPCs report unknown providers and filter by status', async () => {
  const admin = await createAdmin(db);
  const unknown = { p_provider_id: randomUUID() };
  await assert.rejects(rpc(db, admin.id, 'admin_get_provider', unknown), { message: 'NOT_FOUND' });
  await assert.rejects(review(admin.id, unknown.p_provider_id, true), { message: 'NOT_FOUND' });

  const providers = {};
  for (const status of ['pending', 'verified', 'rejected']) {
    providers[status] = await createProvider(db, { status, p_full_name: `فني ${status}` });
  }
  const list = (status) => rpc(db, admin.id, 'admin_list_providers', { p_status: status });

  for (const [status, { id, phone }] of Object.entries(providers)) {
    const rows = await list(status);
    assert.ok(rows.every((row) => row.status === status));
    const row = rows.find((candidate) => candidate.provider_id === id);
    assert.ok(row.submitted_at instanceof Date);
    assert.deepEqual(
      { ...row, submitted_at: null },
      { provider_id: id, full_name: `فني ${status}`, phone, status, submitted_at: null },
    );
  }
  const allIds = (await list(null)).map((row) => row.provider_id);
  for (const { id } of Object.values(providers)) assert.ok(allIds.includes(id));
  await assert.rejects(list('unknown'), { message: 'INVALID_INPUT' });
});

test('registration refuses ID images that are not two own files in the identity bucket', async () => {
  const { id } = await createAccount(db);
  const victim = await createAccount(db);
  const args = await registration(db, id);
  const badPaths = {
    'another user': await upload(db, victim.id, 'identity'),
    'missing file': imagePath(id),
    'wrong bucket': await upload(db, id, 'portfolio'),
    'same file twice': args.p_id_back_path,
    'no path': null,
  };
  for (const [reason, path] of Object.entries(badPaths)) {
    await assert.rejects(
      submit(id, { ...args, p_id_front_path: path }),
      { message: 'INVALID_INPUT' },
      reason,
    );
  }
  await assert.rejects(submit(id, { ...args, p_id_back_path: badPaths['another user'] }), {
    message: 'INVALID_INPUT',
  });
  assert.equal(await ownState(id), undefined);
});

test('registration refuses invalid text and services, and saves nothing', async () => {
  const { id } = await createAccount(db);
  const args = await registration(db, id);
  const invalid = [
    { p_full_name: ' ' },
    { p_bio: null },
    { p_bio: '\n ' },
    { p_bio: 'a'.repeat(1001) },
    { p_category_ids: [] },
    { p_category_ids: null },
    { p_category_ids: [randomUUID()] },
    { p_category_ids: [...args.p_category_ids, null] },
    { p_category_ids: [...args.p_category_ids, await createCategory(db, { isActive: false })] },
    { p_area_ids: [] },
    { p_area_ids: null },
    { p_area_ids: [randomUUID()] },
    { p_area_ids: [await createArea(db, { isActive: false })] },
  ];
  for (const override of invalid) {
    await assert.rejects(
      submit(id, { ...args, ...override }),
      { message: 'INVALID_INPUT' },
      JSON.stringify(override),
    );
  }
  const { rows } = await db.query('select 1 from public.profiles where id = $1', [id]);
  assert.deepEqual(rows, []);
});

test('a verified provider updates the profile without a new review', async () => {
  const provider = await createProvider(db);
  const category = await createCategory(db);
  const area = await createArea(db);
  await update(provider.id, {
    p_bio: ' نبذة جديدة ',
    p_category_ids: [category, category],
    p_area_ids: [area],
  });

  const profile = await getPublic(provider.id, provider.id);
  assert.equal(profile.bio, 'نبذة جديدة');
  assert.deepEqual(profile.categories.map((item) => item.id), [category]);
  assert.deepEqual(profile.areas.map((item) => item.id), [area]);
  assert.equal((await ownState(provider.id)).status, 'verified');

  await assert.rejects(
    update(provider.id, { p_bio: 'نبذة', p_category_ids: [], p_area_ids: [area] }),
    { message: 'INVALID_INPUT' },
  );
});

test('only a verified provider updates the profile or changes the portfolio', async () => {
  const users = [
    await createCustomer(db),
    await createProvider(db, { status: 'pending' }),
    await createProvider(db, { status: 'rejected' }),
  ];
  const args = {
    p_bio: 'نبذة',
    p_category_ids: [await createCategory(db)],
    p_area_ids: [await createArea(db)],
  };
  for (const { id } of users) {
    const notVerified = { message: 'PROVIDER_NOT_VERIFIED' };
    await assert.rejects(update(id, args), notVerified);
    await assert.rejects(addNewImage(id), notVerified);
    await assert.rejects(
      rpc(db, id, 'delete_portfolio_image', { p_id: randomUUID() }),
      notVerified,
    );
  }
});

test('the seventh portfolio image is refused until one is deleted', async () => {
  const provider = await createProvider(db);
  const ids = [];
  for (let index = 0; index < 6; index += 1) ids.push(await addNewImage(provider.id));

  await assert.rejects(addNewImage(provider.id), { message: 'LIMIT_REACHED' });
  await rpc(db, provider.id, 'delete_portfolio_image', { p_id: ids[0] });
  await addNewImage(provider.id);
});

test('the portfolio limit follows the setting', async () => {
  const provider = await createProvider(db);
  await withImageLimit(1, async () => {
    await addNewImage(provider.id);
    await assert.rejects(addNewImage(provider.id), { message: 'LIMIT_REACHED' });
  });
  await withImageLimit(2, async () => {
    await addNewImage(provider.id);
    await assert.rejects(addNewImage(provider.id), { message: 'LIMIT_REACHED' });
  });
});

// PGlite has one connection, so two calls cannot really overlap here. A row lock leaves its
// transaction id in xmax, and a refused call inserts nothing that could lock the row otherwise.
test('add_portfolio_image locks the provider row before it refuses', async () => {
  const provider = await createProvider(db);
  const lockId = async () => {
    const { rows } = await db.query(
      'select xmax::text from public.provider_profiles where id = $1',
      [provider.id],
    );
    return rows[0].xmax;
  };
  await withImageLimit(0, async () => {
    const lockBefore = await lockId();
    await assert.rejects(addNewImage(provider.id), { message: 'LIMIT_REACHED' });
    assert.notEqual(await lockId(), lockBefore);
  });
});

test('add_portfolio_image refuses paths that are not a new own portfolio file', async () => {
  const provider = await createProvider(db);
  const victim = await createProvider(db);
  const used = await upload(db, provider.id, 'portfolio');
  await addImage(provider.id, used);

  const badPaths = {
    'another user': await upload(db, victim.id, 'portfolio'),
    'missing file': imagePath(provider.id),
    'wrong bucket': await upload(db, provider.id, 'identity'),
    'already added': used,
    'no path': null,
  };
  for (const [reason, path] of Object.entries(badPaths)) {
    await assert.rejects(addImage(provider.id, path), { message: 'INVALID_INPUT' }, reason);
  }
});

test('a provider cannot delete an image of another provider', async () => {
  const owner = await createProvider(db);
  const other = await createProvider(db);
  const imageId = await addNewImage(owner.id);
  await assert.rejects(rpc(db, other.id, 'delete_portfolio_image', { p_id: imageId }), {
    message: 'NOT_FOUND',
  });
  assert.equal((await getPublic(other.id, owner.id)).portfolio.length, 1);
});

test('list_providers shows only verified providers, without private fields', async () => {
  const customer = await createCustomer(db);
  const category = await createCategory(db);
  const services = { p_category_ids: [category] };
  const verified = await createProvider(db, services);
  await createProvider(db, { ...services, status: 'pending' });
  await createProvider(db, { ...services, status: 'rejected' });

  assert.deepEqual(await listProviders(customer.id, category), [
    {
      provider_id: verified.id,
      full_name: 'فني تجريبي',
      bio: 'خبرة عشر سنوات',
      categories: [{ id: category, name_ar: 'سباكة', name_en: 'Plumbing' }],
      rating: null,
      reviews_count: 0,
      completed_count: 0,
      is_new: true,
    },
  ]);
});

test('list_providers filters by category and area, and null means all', async () => {
  const customer = await createCustomer(db);
  const [category, area] = [await createCategory(db), await createArea(db)];
  const both = await createProvider(db, { p_category_ids: [category], p_area_ids: [area] });
  const categoryOnly = await createProvider(db, { p_category_ids: [category] });
  const areaOnly = await createProvider(db, { p_area_ids: [area] });
  const ids = async (...filters) =>
    (await listProviders(customer.id, ...filters)).map((row) => row.provider_id).sort();

  assert.deepEqual(await ids(category, area), [both.id]);
  assert.deepEqual(await ids(category, null), [both.id, categoryOnly.id].sort());
  assert.deepEqual(await ids(null, area), [both.id, areaOnly.id].sort());
  const all = await ids();
  for (const { id } of [both, categoryOnly, areaOnly]) assert.ok(all.includes(id));
});

test('list_providers uses an order that changes at midnight in Cairo', async () => {
  const customer = await createCustomer(db);
  const category = await createCategory(db);
  const providers = [];
  for (let index = 0; index < 5; index += 1) {
    providers.push((await createProvider(db, { p_category_ids: [category] })).id);
  }

  // One transaction, so now() is the same for the list and for the expected order.
  await asUser(db, customer.id, async (tx) => {
    const { rows } = await tx.query('select provider_id from public.list_providers($1, null)', [
      category,
    ]);
    await tx.query('reset role');
    const expected = await tx.query(
      'select id from unnest($1::uuid[]) as id order by private.daily_provider_order(id, now())',
      [providers],
    );
    assert.deepEqual(
      rows.map((row) => row.provider_id),
      expected.rows.map((row) => row.id),
    );
  });

  // Cairo is UTC+2 in January, so its day starts at 22:00 UTC.
  const { rows } = await db.query(
    `select private.daily_provider_order($1, '2026-01-10 22:00Z') as day_start,
       private.daily_provider_order($1, '2026-01-11 21:59Z') as day_end,
       private.daily_provider_order($1, '2026-01-11 22:00Z') as next_day`,
    [providers[0]],
  );
  assert.equal(rows[0].day_start, rows[0].day_end);
  assert.notEqual(rows[0].day_end, rows[0].next_day);
});

test('get_provider_public shows verified providers, and the own profile as a preview', async () => {
  const customer = await createCustomer(db);
  const verified = await createProvider(db);
  const path = await upload(db, verified.id, 'portfolio');
  const imageId = await addImage(verified.id, path);

  assert.deepEqual(await getPublic(customer.id, verified.id), {
    provider_id: verified.id,
    full_name: 'فني تجريبي',
    bio: 'خبرة عشر سنوات',
    categories: [{ id: verified.args.p_category_ids[0], name_ar: 'سباكة', name_en: 'Plumbing' }],
    areas: [{ id: verified.args.p_area_ids[0], name_ar: 'المعادي', name_en: 'Maadi' }],
    portfolio: [{ id: imageId, path }],
    rating: null,
    reviews_count: 0,
    completed_count: 0,
    is_new: true,
  });

  for (const status of ['pending', 'rejected']) {
    const provider = await createProvider(db, { status });
    await assert.rejects(getPublic(customer.id, provider.id), { message: 'NOT_FOUND' });
    const preview = await getPublic(provider.id, provider.id);
    assert.equal(preview.provider_id, provider.id);
    assert.ok(!('status' in preview) && !('phone' in preview));
  }
  await assert.rejects(getPublic(customer.id, customer.id), { message: 'NOT_FOUND' });
});
