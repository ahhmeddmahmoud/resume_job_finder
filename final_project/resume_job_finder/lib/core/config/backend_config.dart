/// Address of the JobMatch server (see `final_project/backend`).
///
/// The Gemini and JSearch keys live on that server, never in the app.
const String backendUrl = String.fromEnvironment(
  'BACKEND_URL',
  defaultValue: 'https://jobmatch-backend.jobmatch-team.workers.dev',
);
