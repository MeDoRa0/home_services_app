// Creates the demo accounts and their data in the hosted project. It is safe to run again: the
// accounts stay, and the data starts over. Run it with `npm run seed`.
import { createClient } from '@supabase/supabase-js';
import { seedDemo } from './seed_demo.mjs';

const names = [
  'SUPABASE_URL',
  'SUPABASE_SECRET_KEY',
  'DEMO_CUSTOMER_PHONE',
  'DEMO_PROVIDER_PHONE',
  'DEMO_ADMIN_EMAIL',
  'DEMO_ADMIN_PASSWORD',
];
const missing = names.filter((name) => !process.env[name]);
if (missing.length > 0) {
  console.error(`Fill in these values in .env: ${missing.join(', ')}`);
  process.exit(1);
}
const env = process.env;

const supabase = createClient(env.SUPABASE_URL, env.SUPABASE_SECRET_KEY, {
  auth: { persistSession: false, autoRefreshToken: false },
});
await seedDemo(supabase, {
  customerPhone: env.DEMO_CUSTOMER_PHONE,
  providerPhone: env.DEMO_PROVIDER_PHONE,
  adminEmail: env.DEMO_ADMIN_EMAIL,
  adminPassword: env.DEMO_ADMIN_PASSWORD,
});

console.log(`The demo accounts and their data are ready.

The secret key cannot make anyone an admin. The first time, also run this in the SQL editor:

update public.profiles set is_admin = true
where id = (select id from auth.users where raw_app_meta_data ->> 'demo_role' = 'admin');`);
