# Todo App

A small Flutter learning project built from the standard counter template. The current app shows a counter and an **Add** button that increases its value.

> Package: `todo_app` · Version: `1.0.0+1`

## What the app does

- Displays the current counter value.
- Increases the value when the floating action button is pressed.
- Updates the screen with Flutter's `setState`.

The counter is kept in memory and resets when the app is restarted. This project does not currently include task lists or task management.

## Built with

- Flutter
- Dart
- Material UI widgets

## Run the app

Make sure Flutter is installed, then run these commands from this directory:

```bash
flutter pub get
flutter run
```

## Run tests

```bash
flutter test
```

## Project structure

```text
lib/
└── main.dart       App entry point and counter screen
test/
└── widget_test.dart
android/            Android runner
ios/                iOS runner
web/                Web runner
windows/            Windows runner
macos/              macOS runner
linux/              Linux runner
```

The platform folders provide Flutter runner projects. Build and run on any platform supported by the installed Flutter SDK.
