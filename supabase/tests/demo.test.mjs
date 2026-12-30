// scripts/seed_demo.mjs and reset_demo_data() together. Supabase Auth, Storage, and the Data API are
// replaced by a small client that writes to PGlite.
import assert from 'node:assert/strict';
import { after, before, beforeEach, test } from 'node:test';
import { seedDemo } from '../../scripts/seed_demo.mjs';
import { asUser, createCustomer, rpc } from './helpers/accounts.mjs';
import { confirmArgs } from './helpers/bookings.mjs';
import { createDatabase, runAs } from './helpers/database.mjs';
import { at, insertBooking } from './helpers/requests.mjs';

const config = {
  customerPhone: '+201000000901',
  providerPhone: '+201000000902',
  adminEmail: 'Admin@demo.example',
  adminPassword: 'a long password',
};

let db;
/** The user ids of the demo accounts by role. */
let ids;

const result = async (action) => {
  try {
    return { data: await action(), error: null };
  } catch (error) {
    return { data: null, error };
  }
};

/** The parts of supabase-js that seedDemo uses. */
function fakeSupabase(database) {
  const saveUser = async (sql, parameters) => ({
    user: (await database.query(`${sql} returning id`, parameters)).rows[0],
  });
  return {
    auth: {
      admin: {
        listUsers: () =>
          result(async () => ({
            users: (await database.query('select id, phone, email from auth.users')).rows,
          })),
        createUser: ({ phone, email, app_metadata }) =>
          result(() =>
            saveUser('insert into auth.users (phone, email, raw_app_meta_data) values ($1, $2, $3)', [
              phone?.replace('+', ''),
              email?.toLowerCase(),
              app_metadata,
            ]),
          ),
        updateUserById: (id, { app_metadata }) =>
          result(() =>
            saveUser('update auth.users set raw_app_meta_data = $2 where id = $1', [
              id,
              app_metadata,
            ]),
          ),
      },
    },
    storage: {
      from: (bucket) => ({
        upload: (path, body, { contentType, upsert }) =>
          result(async () => {
            assert.ok(body.length > 0 && contentType === 'image/jpeg' && upsert);
            await database.query(
              `insert into storage.objects (bucket_id, name) values ($1, $2)
               on conflict (bucket_id, name) do nothing`,
              [bucket, path],
            );
          }),
      }),
    },
    rpc: (name) =>
      result(() =>
        runAs(database, { role: 'service_role' }, (tx) => tx.query(`select public.${name}()`)),
      ),
  };
}

const seed = () => seedDemo(fakeSupabase(db), config);
const reset = () => db.query('select public.reset_demo_data()');
const rows = async (sql, parameters) => (await db.query(sql, parameters)).rows;

/** The number of rows in every table that the accounts or the reset write to. */
async function rowCounts() {
  const tables = await rows(
    `select c.oid::regclass::text as name from pg_class c
     where c.relkind = 'r' and c.relnamespace in ('public'::regnamespace, 'storage'::regnamespace)
       or c.oid = 'auth.users'::regclass
     order by 1`,
  );
  const counts = {};
  for (const { name } of tables) {
    counts[name] = (await rows(`select count(*)::int as total from ${name}`))[0].total;
  }
  return counts;
}

/** The booking between two demo accounts with a status, or undefined. */
const bookingOf = async (customer, provider, status) =>
  (
    await rows(
      `select * from public.bookings
       where customer_id = $1 and provider_id = $2 and status = $3 order by appointment_at desc`,
      [ids[customer], ids[provider], status],
    )
  )[0];

before(async () => {
  db = await createDatabase();
  await seed();
  const accounts = await rows(
    `select id, raw_app_meta_data ->> 'demo_role' as role from auth.users
     where raw_app_meta_data is not null`,
  );
  ids = Object.fromEntries(accounts.map(({ role, id }) => [role, id]));
});

beforeEach(reset);

after(() => db?.close());

test('seeding again repeats nothing', async () => {
  const counts = await rowCounts();
  assert.equal(counts['auth.users'], 8);
  await seed();
  assert.deepEqual(await rowCounts(), counts);
});

test('the seed marks an account that already exists', async () => {
  await db.query(`update auth.users set raw_app_meta_data = null where id = $1`, [ids.customer_1]);
  await assert.rejects(reset(), /Expected one demo account with the role customer_1, but found 0/);
  await seed();
  const [{ role }] = await rows(
    `select raw_app_meta_data ->> 'demo_role' as role from auth.users where id = $1`,
    [ids.customer_1],
  );
  assert.equal(role, 'customer_1');
});

test('only the service role can reset', async () => {
  for (const role of ['anon', 'authenticated']) {
    await assert.rejects(
      runAs(db, { role, userId: ids.admin }, (tx) => tx.query('select public.reset_demo_data()')),
      /permission denied for function/,
      role,
    );
  }
});

