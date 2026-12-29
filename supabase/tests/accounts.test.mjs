import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import {
  asUser,
  createAccount,
  createAdmin,
  createCustomer,
  createProvider,
  registration,
  rpc,
} from './helpers/accounts.mjs';
import { createDatabase, runAs } from './helpers/database.mjs';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

async function isAdmin(userId) {
  const { rows } = await db.query('select is_admin from public.profiles where id = $1', [userId]);
  return rows[0]?.is_admin;
}

async function notify(userId, audience, type) {
  const { rows } = await db.query(
    'insert into public.notifications (user_id, audience, type) values ($1, $2, $3) returning id',
    [userId, audience, type],
  );
  return rows[0].id;
}

async function unreadIds(userId) {
  const { rows } = await db.query(
    'select id from public.notifications where user_id = $1 and read_at is null',
    [userId],
  );
  return rows.map((row) => row.id).sort();
}

test('settings hold the contract values and signed-in users can read them', async () => {
  const user = await createCustomer(db);
  const { rows } = await asUser(db, user.id, (tx) =>
    tx.query('select key, value from public.settings'),
  );
  assert.deepEqual(Object.fromEntries(rows.map(({ key, value }) => [key, value])), {
    commission_bps: 200,
    debt_limit_piasters: 5000,
    completion_timeout_minutes: 60,
    slot_buffer_minutes: 60,
    renewal_hours: 24,
    absent_wait_minutes: 15,
    arrival_code_ttl_seconds: 120,
    max_portfolio_images: 6,
  });
});

test('complete_profile creates the profile with the Auth phone, then updates the name', async () => {
  const { id, phone } = await createAccount(db);

  const created = await rpc(db, id, 'complete_profile', { p_full_name: ' \n منى علي\t' });
  assert.deepEqual(created, { id, full_name: 'منى علي', phone, is_admin: false });

  const renamed = await rpc(db, id, 'complete_profile', { p_full_name: 'منى أحمد' });
  assert.deepEqual(renamed, { id, full_name: 'منى أحمد', phone, is_admin: false });
});

test('complete_profile refuses blank and long names', async () => {
  const { id } = await createAccount(db);
  for (const name of [null, '', ' \t\n ', 'a'.repeat(81)]) {
    await assert.rejects(rpc(db, id, 'complete_profile', { p_full_name: name }), {
      message: 'INVALID_INPUT',
    });
  }
  await rpc(db, id, 'complete_profile', { p_full_name: 'a'.repeat(80) });
});

test('a token of a deleted account cannot create a profile', async () => {
  await assert.rejects(rpc(db, randomUUID(), 'complete_profile', { p_full_name: 'اسم' }), {
    message: 'NOT_AUTHENTICATED',
  });
});

test('tables refuse untrimmed and blank text even from trusted code', async () => {
  const { id } = await createAccount(db);
  for (const name of [' name', 'name\n', '']) {
    await assert.rejects(
      db.query('insert into public.profiles (id, full_name) values ($1, $2)', [id, name]),
      /violates check constraint/,
    );
  }
});

test('direct writes cannot create an admin or a verified provider', async () => {
  const account = await createAccount(db);
  const pending = await createProvider(db, { status: 'pending' });
  const attacks = [
    [account.id, `insert into public.profiles (id, full_name, is_admin) values ('${account.id}', 'x', true)`],
    [account.id, `insert into public.provider_profiles (id, bio, status) values ('${account.id}', 'x', 'verified')`],
    [pending.id, 'update public.profiles set is_admin = true'],
    [pending.id, "update public.profiles set phone = '201999999999'"],
    [pending.id, "update public.provider_profiles set status = 'verified'"],
    [pending.id, 'delete from public.provider_profiles'],
    [pending.id, 'delete from public.provider_verifications'],
    [pending.id, 'update public.settings set value = 100'],
    [pending.id, `insert into public.notifications (user_id, audience, type) values ('${pending.id}', 'provider', 'account_verified')`],
    [pending.id, 'truncate public.profiles cascade'],
  ];
  for (const [userId, sql] of attacks) {
    await assert.rejects(
      asUser(db, userId, (tx) => tx.query(sql)),
      /permission denied for table/,
      sql,
    );
  }
  assert.equal(await isAdmin(account.id), undefined);
  assert.equal(await isAdmin(pending.id), false);
});

