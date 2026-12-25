# JobMatch

JobMatch reads a PDF resume, shows its strong and weak points, and finds matching jobs with a match percentage for each one. It is a Flutter app in Arabic and English, with light and dark themes.

<p>
  <img src="final_project/resume_job_finder/screenshots/Home%20Screen.jpeg" alt="Home screen with the CV strength and the closest jobs" width="200">
  <img src="final_project/resume_job_finder/screenshots/Cv%20Analysis.jpeg" alt="CV analysis with scores for experience, skills and clarity" width="200">
  <img src="final_project/resume_job_finder/screenshots/Job.jpeg" alt="Matching jobs sorted by match percentage" width="200">
  <img src="final_project/resume_job_finder/screenshots/Profile.jpeg" alt="Profile screen" width="200">
</p>

## Repository

| Folder | What is in it |
| --- | --- |
| [`final_project/resume_job_finder`](final_project/resume_job_finder/README.md) | The Flutter app: features, setup and platform notes |
| [`final_project/backend`](final_project/backend/README.md) | The server that runs the resume analysis and the job search, and keeps the API keys |

## Run the App

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then:

```bash
cd final_project/resume_job_finder
flutter pub get
flutter run
```

The app uses Firebase for sign-in and user data. See the [app README](final_project/resume_job_finder/README.md) for the full setup.
