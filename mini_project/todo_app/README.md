# Todo App

A simple task manager built with Flutter. Add tasks, mark them complete, and keep your list between app launches.

> Package: `todo_app` · Version: `1.0.0+1`

## Features

- Add tasks with a title and optional notes.
- Edit or delete a task; undo a deletion from the confirmation message.
- Mark tasks complete and review active or completed tasks with filters.
- See task counts and completion progress.
- Clear completed tasks.
- Search task titles and notes alongside the selected task filter.
- Switch between Arabic and English, with the layout direction adapting to the language.
- Switch between light and dark appearance.
- Save the task list on the device with SharedPreferences.
- Save language and appearance preferences on the device.
- Manage UI state with Cubit from `flutter_bloc`.

## Built with

- Flutter and Dart
- `flutter_bloc` for state management
- `shared_preferences` for local persistence

## Run the app

From this directory, install dependencies and start the app:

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
├── main.dart                   App setup and dependency wiring
└── todo/
    ├── data/                   Local task repository
    ├── logic/                  Cubit and UI state
    ├── models/                 Task model and JSON mapping
    ├── presentation/           Task list and editor UI
    └── settings/               Saved language and appearance preferences
test/
└── widget_test.dart
```

Tasks are stored locally on the current device. They are not synced to an account or across devices.
