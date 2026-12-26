import { readdir, readFile } from 'node:fs/promises';
import { PGlite } from '@electric-sql/pglite';
import { btree_gist } from '@electric-sql/pglite/contrib/btree_gist';

const bootstrapFile = new URL('./bootstrap.sql', import.meta.url);
const migrationsDir = new URL('../../migrations/', import.meta.url);

/** Creates a fresh in-memory database with every migration applied. Close it after use. */
export async function createDatabase() {
  const db = await PGlite.create({ extensions: { btree_gist } });
  await db.exec(await readFile(bootstrapFile, 'utf8'));

  for (const name of await migrationNames()) {
    try {
      await db.exec(await readFile(new URL(name, migrationsDir), 'utf8'));
    } catch (cause) {
      throw new Error(`Migration ${name} failed: ${cause.message}`, { cause });
    }
  }
  return db;
}

/** Migrations in name order. pg_cron does not exist in PGlite, so `_cron_` files are skipped. */
async function migrationNames() {
  const names = await readdir(migrationsDir);
  return names.filter((name) => name.endsWith('.sql') && !name.includes('_cron_')).sort();
}

/**
 * Runs `callback(tx)` like one API request: a single transaction with the given role and JWT
 * claims. Both are transaction-local, so they are restored on success and on error. If a query
 * throws, everything done in the callback is rolled back; use one call per simulated request.
 */
export function runAs(db, { role, userId = null }, callback) {
  return db.transaction(async (tx) => {
    const claims = JSON.stringify(userId ? { sub: userId, role } : { role });
    await tx.query(
      `select set_config('request.jwt.claims', $1, true), set_config('role', $2, true)`,
      [claims, role],
    );
    return callback(tx);
  });
}
