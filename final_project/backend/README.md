# JobMatch backend

A small Cloudflare Worker between the app and Gemini and JSearch. The API keys stay here,
and searches are shared between users. Firebase still handles accounts and saved data.

| Request | Body | Answer |
|---|---|---|
| `GET /health` | | `{ "ok": true }` |
| `POST /v1/analyze` | `resumeText`, `language`, `field`, `experienceLevel`, `experienceYears` | CV analysis |
| `POST /v1/jobs` | `title`, `profession`, `city`, `skills`, `experienceYears` | Real jobs with their match |

Both `POST` requests need `Authorization: Bearer <Firebase ID token>`.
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

The CV text is sent to Gemini and is never stored or logged. The database keeps job posts,
comparison results without a user id, and the number of requests per user for a week.
