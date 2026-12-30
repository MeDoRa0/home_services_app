// Rules that every migration must follow, read from the database catalog.
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { asUser, createCustomer } from './helpers/accounts.mjs';
import { createDatabase, runAs } from './helpers/database.mjs';

/** Direct writes allowed for signed-in users, as 'table PRIVILEGE'. Everything else uses an RPC. */
const allowedWrites = ['addresses INSERT', 'addresses UPDATE', 'addresses DELETE'];

/** Public functions that signed-in users cannot execute. */
const serviceFunctions = ['reset_demo_data'];

const projectSchemas = `
  n.nspname not in ('information_schema', 'extensions', 'auth', 'storage')
  and n.nspname !~ '^pg_'`;

const publicTables = `
  select c.oid, c.relname as name, c.relkind, c.relrowsecurity
  from pg_class c join pg_namespace n on n.oid = c.relnamespace
  where n.nspname = 'public' and c.relkind in ('r', 'p', 'v', 'm', 'f')`;

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

async function names(executor, sql) {
  return (await executor.query(sql)).rows.map((row) => row.name);
}

const tablesWithoutRls = (executor) =>
  names(
    executor,
    `select t.name from (${publicTables}) t
     where t.relkind in ('r', 'p') and not t.relrowsecurity order by 1`,
  );

const tablePrivileges = (executor, role, privileges) =>
  names(
    executor,
    `select t.name || ' ' || p.privilege as name
     from (${publicTables}) t, unnest(array['${privileges.join("','")}']) as p (privilege)
     where has_table_privilege('${role}', t.oid, p.privilege)
       or p.privilege in ('SELECT', 'INSERT', 'UPDATE', 'REFERENCES')
         and has_any_column_privilege('${role}', t.oid, p.privilege)
     order by 1`,
  );

const anonTablePrivileges = (executor) =>
  tablePrivileges(executor, 'anon', [
    'SELECT',
    'INSERT',
    'UPDATE',
    'DELETE',
    'TRUNCATE',
    'REFERENCES',
    'TRIGGER',
    'MAINTAIN',
  ]);

const userWritePrivileges = (executor) =>
  tablePrivileges(executor, 'authenticated', ['INSERT', 'UPDATE', 'DELETE', 'TRUNCATE']);

const functionsAnonCanExecute = (executor) =>
  names(
    executor,
    `select p.oid::regprocedure::text as name
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where ${projectSchemas} and has_function_privilege('anon', p.oid, 'EXECUTE') order by 1`,
  );

const definersWithoutEmptySearchPath = (executor) =>
  names(
    executor,
    `select p.oid::regprocedure::text as name
     from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where ${projectSchemas} and p.prosecdef
       and not coalesce(p.proconfig @> array['search_path=""'], false)
     order by 1`,
  );

/** One call per public function, with null arguments. */
async function publicFunctionCalls() {
  const { rows } = await db.query(`
    select p.proname as name, format('select public.%I(%s)', p.proname, (
      select string_agg('null::' || format_type(a.type, null), ', ' order by a.position)
      from unnest(p.proargtypes::oid[]) with ordinality as a (type, position)
    )) as sql
    from pg_proc p join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prorettype <> 'trigger'::regtype
    order by 1`);
  assert.ok(rows.length > 0);
  return rows;
}

test('every public table has RLS enabled', async () => {
  assert.deepEqual(await tablesWithoutRls(db), []);
});

test('anon has no privilege on any public table', async () => {
  assert.deepEqual(await anonTablePrivileges(db), []);
});

test('signed-in users write directly only to allowed tables', async () => {
  assert.deepEqual(await userWritePrivileges(db), [...allowedWrites].sort());
});

test('anon cannot execute any project function', async () => {
  assert.deepEqual(await functionsAnonCanExecute(db), []);
});

test('every security definer function has an empty search_path', async () => {
  assert.deepEqual(await definersWithoutEmptySearchPath(db), []);
});

test('the checks above notice objects that rely on the default grants', async () => {
  await db.transaction(async (tx) => {
    await tx.exec(`
      create table public.careless_table (id int);
      create function public.careless_function() returns int
        language sql security definer as 'select 1';
    `);
    assert.deepEqual(await tablesWithoutRls(tx), ['careless_table']);
    assert.equal((await anonTablePrivileges(tx)).length, 8);
    assert.ok((await userWritePrivileges(tx)).includes('careless_table INSERT'));
    assert.deepEqual(await functionsAnonCanExecute(tx), ['careless_function()']);
    assert.deepEqual(await definersWithoutEmptySearchPath(tx), ['careless_function()']);
    await tx.rollback();
  });
});

test('no API role has write access to is_admin', async () => {
  const { rows } = await db.query(`
    select role, privilege
    from unnest(array['anon', 'authenticated', 'service_role']) as role,
      unnest(array['INSERT', 'UPDATE']) as privilege
    where has_column_privilege(role, 'public.profiles', 'is_admin', privilege)`);
  assert.deepEqual(rows, []);
});

test('users execute only the policy helpers in the private schema, and anon cannot use it', async () => {
  const executable = await names(
    db,
    `select p.proname as name from pg_proc p
     where p.pronamespace = 'private'::regnamespace
       and has_function_privilege('authenticated', p.oid, 'EXECUTE')
     order by 1`,
  );
  assert.deepEqual(executable, ['is_admin', 'open_chat_ids', 'provider_request_ids']);
  await assert.rejects(
    runAs(db, { role: 'anon' }, (tx) => tx.query('select private.is_admin()')),
    /permission denied for schema private/,
  );
});

test('every RPC refuses anon', async () => {
  for (const { name, sql } of await publicFunctionCalls()) {
    await assert.rejects(
      runAs(db, { role: 'anon' }, (tx) => tx.query(sql)),
      /permission denied for function/,
      name,
    );
  }
});

test('every RPC checks for a user id before its input', async () => {
  const calls = (await publicFunctionCalls()).filter(({ name }) => !serviceFunctions.includes(name));
  for (const { name, sql } of calls) {
    await assert.rejects(
      asUser(db, null, (tx) => tx.query(sql)),
      { message: 'NOT_AUTHENTICATED' },
      name,
    );
  }
});

test('signed-in users cannot execute the service functions', async () => {
  const denied = await names(
    db,
    `select p.proname as name from pg_proc p
     where p.pronamespace = 'public'::regnamespace
       and not has_function_privilege('authenticated', p.oid, 'EXECUTE')
     order by 1`,
  );
  assert.deepEqual(denied, serviceFunctions);
});

test('every admin RPC refuses a normal user before its input', async () => {
  const customer = await createCustomer(db);
  const calls = (await publicFunctionCalls()).filter(({ name }) => name.startsWith('admin_'));
  assert.equal(calls.length, 3);
  for (const { name, sql } of calls) {
    await assert.rejects(
      asUser(db, customer.id, (tx) => tx.query(sql)),
      { message: 'FORBIDDEN' },
      name,
    );
  }
});
