import assert from "node:assert/strict";
import { afterEach, beforeEach, mock, test } from "node:test";
import type { Env } from "../src/env.ts";
import { askGemini } from "../src/gemini.ts";
import server from "../src/index.ts";
import { deleteExpired, readCache, writeCache } from "../src/store.ts";
import { geminiAnswer, publicKeys, testEnv, token } from "./helpers.ts";

let env: Env;
let calls: { url: string; body: string }[];
let gemini: ((prompt: string) => Response)[];
let search: (url: URL) => Response;

const realFetch = globalThis.fetch;
beforeEach(() => {
  env = testEnv();
  calls = [];
  gemini = [];
  search = () => Response.json({ data: { jobs: [] } });
  mock.method(console, "warn", () => {});
  globalThis.fetch = (async (input: string | URL, init?: { body?: string }) => {
    const url = new URL(input);
    calls.push({ url: url.href, body: init?.body ?? "" });
    if (url.hostname === "www.googleapis.com") return Response.json(publicKeys);
    if (url.hostname === "jsearch.p.rapidapi.com") return search(url);
    const answer = gemini.shift();
    assert.ok(answer, "unexpected Gemini call");
    return answer(init?.body ?? "");
  }) as typeof fetch;
});
afterEach(() => {
  globalThis.fetch = realFetch;
  mock.restoreAll();
});

const count = (part: string) => calls.filter((call) => call.url.includes(part)).length;

async function post(path: string, body: unknown, auth?: string) {
  const request = new Request(`https://api.test${path}`, {
    method: "POST",
    headers: { authorization: `Bearer ${auth ?? (await token())}` },
    body: typeof body === "string" ? body : JSON.stringify(body),
  });
  const response = await (server.fetch as (r: Request, e: Env) => Promise<Response>)(request, env);
  return { status: response.status, body: (await response.json()) as any };
}

const accountantJobs = () =>
  Response.json({
    data: {
      jobs: [
        {
          job_id: "senior",
          job_title: "Senior Accountant",
          employer_name: "A",
          job_location: "Cairo • via Bayt.com",
          job_description: "Lead the closing.",
          job_apply_link: "javascript:alert(1)",
        },
        {
          job_id: "junior",
          job_title: '"محاسب”',
          employer_name: "B",
          job_location: "Cairo",
          job_description: "إعداد القوائم المالية",
          job_apply_link: "https://example.com/apply",
        },
      ],
    },
  });
const requirements = () =>
  geminiAnswer({
    jobs: [
      { i: 0, skills: ["Excel", "Financial closing"], minYears: null, level: "senior" },
      { i: 1, skills: ["Excel", "Financial statements"], minYears: 1, level: null },
    ],
  });
const fits = () =>
  geminiAnswer({
    jobs: [
      { i: 0, occupation: "same", matched: [0, 1] },
      { i: 1, occupation: "same", matched: [0, 1] },
    ],
  });
const accountant = {
  title: "Accountant",
  city: "القاهرة",
  skills: ["Excel", "Preparing financial statements"],
  experienceYears: 1,
};

test("rejects missing, forged, expired and foreign tokens", async () => {
  const good = await token();
  const bad = [
    "",
    "a.b.c",
    `${good.slice(0, -8)}AAAAAAAA`,
    await token({ exp: 1000 }),
    await token({ aud: "other-project" }),
    await token({ iss: "https://securetoken.google.com/other" }),
    await token({ sub: "" }),
    await token({}, { alg: "none" }),
    await token({}, { kid: "unknown" }),
  ];
  for (const auth of bad) assert.equal((await post("/v1/jobs", accountant, auth)).status, 401);
  assert.equal(count("rapidapi"), 0);
});