test('service_role cannot change is_admin', async () => {
  await assert.rejects(
    runAs(db, { role: 'service_role' }, (tx) =>
      tx.query('update public.profiles set is_admin = true'),
    ),
    /permission denied for table profiles/,
  );
});

test('RPCs never change is_admin', async () => {
  const admin = await createAdmin(db);
  const user = await createAccount(db);
  for (const [userId, expected] of [[admin.id, true], [user.id, false]]) {
    await rpc(db, userId, 'complete_profile', { p_full_name: 'اسم جديد' });
    assert.equal(await isAdmin(userId), expected);
    await rpc(db, userId, 'submit_provider_profile', await registration(db, userId));
    assert.equal(await isAdmin(userId), expected);
  }
});

test('users read only their own rows', async () => {
  const victim = await createProvider(db);
  const other = await createProvider(db);
  const ownTables = {
    profiles: 'id',
    provider_profiles: 'id',
    provider_categories: 'provider_id',
    provider_areas: 'provider_id',
    notifications: 'user_id',
  };
  for (const [table, column] of Object.entries(ownTables)) {
    const read = (userId) =>
      asUser(db, userId, (tx) => tx.query(`select ${column} as owner from public.${table}`));
    assert.deepEqual((await read(victim.id)).rows, [{ owner: victim.id }], table);
    assert.deepEqual((await read(other.id)).rows, [{ owner: other.id }], table);
  }
});

test('admins read provider data but not the profiles or notifications of others', async () => {
  const provider = await createProvider(db);
  const admin = await createAdmin(db);
  const count = async (table, column) => {
    const { rows } = await asUser(db, admin.id, (tx) =>
      tx.query(`select 1 from public.${table} where ${column} = $1`, [provider.id]),
    );
    return rows.length;
  };
  assert.equal(await count('provider_profiles', 'id'), 1);
  assert.equal(await count('provider_categories', 'provider_id'), 1);
  assert.equal(await count('provider_areas', 'provider_id'), 1);
  assert.equal(await count('profiles', 'id'), 0);
  assert.equal(await count('notifications', 'user_id'), 0);
});

test('mark_notifications_read marks the given ids, only for the caller and audience', async () => {
  const user = await createCustomer(db);
  const other = await createCustomer(db);
  const first = await notify(user.id, 'customer', 'offer_received');
  const second = await notify(user.id, 'customer', 'booking_cancelled');
  const asProvider = await notify(user.id, 'provider', 'account_verified');
  const foreign = await notify(other.id, 'customer', 'offer_received');

  await rpc(db, user.id, 'mark_notifications_read', {
    p_audience: 'customer',
    p_ids: [first, asProvider, foreign],
  });
  assert.deepEqual(await unreadIds(user.id), [second, asProvider].sort());
  assert.deepEqual(await unreadIds(other.id), [foreign]);

  await rpc(db, user.id, 'mark_notifications_read', { p_audience: 'customer', p_ids: [] });
  assert.deepEqual(await unreadIds(user.id), [second, asProvider].sort());

  await rpc(db, user.id, 'mark_notifications_read', { p_audience: 'customer', p_ids: null });
  assert.deepEqual(await unreadIds(user.id), [asProvider]);
  assert.deepEqual(await unreadIds(other.id), [foreign]);
});

test('mark_notifications_read refuses an unknown audience', async () => {
  const user = await createCustomer(db);
  for (const audience of [null, 'admin']) {
    await assert.rejects(
      rpc(db, user.id, 'mark_notifications_read', { p_audience: audience, p_ids: null }),
      { message: 'INVALID_INPUT' },
    );
  }
});

test('notifications accept only the audience and type pairs of the contract', async () => {
  const user = await createCustomer(db);
  await notify(user.id, 'customer', 'message_received');
  await notify(user.id, 'provider', 'message_received');
  for (const [audience, type] of [
    ['customer', 'account_verified'],
    ['provider', 'offer_received'],
    ['admin', 'message_received'],
    ['customer', 'unknown'],
  ]) {
    await assert.rejects(notify(user.id, audience, type), /violates check constraint/);
  }
});

test('notifications are published to Realtime', async () => {
  const { rows } = await db.query(
    "select tablename from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public'",
  );
  assert.ok(rows.some((row) => row.tablename === 'notifications'));
});
