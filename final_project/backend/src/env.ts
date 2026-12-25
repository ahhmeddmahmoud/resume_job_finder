export interface Env {
  DB: D1Database;
  GEMINI_API_KEY: string;
  JSEARCH_API_KEY: string;
  FIREBASE_PROJECT_ID: string;
  ANALYSES_PER_DAY: string;
  JOB_SEARCHES_PER_DAY: string;
  INTERVIEWS_PER_DAY: string;
  CV_REQUESTS_PER_DAY: string;
}

/** An error whose code is safe to show to the app. */
export class ApiError extends Error {
  readonly status: number;
  readonly code: string;

  constructor(status: number, code: string) {
    super(code);
    this.status = status;
    this.code = code;
  }
}
