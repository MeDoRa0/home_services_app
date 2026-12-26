import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { createDatabase, runAs } from './helpers/database.mjs';

const userId = '11111111-1111-4111-8111-111111111111';
const whoAmI = 'select current_user::text as role, auth.uid() as uid';

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

test('migrations install btree_gist in the extensions schema', async () => {
  const { rows } = await db.query(`
    select n.nspname as schema
    from pg_extension e join pg_namespace n on n.oid = e.extnamespace
    where e.extname = 'btree_gist'
  `);
  assert.deepEqual(rows, [{ schema: 'extensions' }]);
});

test('an authenticated user has their own role and id', async () => {
  const { rows } = await runAs(db, { role: 'authenticated', userId }, (tx) => tx.query(whoAmI));
  assert.deepEqual(rows, [{ role: 'authenticated', uid: userId }]);
});

test('anon has its own role and no id', async () => {
  const { rows } = await runAs(db, { role: 'anon' }, (tx) => tx.query(whoAmI));
  assert.deepEqual(rows, [{ role: 'anon', uid: null }]);
});

test('the switched role loses superuser access', async () => {
  await assert.rejects(
    runAs(db, { role: 'authenticated', userId }, (tx) => tx.query('select * from auth.users')),
    /permission denied/,
  );
});

test('the original role and claims return after success and after an error', async () => {
  const original = { role: 'postgres', uid: null };

  await runAs(db, { role: 'authenticated', userId }, (tx) => tx.query(whoAmI));
  assert.deepEqual((await db.query(whoAmI)).rows, [original]);

  await assert.rejects(runAs(db, { role: 'anon' }, (tx) => tx.query('select 1 / 0')));
  assert.deepEqual((await db.query(whoAmI)).rows, [original]);
});
