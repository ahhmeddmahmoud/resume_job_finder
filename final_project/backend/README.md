# JobMatch backend

A small Cloudflare Worker between the app and Gemini and JSearch. The API keys stay here,
and searches are shared between users. Firebase still handles accounts and saved data.

| Request | Body | Answer |
|---|---|---|
| `GET /health` | | `{ "ok": true }` |
| `POST /v1/analyze` | `resumeText`, `language`, `field`, `experienceLevel`, `experienceYears` | CV analysis |
| `POST /v1/cv/import` | `resumeText` | The CV split into the parts of the CV builder, in English |
| `POST /v1/cv/wording` | `part`, `title`, `place`, `notes`, `avoid`, or `cv` for the summary | English CV lines for what the person wrote |
| `POST /v1/jobs` | `title`, `profession`, `city`, `skills`, `experienceYears` | Real jobs with their match |
| `POST /v1/interview` | `jobTitle`, `company`, `jobDescription`, `cvSummary`, `skills`, `missingSkills`, `requiredExperienceYears`, `askedBefore`, `language` | A one-time pass to a Gemini Live voice call, and its questions |
| `POST /v1/interview/report` | `lines` (`isUser`, `text`) and the same fields as above | A score and a stronger answer for each question |

All `POST` requests need `Authorization: Bearer <Firebase ID token>`.
Errors look like `{ "error": "daily_limit" }`.

## How the match is calculated

- Job title: 40 points for the same profession, 20 for a related one.
- Skills: 60 points, by the share of the post's skills that the candidate has.
- Experience: 10 points off for every missing year, up to 50.
- `matchPercentage` is `null` when the post or the AI gives nothing to compare.

`title` is the job to search for, in any language. `profession` is the title from the CV; the
match uses it, so searching for another profession does not raise the score.

Gemini reads the post and compares the wording. The points are calculated in `src/scoring.ts`.

## First deploy

Needs Node.js 22.18 or newer.

```powershell
npm install
npx wrangler login
npx wrangler d1 create jobmatch-db --binding DB --update-config
npx wrangler d1 migrations apply jobmatch-db --remote
npx wrangler secret put GEMINI_API_KEY
npx wrangler secret put JSEARCH_API_KEY
npm run deploy
```

After that, `npm run deploy` is enough. Run `npm test` and `npm run check` before it.

## Privacy

The CV text, uploaded or typed in the CV builder, is sent to Gemini and is never stored or logged. The database keeps job posts,
comparison results without a user id, and the number of requests per user for a week.

The interview questions are written from the job post, and the app sends the last ones back in
`askedBefore` so that they are not repeated.

In a practice interview the app sends the voice straight to Gemini, with a pass that works once.
The sound does not go through this server and is not stored here. The written words come here
once, for the report, and are not stored or logged.
