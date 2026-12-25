import { readFileSync } from "node:fs";
import { DatabaseSync, type SQLInputValue } from "node:sqlite";
import type { Env } from "../src/env.ts";

export const PROJECT = "test-project";

/** The small part of D1 that the backend uses, on a real SQLite database. */
function fakeD1(): D1Database {
  const db = new DatabaseSync(":memory:");
  db.exec(readFileSync(new URL("../migrations/0001_init.sql", import.meta.url), "utf8"));
  const prepare = (sql: string, values: SQLInputValue[] = []) => ({
    bind: (...next: SQLInputValue[]) => prepare(sql, next),
    all: async () => ({ results: db.prepare(sql).all(...values) }),
    first: async () => db.prepare(sql).get(...values) ?? null,
    run: async () => db.prepare(sql).run(...values),
  });
  return {
    prepare,
    batch: async (list: { run(): Promise<unknown> }[]) => {
      for (const statement of list) await statement.run();
    },
  } as unknown as D1Database;
}

export function testEnv(): Env {
  return {
    DB: fakeD1(),
    GEMINI_API_KEY: "gemini-test",
    JSEARCH_API_KEY: "jsearch-test",
    FIREBASE_PROJECT_ID: PROJECT,
    ANALYSES_PER_DAY: "2",
    JOB_SEARCHES_PER_DAY: "5",
    INTERVIEWS_PER_DAY: "2",
    CV_REQUESTS_PER_DAY: "5",
  };
}

const algorithm = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
const pair = (await crypto.subtle.generateKey(
  { ...algorithm, modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) },
  true,
  ["sign", "verify"],
)) as CryptoKeyPair;
export const publicKeys = {
  keys: [{ ...(await crypto.subtle.exportKey("jwk", pair.publicKey)), kid: "key-1" }],
};

const encode = (value: unknown) => Buffer.from(JSON.stringify(value)).toString("base64url");

export async function token(claims: object = {}, header: object = {}): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const signed = `${encode({ alg: "RS256", kid: "key-1", ...header })}.${encode({
    aud: PROJECT,
    iss: `https://securetoken.google.com/${PROJECT}`,
    sub: "user-1",
    iat: now,
    exp: now + 3600,
    ...claims,
  })}`;
  const signature = await crypto.subtle.sign(
    algorithm.name,
    pair.privateKey,
    new TextEncoder().encode(signed),
  );
  return `${signed}.${Buffer.from(signature).toString("base64url")}`;
}

export const geminiAnswer = (value: unknown) =>
  Response.json({ candidates: [{ content: { parts: [{ text: JSON.stringify(value) }] } }] });
