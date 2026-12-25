# JobMatch — Resume and Job Matching App

JobMatch helps job seekers prepare for applications. Upload a PDF resume to review its skills, find relevant jobs, practise the interview by voice, build a CV for applicant tracking systems (ATS), and keep track of applications.

> DEPI graduation project · Package: `resume_job_finder` · Version: `1.0.0+1`

## Contents

- [Overview](#overview)
- [App Screenshots](#app-screenshots)
- [Features](#features)
- [User Flow](#user-flow)
- [Technology Stack](#technology-stack)
- [Project Structure](#project-structure)
- [Requirements](#requirements)
- [Setup and Run](#setup-and-run)
- [Firebase Setup](#firebase-setup)
- [Android Release Signing](#android-release-signing)
- [Service API Keys](#service-api-keys)
- [Resume Processing and Privacy](#resume-processing-and-privacy)
- [Data Sources and Limitations](#data-sources-and-limitations)
- [Tests](#tests)
- [Supported Platforms](#supported-platforms)

## Overview

The app supports Arabic and English, with light and dark themes. Job suggestions are based on the resume and the user's career preferences.

## App Screenshots

Screenshots from the app:

<table>
  <tr>
    <td align="center"><img src="screenshots/Sign%20In.jpeg" alt="Sign-in screen" width="230"><br>Sign in</td>
    <td align="center"><img src="screenshots/Home%20Screen.jpeg" alt="Home dashboard" width="230"><br>Home</td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/Upload%20Cv.jpeg" alt="Resume upload screen" width="230"><br>Resume upload</td>
    <td align="center"><img src="screenshots/Cv%20Analysis.jpeg" alt="Resume analysis screen" width="230"><br>Resume analysis</td>
  </tr>
  <tr>
    <td align="center"><img src="screenshots/Job.jpeg" alt="Matching jobs screen" width="230"><br>Matching jobs</td>
    <td align="center"><img src="screenshots/Profile.jpeg" alt="User profile screen" width="230"><br>Profile</td>
  </tr>
</table>

## Features

### Account and onboarding

- Create an account with email and password, or sign in with Google.
- Request a password reset email.
- View introductory onboarding screens.
- Choose any field (accounting, teaching, healthcare, engineering, software and more), an optional job title, experience level and years, preferred work type, and city.
- Edit profile details and add or remove a locally stored profile photo.

### Resume analysis

- Pick a PDF resume from the device (up to 10 MB).
- Extract text locally from text-based PDF files.
- Analyze skills, a suitable job title, and estimated experience.
- Review the overall match score, matched and missing skills, strengths, and recommended jobs.
- Analyze resumes from any field through the JobMatch server, and explain the problem clearly when the service is unavailable.
- Save and manage the user's latest analysis.

### Job search and applications

- Search for real jobs through the JobMatch server using the resume, the wanted job title, and location.
- Rank results by their match with the resume.
- View job details and open an external application link when one is available.
- Save jobs and remove them from the saved list.
- Record job applications in the app and track statuses such as Applied, Under Review, Interview, Accepted, and Rejected.

### Interview practice

- Hold a live voice interview with an AI interviewer, in Egyptian Arabic or English.
- Get questions written from the job post and the resume, different from the last ones.
- See a score for each answer, what to practise, and a stronger way to say it.
- Read what was said during the call.

### CV builder

- Start from an existing PDF or from scratch, and write in Arabic or English.
- Ask the AI for English wording. It uses only what the user wrote and leaves `[number]` where a detail is missing.
- Choose one of three single-column templates with standard headings and real text, made for ATS.
- Add project links, see what is left to fix, and download the CV as a PDF.

### Settings and interface

- Arabic and English localization.
- Light and dark themes.
- Privacy and security settings, including account deletion.
- Local persistence for selected preferences and interface settings.

## User Flow

1. Open the app and complete onboarding.
2. Create an account or sign in.
3. Set career preferences.
4. Select a PDF resume.
5. Review the analysis and matching jobs.
6. Open a job, save it, or follow its application link.
7. Practise the interview for a job by voice and read the report.
8. Build a CV and download it as a PDF.
9. Track recorded applications in the Applications tab.

## Technology Stack

| Area | Technology |
| --- | --- |
| App framework | Flutter and Dart |
| State management | Flutter BLoC / Cubit |
| Navigation | GoRouter |
| Dependency injection | GetIt |
| Authentication | Firebase Authentication and Google Sign-In |
| User and application data | Cloud Firestore |
| Local preferences | SharedPreferences |
| PDF processing | Syncfusion Flutter PDF and File Picker |
| Backend | Cloudflare Worker in [`../backend`](../backend/README.md) |
| Resume analysis | Google Gemini API, called by the backend |
| Job search | JSearch API through RapidAPI, called by the backend |
| Voice interview | Gemini Live API over WebSocket, `record`, and `flutter_pcm_sound` |
| External links | url_launcher |
| Localization and UI | Shared Arabic/English AppStrings, Google Fonts, and Shimmer |

## Project Structure

```text
lib/
├── core/
│   ├── config/             Service configuration
│   ├── di/                 GetIt dependency registration
│   ├── localization/       Localization helpers
│   ├── network/            JobMatch server client
│   ├── routing/            GoRouter routes
│   ├── settings/           Language and theme settings
│   ├── storage/            Local storage
│   ├── theme/              App colors and themes
│   └── widgets/            Shared UI components
├── features/
│   ├── applications/       Job application tracker
│   ├── auth/               Sign-up, sign-in, and password reset
│   ├── career_preferences/ Career preferences
│   ├── cv_builder/         CV parts, templates, and PDF export
│   ├── home/               User dashboard
│   ├── interview/          Voice interview and its report
│   ├── jobs/               Search, details, and saved jobs
│   ├── onboarding/         Introductory screens
│   ├── profile/            User profile
│   ├── profile_photo/      Local profile photo
│   ├── resume_matching/   Resume upload, management, analysis, and results
│   ├── settings/           Settings and privacy
│   └── splash/             Startup and entry routing
├── firebase_options.dart   Generated Firebase configuration
└── main.dart               App initialization and state providers
assets/                     Icons and visual assets
screenshots/                App screenshots
android/                    Android configuration
ios/                        iOS configuration
test/                       Project tests
```

Feature code is grouped by purpose: `presentation` contains the screens, `cubit` manages state, and `data` handles repositories. Models and services sit alongside them where needed.

## Requirements

- Flutter SDK `>=3.47.0` with Dart `>=3.4.0 <4.0.0`.
- Android Studio or Visual Studio Code with the Flutter and Dart extensions.
- An Android device or emulator.
- A Firebase project configured for Android.
- A running JobMatch server. The app uses the team's server by default and needs no API keys.

## Setup and Run

From the repository root, install dependencies and start the app:

```powershell
cd final_project/resume_job_finder
flutter pub get
flutter run
```

The app talks to the server set in `lib/core/config/backend_config.dart`. To use another one:

```powershell
flutter run --dart-define=BACKEND_URL=https://your-worker.workers.dev
```

## Firebase Setup

Firebase initializes when the app starts. The checked-in `lib/firebase_options.dart` is configured for **Android only**. Set up Firebase as follows:

1. Create a Firebase project and add an Android app with the package ID `com.example.resume_job_finder`, or update the app ID to match your project.
2. Enable Email/Password in Firebase Authentication. Configure Google Sign-In if you want to use it.
3. Create a Cloud Firestore database and deploy the included user-scoped rules from this project directory:

   ```powershell
   firebase use YOUR_FIREBASE_PROJECT_ID
   firebase deploy --only firestore:rules
   ```
4. Install and run the FlutterFire CLI to generate platform configuration:

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

5. Fetch packages and run the app on Android.

For a new Firebase project, make sure the Android configuration and Google services file match the application ID. Generate platform settings before running on iOS.

## Android Release Signing

Release builds use the Android upload key configured in `android/key.properties`. Create the file locally with these entries; keep the real passwords and keystore out of version control:

```properties
storePassword=<keystore password>
keyPassword=<key password>
keyAlias=<key alias>
storeFile=upload-keystore.jks
```

Place the keystore at `android/upload-keystore.jks` or set `storeFile` to another path relative to the `android` directory. Both `key.properties` and keystore files are ignored by Git. Configure this file before creating a release build.

## Service API Keys

The Gemini and JSearch keys are stored as secrets on the server, never in the app or in Git. See the [backend README](../backend/README.md) for how to set them and deploy.

The server accepts requests only from signed-in users of the Firebase project, and limits how many analyses, searches, interviews, and CV requests each user can make per day.

## Resume Processing and Privacy

- The app extracts text from the selected PDF on the device. Scanned PDFs are not supported because the app does not run OCR.
- The **extracted text** is sent to the JobMatch server, which passes it to the Gemini API and does not store it.
- The PDF itself is not uploaded to Firestore. The app stores the analysis, filename, preferences, saved jobs, and application records under the user's account.
- Profile photos are stored locally on the device.
- In a practice interview, the voice goes from the phone straight to Google Gemini, with a pass from the server that works once. The recording is not saved. The written words go through the server once, for the report, and are not stored there. The report is shown once and is not saved.
- A CV made in the CV builder is stored only on the phone and is removed on sign-out. The text that the user asks the AI to word goes through the server to Gemini.
- On the free tier of the Gemini API, Google may use this data to improve its products.

## Data Sources and Limitations

- Resume analysis and job listings require an internet connection and available Gemini and JSearch services.
- The job match is an estimate: Gemini reads the job post, and the server calculates the points as described in the backend README. A job is shown without a percentage when there is nothing to compare.
- The app opens an external application link when one is available. Application statuses are recorded in the app and are not synced with employers.
- Interview scores are an AI estimate for practice. The CV templates follow common ATS advice, but no template can guarantee that every system reads a CV correctly.
- Account deletion is available in Settings. Check the Firestore rules and deletion behavior when configuring your own Firebase project.

## Tests

Run the existing test suite with:

```powershell
flutter test
```

## Supported Platforms

The app runs on Android. The repository also has an iOS folder, but Firebase is configured for Android only; configure it separately before running on iOS.
