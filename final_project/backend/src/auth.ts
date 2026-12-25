import { ApiError } from "./env.ts";

const KEYS_URL =
  "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com";
const CLOCK_SKEW_SECONDS = 60;

type Jwk = JsonWebKey & { kid: string };
let cachedKeys: { keys: Jwk[]; expiresAt: number } | undefined;

function decodeBase64Url(text: string): Uint8Array<ArrayBuffer> {
  const binary = atob(text.replaceAll("-", "+").replaceAll("_", "/"));
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

function decodeJson(part: string): Record<string, unknown> {
  return JSON.parse(new TextDecoder().decode(decodeBase64Url(part)));
}

async function findKey(kid: unknown): Promise<Jwk | undefined> {
  const known = cachedKeys?.keys.find((key) => key.kid === kid);
  if (known && cachedKeys!.expiresAt > Date.now()) return known;
  // Google changes the keys, so an unknown id means that ours may be old.
  // Fresh keys are not fetched again, so bad tokens cannot cause many requests.
  if (cachedKeys && cachedKeys.expiresAt > Date.now()) return undefined;

  const response = await fetch(KEYS_URL, { signal: AbortSignal.timeout(5000) });
  if (!response.ok) throw new ApiError(503, "auth_unavailable");
  const { keys } = (await response.json()) as { keys: Jwk[] };
  const maxAge = /max-age=(\d+)/.exec(response.headers.get("cache-control") ?? "");
  const seconds = Math.min(Number(maxAge?.[1] ?? 300), 3600);
  cachedKeys = { keys, expiresAt: Date.now() + seconds * 1000 };
  return keys.find((key) => key.kid === kid);
}

/** Checks a Firebase ID token and returns the user's id. */
export async function requireUser(request: Request, projectId: string): Promise<string> {
  const token = /^Bearer (.+)$/.exec(request.headers.get("authorization") ?? "")?.[1];
  const parts = token?.split(".") ?? [];
  if (parts.length !== 3) throw new ApiError(401, "sign_in_required");

  let header: Record<string, unknown>;
  let claims: Record<string, unknown>;
  let signature: Uint8Array<ArrayBuffer>;
  try {
    header = decodeJson(parts[0]);
    claims = decodeJson(parts[1]);
    signature = decodeBase64Url(parts[2]);
  } catch {
    throw new ApiError(401, "sign_in_required");
  }

  const now = Date.now() / 1000;
  const valid =
    header.alg === "RS256" &&
    claims.aud === projectId &&
    claims.iss === `https://securetoken.google.com/${projectId}` &&
    typeof claims.exp === "number" && claims.exp > now - CLOCK_SKEW_SECONDS &&
    typeof claims.iat === "number" && claims.iat < now + CLOCK_SKEW_SECONDS &&
    typeof claims.sub === "string" && claims.sub.length > 0;
  if (!valid) throw new ApiError(401, "sign_in_required");

  const jwk = await findKey(header.kid);
  if (!jwk) throw new ApiError(401, "sign_in_required");
  const algorithm = { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" };
  const key = await crypto.subtle.importKey("jwk", jwk, algorithm, false, ["verify"]);
  const signed = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
  if (!(await crypto.subtle.verify(algorithm.name, key, signature, signed))) {
    throw new ApiError(401, "sign_in_required");
  }
  return claims.sub as string;
}