test('a reset undoes what a visitor did', async () => {
  const counts = await rowCounts();
  await rpc(db, ids.customer_1, 'complete_profile', { p_full_name: 'زائر' });
  await asUser(db, ids.customer_1, (tx) => tx.query('delete from public.addresses'));
  await rpc(db, ids.provider_1, 'settle_debt_demo');
  const booking = await bookingOf('customer_1', 'provider_1', 'on_the_way');
  await rpc(db, ids.customer_1, 'cancel_booking', {
    p_booking_id: booking.id,
    p_reason: 'other',
    p_note: null,
  });

  await reset();
  assert.deepEqual(await rowCounts(), counts);
  assert.ok(await bookingOf('customer_1', 'provider_1', 'on_the_way'));
  const [profile] = await rows('select full_name from public.profiles where id = $1', [
    ids.customer_1,
  ]);
  assert.equal(profile.full_name, 'سارة أحمد');
});

test('a reset leaves other accounts alone', async () => {
  // Not createProvider: it adds a second plumbing category, and the reset looks for the only one.
  const provider = await createCustomer(db);
  await db.query(
    `with provider as (
       insert into public.provider_profiles (id, bio, status) values ($1, 'x', 'verified')
       returning id
     ), category as (
       insert into public.provider_categories
       select p.id, c.id from provider p, public.categories c where c.icon = 'plumbing'
     )
     insert into public.provider_areas
     select p.id, a.id from provider p, public.areas a where a.name_en = 'Maadi'`,
    [provider.id],
  );
  const bookingId = await insertBooking(db, provider.id);
  const otherRows = () =>
    rows(
      `select b.*, r.status as request_status, pp.status as provider_status
       from public.bookings b
       join public.service_requests r on r.id = b.request_id
       join public.provider_profiles pp on pp.id = b.provider_id
       where b.id = $1`,
      [bookingId],
    );
  const before = await otherRows();
  assert.equal(before.length, 1);
  await reset();
  assert.deepEqual(await otherRows(), before);
});

test('a reset does not make the demo admin an admin, and does not undo it', async () => {
  const isAdmin = async () =>
    (await rows('select is_admin from public.profiles where id = $1', [ids.admin]))[0].is_admin;
  assert.equal(await isAdmin(), false);
  await db.query('update public.profiles set is_admin = true where id = $1', [ids.admin]);
  await reset();
  assert.equal(await isAdmin(), true);

  const pending = await rpc(db, ids.admin, 'admin_list_providers', { p_status: 'pending' });
  assert.deepEqual(
    pending.map((provider) => provider.provider_id),
    [ids.provider_5],
  );
  const details = await rpc(db, ids.admin, 'admin_get_provider', {
    p_provider_id: ids.provider_5,
  });
  const files = await rows(
    `select from storage.objects where bucket_id = 'identity' and name = any ($1)`,
    [[details.id_front_path, details.id_back_path]],
  );
  assert.equal(files.length, 2);
});

test('requests and bookings have every status', async () => {
  const statuses = async (table) =>
    (await rows(`select distinct status from public.${table} order by 1`)).map((row) => row.status);
  assert.deepEqual(await statuses('service_requests'), [
    'booked',
    'cancelled',
    'completed',
    'expired',
    'open',
  ]);
  assert.deepEqual(await statuses('bookings'), [
    'arrived',
    'awaiting_confirmation',
    'cancelled',
    'completed',
    'confirmed',
    'in_progress',
    'on_the_way',
  ]);
});

test('open offers and proposals follow the rules of the RPCs', async () => {
  const strangers = await rows(
    `select o.id from public.offers o
     where o.status = 'active' and not exists (
       select from private.request_matches m
       where m.request_id = o.request_id and m.provider_id = o.provider_id
     )`,
  );
  assert.deepEqual(strangers, []);
  // It raises an error for a time that the provider could not offer.
  const offers = await rows(
    `select private.require_arrival(o.request_id, o.provider_id, o.arrival_at)
     from public.offers o where o.status = 'active'`,
  );
  assert.equal(offers.length, 5);
});

test('what is open stays open until the next reset', async () => {
  const short = await rows(
    `select description from public.service_requests
     where status = 'open' and greatest(window_end, renewal_deadline) < now() + interval '23 hours 59 minutes'`,
  );
  assert.deepEqual(short, []);

  const state = () =>
    rows(
      `select id, status from public.service_requests
       union all select id, status from public.bookings
       union all select id, type from public.notifications order by 1`,
    );
  const before = await state();
  await db.query('select private.run_scheduled_tasks()');
  assert.deepEqual(await state(), before);
});

