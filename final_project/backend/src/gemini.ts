import { ApiError } from "./env.ts";

// The light models answer in seconds; the larger ones are slower and more often busy.
const MODELS = [
  "gemini-3.5-flash-lite",
  "gemini-3.1-flash-lite",
  "gemini-3.8-flash",
  "gemini-3.6-flash",
];
const TOTAL_MS = 40_000;
const ATTEMPT_MS = 20_000;

type Json = Record<string, unknown>;
const isObject = (value: unknown): value is Json =>
  typeof value === "object" && value !== null && !Array.isArray(value);

/** Models sometimes return the bare list of jobs, or wrap the object in a list. */
function toObject(value: unknown): Json | null {
  if (isObject(value)) return value;
  if (!Array.isArray(value) || value.length === 0 || !value.every(isObject)) return null;
  if (value.every((item) => "i" in item)) return { jobs: value };
  return value.length === 1 ? value[0] : null;
}

/** Asks Gemini for JSON. Busy models get two more tries after a short wait. */
export async function askGemini(
  apiKey: string,
  prompt: string,
  waitMs = 3000,
  totalMs = TOTAL_MS,
): Promise<Record<string, unknown>> {
  const deadline = Date.now() + totalMs;
  let candidates = MODELS;

  for (let round = 0; round < 3 && candidates.length > 0; round++) {
    if (round > 0) await new Promise((resolve) => setTimeout(resolve, waitMs * round));
    const busy: string[] = [];
    for (const model of candidates) {
      const left = deadline - Date.now();
      if (left <= 0) throw new ApiError(503, "ai_unavailable");
      try {
        const response = await fetch(
          `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent`,
          {
            method: "POST",
            headers: { "content-type": "application/json", "x-goog-api-key": apiKey },
            body: JSON.stringify({
              contents: [{ role: "user", parts: [{ text: prompt }] }],
              generationConfig: { responseMimeType: "application/json" },
            }),
            signal: AbortSignal.timeout(Math.min(left, ATTEMPT_MS)),
          },
        );
        if (!response.ok) {
          console.warn("gemini", model, response.status);
          if (response.status === 503) busy.push(model);
          continue;
        }
        const body = (await response.json()) as {
          candidates?: { content?: { parts?: { text?: string }[] } }[];
        };
        const text = body.candidates?.[0]?.content?.parts?.map((p) => p.text ?? "").join("");
        const json = toObject(JSON.parse(text ?? ""));
        if (json) return json;
        console.warn("gemini", model, "unexpected JSON shape");
      } catch (error) {
        // The message is left out because it could quote the CV.
        console.warn("gemini", model, error instanceof Error ? error.name : "error");
      }
    }
    candidates = busy;
  }
  throw new ApiError(503, "ai_unavailable");
}

export function stringList(value: unknown, max: number): string[] {
  if (!Array.isArray(value)) return [];
  const items = value.filter((item) => typeof item === "string").map((item) => item.trim());
  return [...new Set(items.filter((item) => item.length > 0))].slice(0, max);
}

export function text(value: unknown, max: number): string {
  return typeof value === "string" ? value.trim().slice(0, max) : "";
}

export function numberBetween(value: unknown, min: number, max: number): number | null {
  const number = typeof value === "number" ? value : Number.NaN;
  return Number.isFinite(number) ? Math.min(max, Math.max(min, Math.round(number))) : null;
}
