import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { after, before, test } from 'node:test';
import {
  asUser,
  createAccount,
  createAdmin,
  createCustomer,
  createProvider,
  imagePath,
  upload,
} from './helpers/accounts.mjs';
import { createDatabase, runAs } from './helpers/database.mjs';

const buckets = ['chat-media', 'identity', 'portfolio', 'request-media'];
const rlsViolation = /violates row-level security policy/;

let db;

before(async () => {
  db = await createDatabase();
});

after(() => db?.close());

/** Runs a statement that ends with `returning` or a select, and returns the matched file names. */
async function namesAs(userId, sql, parameters) {
  const { rows } = await asUser(db, userId, (tx) => tx.query(sql, parameters));
  return rows.map((row) => row.name);
}

const readFile = (userId, path) =>
  namesAs(userId, 'select name from storage.objects where name = $1', [path]);

test('the buckets match the contract', async () => {
  const { rows } = await db.query('select * from storage.buckets order by id');
  assert.deepEqual(
    rows,
    buckets.map((id) => ({
      id,
      name: id,
      public: id === 'portfolio',
      file_size_limit: 5 * 1024 * 1024,
      allowed_mime_types: ['image/jpeg'],
    })),
  );
});

test('a user uploads to their own folder in every bucket', async () => {
  const { id } = await createAccount(db);
  for (const bucket of buckets) await upload(db, id, bucket);
});

test('a user cannot upload to another folder or with another file name', async () => {
  const { id } = await createAccount(db);
  const victim = await createAccount(db);
  const paths = [
    imagePath(victim.id),
    `${randomUUID()}.jpg`,
    `${id}/photo.jpg`,
    `${id}/${randomUUID()}.png`,
    `${id}/${randomUUID()}.jpg.exe`,
    `${id}/${randomUUID()}.jpg\n`,
    `${id}/nested/${randomUUID()}.jpg`,
    `${id}/../${victim.id}/${randomUUID()}.jpg`,
    `/${id}/${randomUUID()}.jpg`,
  ];
  for (const bucket of buckets) {
    for (const path of paths) {
      await assert.rejects(upload(db, id, bucket, path), rlsViolation, `${bucket}: ${path}`);
    }
  }
});

test('uploading without a session is refused', async () => {
  const { id } = await createAccount(db);
  const sql = "insert into storage.objects (bucket_id, name) values ('portfolio', $1)";
  await assert.rejects(
    runAs(db, { role: 'anon' }, (tx) => tx.query(sql, [imagePath(id)])),
    rlsViolation,
  );
  await assert.rejects(
    asUser(db, null, (tx) => tx.query(sql, [imagePath(id)])),
    rlsViolation,
  );
});

test('only admins read ID images and verification rows', async () => {
  const provider = await createProvider(db);
  const other = await createCustomer(db);
  const admin = await createAdmin(db);
  const path = provider.args.p_id_front_path;
  const readVerification = async (userId) => {
    const { rows } = await asUser(db, userId, (tx) =>
      tx.query('select id_front_path from public.provider_verifications where provider_id = $1', [
        provider.id,
      ]),
    );
    return rows;
  };

  for (const userId of [provider.id, other.id]) {
    assert.deepEqual(await readFile(userId, path), []);
    assert.deepEqual(await readVerification(userId), []);
  }
  assert.deepEqual(await readFile(admin.id, path), [path]);
  assert.deepEqual(await readVerification(admin.id), [{ id_front_path: path }]);
});

test('nobody reads chat-media yet, or a request image that no request uses', async () => {
  const user = await createCustomer(db);
  const admin = await createAdmin(db);
  for (const bucket of ['request-media', 'chat-media']) {
    const path = await upload(db, user.id, bucket);
    assert.deepEqual(await readFile(user.id, path), []);
    assert.deepEqual(await readFile(admin.id, path), []);
  }
});

test('anon cannot list files in any bucket', async () => {
  const { id } = await createAccount(db);
  for (const bucket of buckets) await upload(db, id, bucket);
  const { rows } = await runAs(db, { role: 'anon' }, (tx) =>
    tx.query('select name from storage.objects'),
  );
  assert.deepEqual(rows, []);
});

test('users delete only their own portfolio files', async () => {
  const user = await createCustomer(db);
  const other = await createCustomer(db);
  const remove = (userId, path) =>
    namesAs(userId, 'delete from storage.objects where name = $1 returning name', [path]);

  const portfolio = await upload(db, user.id, 'portfolio');
  assert.deepEqual(await remove(other.id, portfolio), []);
  assert.deepEqual(await remove(user.id, portfolio), [portfolio]);

  for (const bucket of ['identity', 'request-media', 'chat-media']) {
    const path = await upload(db, user.id, bucket);
    assert.deepEqual(await remove(user.id, path), [], bucket);
  }
});

test('users cannot overwrite or move files, including admins', async () => {
  const admin = await createAdmin(db);
  for (const bucket of buckets) {
    const path = await upload(db, admin.id, bucket);
    const moved = await namesAs(
      admin.id,
      'update storage.objects set name = $2 where name = $1 returning name',
      [path, imagePath(admin.id)],
    );
    assert.deepEqual(moved, [], bucket);
    await assert.rejects(upload(db, admin.id, bucket, path), /duplicate key/, bucket);
  }
});