test("scores jobs outside programming and puts the best first", async () => {
  search = accountantJobs;
  gemini = [requirements, fits];
  const { status, body } = await post("/v1/jobs", accountant);
  assert.equal(status, 200);
  assert.deepEqual(
    body.jobs.map((job: any) => [job.id, job.title, job.matchPercentage]),
    [
      ["junior", "محاسب", 100],
      ["senior", "Senior Accountant", 60],
    ],
  );
  assert.equal(body.jobs[1].missingExperienceYears, 4);
  assert.equal(body.jobs[1].location, "Cairo");
  assert.equal(body.jobs[1].applyUrl, null);
  assert.match(calls.find((c) => c.url.includes("rapidapi"))!.url, /Accountant\+in\+Cairo/);
});

test("a repeated search costs nothing, and other users share it", async () => {
  search = accountantJobs;
  gemini = [requirements, fits, fits];
  const inEgypt = { ...accountant, city: "مصر" };
  await post("/v1/jobs", inEgypt);
  await post("/v1/jobs", inEgypt);
  assert.equal(count("rapidapi"), 1);
  assert.equal(count("generativelanguage"), 2);
  // Another user with other skills: only the comparison is new.
  await post("/v1/jobs", { ...inEgypt, skills: ["SAP"] }, await token({ sub: "user-2" }));
  assert.equal(count("rapidapi"), 1);
  assert.equal(count("generativelanguage"), 3);
});

test("adds jobs from the whole country when the city has only a few", async () => {
  const jobs = (...ids: string[]) =>
    Response.json({
      data: ids.map((id) => ({ job_id: id, job_title: `Nurse ${id}`, employer_name: "H" })),
    });
  search = (url) => (url.searchParams.get("query")!.includes("Cairo") ? jobs("a") : jobs("a", "b"));
  const nurseJobs = { title: "Nurse", city: "Cairo" };
  const { body } = await post("/v1/jobs", nurseJobs);
  assert.deepEqual(body.jobs.map((job: any) => job.id), ["a", "b"]);
});

test("keeps the city jobs when the wider search fails", async () => {
  search = (url) =>
    url.searchParams.get("query")!.includes("Cairo")
      ? Response.json({ data: [{ job_id: "a", job_title: "Nurse" }] })
      : new Response("", { status: 429 });
  const { status, body } = await post("/v1/jobs", { title: "Nurse", city: "Cairo" });
  assert.deepEqual([status, body.jobs.length], [200, 1]);
});

test("searches the whole country when the city has no jobs", async () => {
  search = (url) =>
    url.searchParams.get("query")!.includes("Riyadh")
      ? Response.json({ data: [] })
      : accountantJobs();
  gemini = [requirements, fits];
  const { body } = await post("/v1/jobs", { ...accountant, city: "الرياض" });
  assert.equal(body.jobs.length, 2);
  assert.match(calls.filter((c) => c.url.includes("rapidapi"))[1].url, /Saudi\+Arabia.*country=sa/);
});

test("shows real jobs without a score when the AI refuses", async () => {
  search = accountantJobs;
  gemini = Array(4).fill(() => new Response("", { status: 429 }));
  const { status, body } = await post("/v1/jobs", accountant);
  assert.equal(status, 200);
  assert.equal(body.jobs.length, 2);
  assert.equal(body.jobs[0].matchPercentage, null);
});

test("searches an Arabic title in English, and compares with the CV profession", async () => {
  search = accountantJobs;
  gemini = [() => geminiAnswer({ title: "Accountant" }), requirements, fits];
  const wish = { ...accountant, title: "محاسب", profession: "Nurse" };
  await post("/v1/jobs", wish);
  await post("/v1/jobs", wish);
  assert.match(calls.find((c) => c.url.includes("rapidapi"))!.url, /Accountant\+in\+Cairo/);
  const asked = calls.filter((c) => c.url.includes("generativelanguage"));
  assert.equal(asked.length, 3);
  assert.match(asked[2].body, /Nurse/);
});

test("keeps the Arabic title when it cannot be translated", async () => {
  gemini = Array(4).fill(() => new Response("", { status: 429 }));
  const { status } = await post("/v1/jobs", { ...accountant, title: "محاسب" });
  assert.equal(status, 200);
  assert.ok(calls.some((c) => c.url.includes(encodeURIComponent("محاسب"))));
});

