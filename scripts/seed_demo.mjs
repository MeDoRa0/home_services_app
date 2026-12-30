import { readFile } from 'node:fs/promises';

const imagesDir = new URL('./demo_images/', import.meta.url);

/** Portfolio images by role. reset_demo_data() lists the same numbers, starting from 1. */
const portfolios = {
  provider_1: ['faucet', 'shower', 'water_heater'],
  provider_2: ['electrical_panel', 'lamps', 'air_conditioner'],
  provider_3: ['painted_room', 'shelves'],
};

/**
 * Creates the demo accounts that do not exist, uploads their images, and resets the demo data.
 * `supabase` is a client with the secret key.
 */
export async function seedDemo(supabase, config) {
  const ids = await saveAccounts(supabase, demoAccounts(config));
  for (const image of demoImages(ids)) await uploadImage(supabase, image);
  check(await supabase.rpc('reset_demo_data'));
}

/**
 * Only the first customer and the first provider are test numbers in Supabase Auth, so nobody can
 * sign in to the others. Egypt has no mobile numbers that start with 019.
 */
function demoAccounts({ customerPhone, providerPhone, adminEmail, adminPassword }) {
  return [
    { role: 'customer_1', phone: customerPhone },
    { role: 'customer_2', phone: '+201900000002' },
    { role: 'provider_1', phone: providerPhone },
    { role: 'provider_2', phone: '+201900000012' },
    { role: 'provider_3', phone: '+201900000013' },
    { role: 'provider_4', phone: '+201900000014' },
    { role: 'provider_5', phone: '+201900000015' },
    { role: 'admin', email: adminEmail, password: adminPassword },
  ];
}

/** Returns the user ids by role. */
async function saveAccounts(supabase, accounts) {
  const { users } = check(await supabase.auth.admin.listUsers({ perPage: 1000 }));
  const ids = {};
  for (const { role, ...login } of accounts) {
    const app_metadata = { demo_role: role };
    const existing = users.find((user) => isSameLogin(user, login));
    const { user } = check(
      existing
        ? await supabase.auth.admin.updateUserById(existing.id, {
            app_metadata,
            password: login.password,
          })
        : await supabase.auth.admin.createUser({
            ...login,
            app_metadata,
            ...(login.phone ? { phone_confirm: true } : { email_confirm: true }),
          }),
    );
    ids[role] = user.id;
  }
  return ids;
}

/** Supabase Auth keeps phones without the plus sign, and emails in lower case. */
function isSameLogin(user, { phone, email }) {
  return phone ? user.phone === phone.replace('+', '') : user.email === email.toLowerCase();
}

function demoImages(ids) {
  const providers = Object.keys(ids).filter((role) => role.startsWith('provider_'));
  return [
    { bucket: 'request-media', userId: ids.customer_1, files: ['sink_leak'] },
    ...providers.map((role) => ({
      bucket: 'identity',
      userId: ids[role],
      files: ['id_front', 'id_back'],
    })),
    ...Object.entries(portfolios).map(([role, files]) => ({
      bucket: 'portfolio',
      userId: ids[role],
      files,
    })),
  ].flatMap(({ files, ...image }) =>
    files.map((file, index) => ({ ...image, file, number: index + 1 })),
  );
}

async function uploadImage(supabase, { bucket, userId, file, number }) {
  // private.demo_image() builds the same path.
  const path = `${userId}/00000000-0000-4000-8000-${String(number).padStart(12, '0')}.jpg`;
  const body = await readFile(new URL(`${file}.jpg`, imagesDir));
  check(
    await supabase.storage
      .from(bucket)
      .upload(path, body, { contentType: 'image/jpeg', upsert: true }),
  );
}

function check({ data, error }) {
  if (error) throw error;
  return data;
}
