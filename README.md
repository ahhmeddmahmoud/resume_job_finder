# Flutter Mini and Final Projects

This repository contains two Flutter projects: a small starter app and JobMatch, a resume and job-matching app.

## Projects

| Project | Folder | Description | Guide |
| --- | --- | --- | --- |
| Mini Project — Todo App | `mini_project/todo_app` | A simple counter app based on Flutter's starter template. | [Open the Mini Project README](mini_project/todo_app/README.md) |
| Final Project — JobMatch | `final_project/resume_job_finder` | Analyze a PDF resume, find matching jobs, save opportunities, and track applications. | [Open the JobMatch README](final_project/resume_job_finder/README.md) |

> The Mini Project currently contains Flutter's counter sample. It does not yet include task-list features.

## Getting Started

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install), then choose a project and run it from its folder.

### Mini Project

```bash
cd mini_project/todo_app
flutter pub get
flutter run
```

### Final Project

```bash
cd final_project/resume_job_finder
flutter pub get
flutter run
```

JobMatch uses Firebase for authentication and user data. Gemini resume analysis and live job search through JSearch require API keys. See the [JobMatch README](final_project/resume_job_finder/README.md) for setup details.

## Repository Structure

```text
.
├── mini_project/
│   └── todo_app/
│       ├── lib/
│       └── README.md
└── final_project/
    └── resume_job_finder/
        ├── lib/
        ├── screenshots/
        └── README.md
```

Each project has its own dependencies and setup instructions. Open its README for features, configuration, and platform notes.