test("reports a finished job search quota, and does not cache it", async () => {
  search = () => new Response("", { status: 429 });
  const { status, body } = await post("/v1/jobs", accountant);
  assert.deepEqual([status, body.error], [503, "jobs_quota"]);
  await post("/v1/jobs", accountant);
  assert.equal(count("rapidapi"), 2);
});

const cv = "Nurse with 3 years in intensive care. Skills: patient care, IV therapy, CPR.";
const nurse = () =>
  geminiAnswer({
    bestJobTitle: "Nurse",
    experienceYears: 3,
    skills: ["Patient care", "IV therapy", "Patient care", 5],
    missingSkills: ["PALS"],
    summary: "ممرضة",
    strengths: ["خبرة في العناية المركزة"],
    skillsScore: 80,
    experienceScore: 70,
    clarityScore: 250,
  });

test("analyses a nurse's CV and cleans the answer", async () => {
  gemini = [nurse];
  const { status, body } = await post("/v1/analyze", { resumeText: cv });
  assert.equal(status, 200);
  assert.equal(body.bestJobTitle, "Nurse");
  assert.deepEqual(body.skills, ["Patient care", "IV therapy"]);
  assert.equal(body.clarityScore, 100);
  assert.equal(body.matchPercentage, 83);
});

test("never stores the CV", async () => {
  gemini = [nurse];
  await post("/v1/analyze", { resumeText: cv });
  const rows = await env.DB.prepare("SELECT value FROM cache").all();
  assert.equal(rows.results.length, 0);
});

test("refuses empty text and files that are not a CV", async () => {
  assert.equal((await post("/v1/analyze", { resumeText: "hi" })).body.error, "cv_text_missing");
  gemini = [() => geminiAnswer({ notCv: true })];
  assert.equal((await post("/v1/analyze", { resumeText: "x".repeat(80) })).status, 422);
});

test("stops a user at the daily limit, but not the others", async () => {
  gemini = [nurse, nurse, nurse];
  await post("/v1/analyze", { resumeText: cv });
  await post("/v1/analyze", { resumeText: cv });
  const third = await post("/v1/analyze", { resumeText: cv });
  assert.deepEqual([third.status, third.body.error], [429, "daily_limit"]);
  const other = await post("/v1/analyze", { resumeText: cv }, await token({ sub: "user-2" }));
  assert.equal(other.status, 200);
});

test("rejects bad JSON, large bodies and unknown paths", async () => {
  assert.equal((await post("/v1/jobs", "{")).status, 400);
  assert.equal((await post("/v1/jobs", "[]")).status, 400);
  assert.equal((await post("/v1/analyze", { resumeText: "x".repeat(300_000) })).status, 413);
  assert.equal((await post("/admin", {})).status, 404);
});

test("understands matched skills given by name or as text", async () => {
  search = accountantJobs;
  gemini = [
    requirements,
    () =>
      geminiAnswer({
        jobs: [
          { i: 0, occupation: "same", matched: ["excel", "Financial closing"] },
          { i: 1, occupation: "same", matched: ["0", 1, 1, 9, "Cooking"] },
        ],
      }),
  ];
  const { body } = await post("/v1/jobs", accountant);
  assert.deepEqual(body.jobs.map((job: any) => job.matchPercentage), [100, 60]);
});

test("gives no score when the comparison of a job is unreadable", async () => {
  search = accountantJobs;
  gemini = [requirements, () => geminiAnswer({ jobs: [{ i: 0, occupation: "same" }] })];
  const { body } = await post("/v1/jobs", accountant);
  assert.deepEqual(body.jobs.map((job: any) => job.matchPercentage), [null, null]);
});

test("reads the whole post, because requirements often come last", async () => {
  search = () =>
    Response.json({
      data: [{ job_id: "long", job_title: "Teacher", job_description: `${"About us. ".repeat(400)}TEFL` }],
    });
  gemini = [
    (prompt) => {
      assert.match(prompt, /TEFL/);
      return geminiAnswer({ jobs: [] });
    },
  ];
  assert.equal((await post("/v1/jobs", accountant)).status, 200);
  assert.equal(gemini.length, 0);
});

