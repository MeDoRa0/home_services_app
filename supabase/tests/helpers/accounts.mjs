import { randomUUID } from 'node:crypto';
import { runAs } from './database.mjs';

let phoneCounter = 0;

/** Runs `callback(tx)` as one API request of a signed-in user. */
export function asUser(db, userId, callback) {
  return runAs(db, { role: 'authenticated', userId }, callback);
}

/** Calls an RPC as a user. Returns the value, or the rows of a function that returns a table. */
export async function rpc(db, userId, name, args = {}) {
  const parameters = Object.keys(args).map((key, index) => `${key} => $${index + 1}`);
  const { rows, fields } = await asUser(db, userId, (tx) =>
    tx.query(`select * from public.${name}(${parameters}) as result`, Object.values(args)),
  );
  return fields.length === 1 && fields[0].name === 'result' ? rows[0].result : rows;
}

/** Creates an Auth account without a profile. */
export async function createAccount(db) {
  const id = randomUUID();
  const phone = `2010${String((phoneCounter += 1)).padStart(8, '0')}`;
  await db.query('insert into auth.users (id, phone) values ($1, $2)', [id, phone]);
  return { id, phone };
}

export async function createCustomer(db, fullName = 'عميل تجريبي') {
  const account = await createAccount(db);
  await rpc(db, account.id, 'complete_profile', { p_full_name: fullName });
  return account;
}

export async function createAdmin(db) {
  const admin = await createCustomer(db, 'مسؤول');
  await db.query('update public.profiles set is_admin = true where id = $1', [admin.id]);
  return admin;
}

/** Creates one category or area and returns its id. */
export async function createCategory(db, { isActive = true } = {}) {
  const { rows } = await db.query(
    `insert into public.categories (name_ar, name_en, icon, is_active)
     values ('سباكة', 'Plumbing', 'plumbing', $1) returning id`,
    [isActive],
  );
  return rows[0].id;
}

export async function createArea(db, { isActive = true } = {}) {
  const { rows } = await db.query(
    `insert into public.areas (name_ar, name_en, is_active)
     values ('المعادي', 'Maadi', $1) returning id`,
    [isActive],
  );
  return rows[0].id;
}

export const imagePath = (userId) => `${userId}/${randomUUID()}.jpg`;

/** Uploads a file like the Storage API does: an insert as the signed-in user. */
export async function upload(db, userId, bucket, path = imagePath(userId)) {
  await asUser(db, userId, (tx) =>
    tx.query('insert into storage.objects (bucket_id, name, owner_id) values ($1, $2, $3)', [
      bucket,
      path,
      userId,
    ]),
  );
  return path;
}

/** Uploads two ID images and returns valid arguments for submit_provider_profile. */
export async function registration(db, userId, overrides = {}) {
  return {
    p_full_name: 'فني تجريبي',
    p_bio: 'خبرة عشر سنوات',
    p_category_ids: [await createCategory(db)],
    p_area_ids: [await createArea(db)],
    p_id_front_path: await upload(db, userId, 'identity'),
    p_id_back_path: await upload(db, userId, 'identity'),
    ...overrides,
  };
}

/** Registers a new provider and moves it to `status` through the real RPCs. */
export async function createProvider(db, { status = 'verified', ...overrides } = {}) {
  const account = await createAccount(db);
  const args = await registration(db, account.id, overrides);
  await rpc(db, account.id, 'submit_provider_profile', args);

  if (status !== 'pending') {
    const admin = await createAdmin(db);
    await rpc(db, admin.id, 'admin_review_provider', {
      p_provider_id: account.id,
      p_approve: status === 'verified',
      p_reason: status === 'rejected' ? 'الصورة غير واضحة' : null,
    });
  }
  return { ...account, args };
}