test('the main screens of the demo customer are not empty', async () => {
  const providers = await rpc(db, ids.customer_1, 'list_providers', {
    p_category_id: null,
    p_area_id: null,
  });
  const demo = providers.filter((provider) => Object.values(ids).includes(provider.provider_id));
  assert.equal(demo.length, 4);
  const isNew = demo.filter((provider) => provider.is_new);
  assert.deepEqual(
    isNew.map((provider) => [provider.provider_id, provider.rating]),
    [[ids.provider_4, null]],
  );
  assert.ok(demo.every((provider) => provider.is_new || Number(provider.rating) >= 4));

  const [{ id: requestId }] = await rows(
    `select r.id from public.service_requests r join public.offers o on o.request_id = r.id
     where r.customer_id = $1 and o.status = 'active' group by r.id having count(*) = 3`,
    [ids.customer_1],
  );
  const offers = await rpc(db, ids.customer_1, 'list_offers', { p_request_id: requestId });
  assert.equal(offers.length, 3);

  const { rows: own } = await asUser(db, ids.customer_1, (tx) =>
    tx.query(`select
      (select count(*)::int from public.addresses where is_default) as default_addresses,
      (select count(*)::int from public.notifications
       where audience = 'customer' and read_at is null) as unread`),
  );
  assert.equal(own[0].default_addresses, 1);
  assert.ok(own[0].unread > 0);
});

test('the main screens of the demo provider are not empty', async () => {
  const requests = await rpc(db, ids.provider_1, 'list_available_requests');
  assert.deepEqual(new Set(requests.map((request) => request.has_my_offer)), new Set([true, false]));

  const wallet = await rpc(db, ids.provider_1, 'get_wallet');
  assert.deepEqual(wallet, { debt_piasters: 3300, limit_piasters: 5000, is_blocked: false });

  const profile = await rpc(db, ids.provider_1, 'get_provider_public', {
    p_provider_id: ids.provider_1,
  });
  assert.equal(profile.portfolio.length, 3);
  assert.equal(profile.reviews_count, 4);
});

test('a portfolio file that a visitor deleted is left out until the next seed', async () => {
  const portfolio = async () =>
    (await rpc(db, ids.customer_1, 'get_provider_public', { p_provider_id: ids.provider_1 }))
      .portfolio;
  const [first] = await portfolio();
  await asUser(db, ids.provider_1, (tx) =>
    tx.query(`delete from storage.objects where bucket_id = 'portfolio' and name = $1`, [
      first.path,
    ]),
  );
  await reset();
  assert.equal((await portfolio()).length, 2);
  await seed();
  assert.equal((await portfolio())[0].path, first.path);
});

test('both demo accounts can continue from where the data stops', async () => {
  const [negotiation] = await rows(
    `select id from public.negotiations where customer_id = $1 and status = 'active'`,
    [ids.customer_1],
  );
  await rpc(db, ids.customer_1, 'accept_proposal', {
    p_negotiation_id: negotiation.id,
    p_version: 3,
  });
  assert.ok(
    await rpc(db, ids.customer_1, 'confirm_booking', confirmArgs(negotiation.id, { p_version: 3 })),
  );

  const trip = { p_booking_id: (await bookingOf('customer_1', 'provider_1', 'on_the_way')).id };
  const { code } = await rpc(db, ids.customer_1, 'issue_arrival_code', trip);
  const arrival = await rpc(db, ids.provider_1, 'confirm_arrival', { ...trip, p_code: code });
  assert.equal(arrival.ok, true);

  const done = await bookingOf('customer_1', 'provider_2', 'completed');
  await rpc(db, ids.customer_1, 'submit_review', {
    p_booking_id: done.id,
    p_overall: 5,
    p_quality: 5,
    p_punctuality: 5,
    p_professionalism: 5,
    p_comment: null,
  });

  const [unanswered] = await rows(
    'select id from public.reviews where provider_id = $1 and reply is null',
    [ids.provider_1],
  );
  await rpc(db, ids.provider_1, 'reply_review', { p_review_id: unanswered.id, p_body: 'شكرًا' });

  const [late] = await rows(
    `select id from public.service_requests where customer_id = $1 and renewal_deadline is not null`,
    [ids.customer_1],
  );
  await rpc(db, ids.customer_1, 'reschedule_request', {
    p_request_id: late.id,
    p_window_start: at('10:00'),
    p_window_end: at('12:00'),
  });
});

test('a visitor who registers the demo customer as a provider is reset too', async () => {
  const other = await createCustomer(db);
  await db.query(
    `insert into public.provider_profiles (id, bio) values ($1, 'visitor'), ($2, 'someone else')`,
    [ids.customer_1, other.id],
  );
  await reset();
  const left = await rows('select id from public.provider_profiles where id = any ($1)', [
    [ids.customer_1, other.id],
  ]);
  assert.deepEqual(left, [{ id: other.id }]);
});