test("accepts a list where an object with jobs was asked for", async () => {
  const bare = (answer: () => Response) => async () => {
    const body = (await answer().json()) as any;
    const { jobs } = JSON.parse(body.candidates[0].content.parts[0].text);
    return geminiAnswer(jobs);
  };
  search = accountantJobs;
  const answers = [await bare(requirements)(), await bare(fits)()];
  gemini = answers.map((answer) => () => answer);
  const { body } = await post("/v1/jobs", accountant);
  assert.deepEqual(body.jobs.map((job: any) => job.matchPercentage), [100, 60]);
  assert.equal(count("generativelanguage"), 2);
});

test("unwraps an object that came inside a list, and skips other shapes", async () => {
  gemini = [() => geminiAnswer("text"), () => geminiAnswer([{ ok: 1 }])];
  assert.deepEqual(await askGemini("key", "hello", 1), { ok: 1 });
});

test("tries a busy model again", async () => {
  const busy = () => new Response("", { status: 503 });
  gemini = [busy, busy, busy, busy, () => geminiAnswer({ ok: 1 })];
  assert.deepEqual(await askGemini("key", "hello", 1), { ok: 1 });
});

test("expired rows are ignored and deleted", async () => {
  await writeCache(env.DB, [["old", 1]], -1);
  await writeCache(env.DB, [["new", 2]], 1);
  assert.deepEqual([...(await readCache(env.DB, ["old", "new"]))], [["new", 2]]);
  await deleteExpired(env.DB);
  const rows = await env.DB.prepare("SELECT key FROM cache").all();
  assert.equal(rows.results.length, 1);
});

test("starts an interview without giving the app the API key", async () => {
  const pass = () => Response.json({ name: "auth_tokens/one-time" });
  const questions = () => geminiAnswer({ questions: ["بتقفل الشهر إزاي؟"] });
  gemini = [questions, pass, questions, pass];
  const job = {
    jobTitle: "Accountant",
    jobDescription: "Monthly closing",
    askedBefore: ["بتعمل تسوية البنك إزاي؟"],
    language: "ar",
  };
  const { status, body } = await post("/v1/interview", job);
  assert.equal(status, 200);
  assert.match(body.url, /^wss:.*Constrained\?access_token=auth_tokens\/one-time$/);
  assert.ok(!JSON.stringify(body).includes("gemini-test"));

  assert.deepEqual(body.questions, ["بتقفل الشهر إزاي؟"]);
  assert.match(calls.at(-2)!.body, /Monthly closing/);
  assert.match(calls.at(-2)!.body, /تسوية البنك/);

  const sent = JSON.parse(calls.at(-1)!.body);
  assert.equal(sent.uses, 1);
  assert.equal(sent.fieldMask, undefined);
  const prompt = sent.bidiGenerateContentSetup.systemInstruction.parts[0].text;
  assert.match(prompt, /Egyptian Arabic/);
  assert.match(prompt, /Accountant/);
  assert.match(prompt, /2\. بتقفل الشهر إزاي؟/);

  assert.equal((await post("/v1/interview", job)).status, 200);
  assert.equal((await post("/v1/interview", job)).body.error, "daily_limit");
});

test("says so when an interview cannot start", async () => {
  assert.equal((await post("/v1/interview", {})).body.error, "job_missing");
  const refused = () => new Response("no", { status: 429 });
  gemini = Array(5).fill(refused);
  const { status, body } = await post("/v1/interview", { jobTitle: "Nurse", language: "en" });
  assert.deepEqual([status, body.error], [503, "ai_unavailable"]);
});

test("still interviews for the job when the questions could not be prepared", async () => {
  const refused = () => new Response("no", { status: 429 });
  gemini = [...Array(4).fill(refused), () => Response.json({ name: "auth_tokens/one-time" })];
  const { status, body } = await post("/v1/interview", { jobTitle: "Nurse", language: "en" });
  assert.equal(status, 200);
  assert.deepEqual(body.questions, []);
  assert.match(calls.at(-1)!.body, /fit only this job/);
});

