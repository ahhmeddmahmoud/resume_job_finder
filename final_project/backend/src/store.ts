import { ApiError } from "./env.ts";

export async function hash(value: unknown): Promise<string> {
  const bytes = new TextEncoder().encode(JSON.stringify(value));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest), (b) => b.toString(16).padStart(2, "0")).join("");
}

export async function readCache<T>(db: D1Database, keys: string[]): Promise<Map<string, T>> {
  if (keys.length === 0) return new Map();
  const marks = keys.map(() => "?").join(",");
  const { results } = await db
    .prepare(`SELECT key, value FROM cache WHERE expires_at > ? AND key IN (${marks})`)
    .bind(Date.now(), ...keys)
    .all<{ key: string; value: string }>();
  return new Map(results.map((row) => [row.key, JSON.parse(row.value) as T]));
}

export async function writeCache(
  db: D1Database,
  entries: [key: string, value: unknown][],
  hours: number,
): Promise<void> {
  if (entries.length === 0) return;
  const expiresAt = Date.now() + hours * 3_600_000;
  const statement = db.prepare(
    "INSERT OR REPLACE INTO cache (key, value, expires_at) VALUES (?, ?, ?)",
  );
  await db.batch(entries.map(([k, v]) => statement.bind(k, JSON.stringify(v), expiresAt)));
}

/** Counts one use, and stops a user who passed the daily limit. */
export async function countUse(
  db: D1Database,
  uid: string,
  kind: string,
  limit: number,
): Promise<void> {
  const day = new Date().toISOString().slice(0, 10);
  const row = await db
    .prepare(
      `INSERT INTO usage (uid, day, kind, count) VALUES (?, ?, ?, 1)
       ON CONFLICT (uid, day, kind) DO UPDATE SET count = count + 1
       RETURNING count`,
    )
    .bind(uid, day, kind)
    .first<{ count: number }>();
  if ((row?.count ?? 1) > limit) throw new ApiError(429, "daily_limit");
}

export async function deleteExpired(db: D1Database): Promise<void> {
  const lastWeek = new Date(Date.now() - 7 * 86_400_000).toISOString().slice(0, 10);
  await db.batch([
    db.prepare("DELETE FROM cache WHERE expires_at <= ?").bind(Date.now()),
    db.prepare("DELETE FROM usage WHERE day < ?").bind(lastWeek),
  ]);
}
