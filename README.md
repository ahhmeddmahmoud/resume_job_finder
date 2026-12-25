# JobMatch

JobMatch reads a PDF resume, shows its strong and weak points, and finds matching jobs with a match percentage for each one. It is a Flutter app in Arabic and English, with light and dark themes.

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