test("reviews an interview and averages the scores itself", async () => {
  const answer = { question: "Tell me about yourself", comment: "Clear", strongerAnswer: "I..." };
  gemini = [
    () =>
      geminiAnswer({
        score: 99,
        answers: [
          { ...answer, score: 60 },
          { ...answer, score: 81 },
          { ...answer, score: "high" },
          null,
        ],
        strengths: ["Calm", "Calm"],
        practice: ["Give results"],
      }),
  ];
  const { status, body } = await post("/v1/interview/report", {
    jobTitle: "Accountant",
    language: "ar",
    lines: [
      { isUser: false, text: "عرفني بنفسك" },
      { isUser: true, text: "أنا محاسب" },
      { isUser: true, text: 5 },
      null,
    ],
  });
  assert.equal(status, 200);
  assert.equal(body.score, 71);
  assert.equal(body.answers.length, 2);
  assert.deepEqual(body.strengths, ["Calm"]);
  const prompt = JSON.parse(calls.at(-1)!.body).contents[0].parts[0].text;
  assert.match(prompt, /Egyptian Arabic/);
  assert.match(prompt, /"speaker":"candidate","text":"أنا محاسب"/);
});

test("does not score an interview without answers", async () => {
  const silent = { lines: [{ isUser: false, text: "Hello" }] };
  assert.equal((await post("/v1/interview/report", silent)).body.error, "no_answers");
  assert.equal(count("generateContent"), 0);

  gemini = [() => geminiAnswer({ answers: [] })];
  const hello = { lines: [{ isUser: true, text: "Hello" }] };
  const { status, body } = await post("/v1/interview/report", hello);
  assert.deepEqual([status, body.error], [422, "no_answers"]);
});

test("copies a CV into the builder and drops broken parts", async () => {
  gemini = [
    () =>
      geminiAnswer({
        name: "Mona Adel",
        experience: [
          { title: "Accountant", place: "Al Nour", points: ["Closed accounts", 3] },
          {},
          null,
        ],
        skills: ["Excel", "Excel"],
        languages: "Arabic",
      }),
    () => geminiAnswer({ notCv: true }),
  ];
  const resumeText = "Mona Adel, accountant at Al Nour. ".repeat(3);
  const { status, body } = await post("/v1/cv/import", { resumeText });
  assert.equal(status, 200);
  assert.deepEqual(body.experience, [
    { title: "Accountant", place: "Al Nour", dates: "", link: "", points: ["Closed accounts"] },
  ]);
  assert.deepEqual([body.skills, body.languages, body.email], [["Excel"], [], ""]);

  assert.equal((await post("/v1/cv/import", { resumeText })).body.error, "not_a_cv");
  assert.equal((await post("/v1/cv/import", {})).body.error, "cv_text_missing");
});

test("words what the person wrote, and needs something to word", async () => {
  gemini = [() => geminiAnswer({ lines: ["Closed monthly accounts", ""] })];
  const notes = "كنت بقفل الحسابات";
  const good = await post("/v1/cv/wording", { part: "experience", title: "Accountant", notes });
  assert.deepEqual(good.body, { lines: ["Closed monthly accounts"] });
  assert.match(calls.at(-1)!.body, /كنت بقفل الحسابات/);

  const wording = async (body: unknown) => (await post("/v1/cv/wording", body)).body.error;
  assert.equal(await wording({ part: "experience" }), "notes_missing");
  assert.equal(await wording({ part: "summary", cv: {} }), "notes_missing");
  assert.equal(await wording({ part: "salary", notes }), "bad_part");

  gemini = [() => geminiAnswer({ lines: [] })];
  assert.equal(await wording({ part: "skills", notes }), "ai_unavailable");
  assert.equal(await wording({ part: "skills", notes }), "daily_limit");
});
