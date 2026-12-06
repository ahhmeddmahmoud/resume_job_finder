# JobMatch — Resume and Job Matching App

JobMatch is a Flutter app that helps job seekers analyze their resumes, identify skills and skill gaps, find relevant opportunities, and track job applications.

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
- [Service API Keys](#service-api-keys)
- [Resume Processing and Privacy](#resume-processing-and-privacy)
- [Data Sources and Limitations](#data-sources-and-limitations)
- [Tests](#tests)
- [Supported Platforms](#supported-platforms)

## Overview

JobMatch combines a resume with a user's career preferences to produce a readable analysis and a ranked list of matching jobs. Users can save jobs, record applications, and revisit their latest resume analysis and account settings.

The interface supports Arabic and English, adapts its text direction to the selected language, and offers light and dark themes.

## App Screenshots

The screenshots below show the app's current interface. Add more screenshots to the `screenshots/` directory and link them here as needed.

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

**Before publishing:** The home, profile, and resume-analysis screenshots display the user's name and/or resume filename. Replace them with redacted versions before making the repository public.

## Features

### Account and onboarding

- Create an account with email and password, or sign in with Google.
- Request a password reset email.
- View introductory onboarding screens.
- Set career track, experience level and years, preferred work type, and city.
- Edit profile details and add or remove a locally stored profile photo.

### Resume analysis

- Pick a PDF resume from the device (up to 10 MB).
- Extract text locally from text-based PDF files.
- Analyze skills, a suitable job title, and estimated experience.
- Review the overall match score, matched and missing skills, strengths, and recommended jobs.
- Use Gemini when an API key is provided; automatically fall back to the local analyzer if the key is missing or Gemini is unavailable.
- Save and manage the user's latest analysis.

### Job search and applications

- Search for jobs through JSearch (RapidAPI) using the resume, career track, and location.
- Rank results by their match with the resume.
- View job details and open an external application link when one is available.
- Save jobs and remove them from the saved list.
- Record job applications in the app and track statuses such as Applied, Under Review, Interview, Accepted, and Rejected.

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
7. Track recorded applications in the Applications tab.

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
| AI analysis | Google Gemini API with a local fallback analyzer |
| Job search | JSearch API through RapidAPI |
| External links | url_launcher |
| Localization and UI | Flutter gen-l10n, Google Fonts, and Shimmer |

## Project Structure

```text
lib/
├── core/
│   ├── config/             Service configuration
│   ├── di/                 GetIt dependency registration
│   ├── localization/       Localization helpers
│   ├── routing/            GoRouter routes
│   ├── settings/           Language and theme settings
│   ├── storage/            Local storage
│   ├── theme/              App colors and themes
│   └── widgets/            Shared UI components
├── features/
│   ├── applications/       Job application tracker
│   ├── auth/               Sign-up, sign-in, and password reset
│   ├── career_preferences/ Career preferences
│   ├── home/               User dashboard
│   ├── jobs/               Search, details, and saved jobs
│   ├── onboarding/         Introductory screens
│   ├── profile/            User profile
│   ├── profile_photo/      Local profile photo
│   ├── resume_matching/   Resume upload, management, analysis, and results
│   ├── settings/           Settings and privacy
│   └── splash/             Startup and entry routing
├── l10n/                   Arabic and English localization files
├── firebase_options.dart   Generated Firebase configuration
└── main.dart               App initialization and state providers
assets/                     Icons and visual assets
screenshots/                App screenshots
android/                    Android configuration
ios/                        iOS configuration
test/                       Project tests
```

Most features follow a layered structure with `presentation` for UI, `cubit` for state management, `data` for repositories, and `models` or `services` where needed.

## Requirements

- Flutter SDK with Dart `>=3.4.0 <4.0.0`.
- Android Studio or Visual Studio Code with the Flutter and Dart extensions.
- An Android device or emulator.
- A Firebase project configured for Android.
- Gemini and JSearch API keys to enable the live services. Local resume analysis and sample job recommendations can run without these keys.

## Setup and Run

From the repository root:

```powershell
cd final_project/resume_job_finder
flutter pub get
flutter run
```

To enable Gemini analysis and live job search, pass the API keys at run time:

```powershell
flutter run --dart-define=GEMINI_API_KEY=YOUR_GEMINI_API_KEY --dart-define=JSEARCH_API_KEY=YOUR_RAPIDAPI_KEY
```

You can optionally set the JSearch host:

```powershell
flutter run --dart-define=JSEARCH_API_KEY=YOUR_RAPIDAPI_KEY --dart-define=JSEARCH_HOST=jsearch.p.rapidapi.com
```

These values are read in `lib/core/config/gemini_config.dart` and `lib/core/config/jsearch_config.dart`. Do not commit real API keys, signing files, or secret files to Git.

## Firebase Setup

The app initializes Firebase on startup. The checked-in `lib/firebase_options.dart` is currently configured for **Android only**. To configure your Firebase project:

1. Create a Firebase project and add an Android app with the package ID `com.example.resume_job_finder`, or update the app ID to match your project.
2. Enable Email/Password in Firebase Authentication. Configure Google Sign-In if you want to use it.
3. Create a Cloud Firestore database and set rules so each user can access only their own data.
4. Install and run the FlutterFire CLI to generate platform configuration:

   ```powershell
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

5. Fetch packages and run the app on Android.

For a new Firebase project, make sure the Android configuration and Google services file match the application ID and Firebase project. Generate the required platform configuration before running on iOS, web, or desktop.

## Service API Keys

### Gemini

- Variable: `GEMINI_API_KEY`.
- Used to analyze the extracted resume text and produce the analysis.
- The app tries the configured Gemini model fallback chain in `gemini_config.dart`, then uses the local analyzer if Gemini requests fail.

### JSearch through RapidAPI

- Variable: `JSEARCH_API_KEY`.
- Default host: `jsearch.p.rapidapi.com`; override it with `JSEARCH_HOST`.
- If the key is missing or the request fails, the app uses job recommendations from the resume analysis.

> Values passed with `--dart-define` are included in the built client and can be extracted. Use this approach for development and testing; for production, route sensitive requests through a server with appropriate usage controls.

## Resume Processing and Privacy

- The selected PDF is processed locally to extract text. The file must contain extractable text; scanned image PDFs are not OCR-processed.
- When Gemini is configured, the **extracted text** is sent to the Gemini API for analysis. With the local analyzer, analysis runs on the device.
- The current save flow does not upload the PDF itself to Firestore. It stores the analysis result, filename, and preferences under the user's account, along with saved jobs and application records.
- Profile photos are stored locally on the device.
- Review the privacy policies of external services before processing real resumes, and only use resumes you are authorized to process.

## Data Sources and Limitations

- Live jobs depend on JSearch availability, a valid API key, and an internet connection.
- Without JSearch, the app shows sample job templates generated by the analyzer; these are not verified active vacancies.
- Gemini analysis depends on the model response. The local analyzer uses keyword matching and fixed scoring rules. Match scores are guidance, not a guarantee of employment.
- Applications open an external link when one is available. The tracker records applications in the app; statuses are not synchronized with employers.
- The app includes an account deletion screen. Review the deletion behavior and your Firestore rules to ensure user data is deleted according to your project's requirements.

## Tests

Run the existing test suite with:

```powershell
flutter test
```

## Supported Platforms

The project includes the standard Flutter directories for Android, iOS, web, Windows, macOS, and Linux. However, the generated Firebase configuration currently supports Android only. Configure Firebase for each additional platform and review the platform requirements of the app's dependencies before running or publishing there.
