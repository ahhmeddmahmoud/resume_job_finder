# Flutter Mini and Final Projects

This repository contains two Flutter projects: a local task manager and JobMatch, a resume and job-matching app.

## Projects

| Project | Folder | Description | Guide |
| --- | --- | --- | --- |
| Mini Project — Todo App | `mini_project/todo_app` | Create, edit, complete, and filter tasks, with local persistence. | [Open the Mini Project README](mini_project/todo_app/README.md) |
| Final Project — JobMatch | `final_project/resume_job_finder` | Analyze a PDF resume, find matching jobs, save opportunities, and track applications. | [Open the JobMatch README](final_project/resume_job_finder/README.md) |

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

JobMatch uses Firebase for authentication and user data. Resume analysis and job search run on a small server in [`final_project/backend`](final_project/backend/README.md), which holds the API keys. See the [JobMatch README](final_project/resume_job_finder/README.md) for setup details.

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
