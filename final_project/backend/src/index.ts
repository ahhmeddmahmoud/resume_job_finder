import { analyzeCv } from "./analyze.ts";
import { requireUser } from "./auth.ts";
import { ApiError, type Env } from "./env.ts";
import { findJobs } from "./jobs.ts";
import { countUse, deleteExpired } from "./store.ts";

const MAX_BODY_BYTES = 200_000;

async function readBody(request: Request): Promise<Record<string, unknown>> {
  const bytes = await request.arrayBuffer();
  if (bytes.byteLength > MAX_BODY_BYTES) throw new ApiError(413, "too_large");
  try {
    const body: unknown = JSON.parse(new TextDecoder().decode(bytes));
    if (body && typeof body === "object" && !Array.isArray(body)) {
      return body as Record<string, unknown>;
    }
  } catch {
    // Reported below.
  }
  throw new ApiError(400, "bad_json");
}

async function handle(request: Request, env: Env): Promise<unknown> {
  const { pathname } = new URL(request.url);
  if (request.method === "GET" && pathname === "/health") return { ok: true };

  const isAnalysis = pathname === "/v1/analyze";
  if (request.method !== "POST" || (!isAnalysis && pathname !== "/v1/jobs")) {
    throw new ApiError(404, "not_found");
  }
  const uid = await requireUser(request, env.FIREBASE_PROJECT_ID);
  const body = await readBody(request);
  if (isAnalysis) {
    await countUse(env.DB, uid, "analyze", Number(env.ANALYSES_PER_DAY));
    return analyzeCv(env, body);
  }
  await countUse(env.DB, uid, "jobs", Number(env.JOB_SEARCHES_PER_DAY));
  return findJobs(env, body);
}

export default {
  async fetch(request, env) {
    try {
      return Response.json(await handle(request, env));
    } catch (error) {
      if (error instanceof ApiError) {
        return Response.json({ error: error.code }, { status: error.status });
      }
      console.error("unexpected", error instanceof Error ? error.name : "error");
      return Response.json({ error: "server_error" }, { status: 500 });
    }
  },
  async scheduled(_event, env) {
    await deleteExpired(env.DB);
  },
} satisfies ExportedHandler<Env>;
