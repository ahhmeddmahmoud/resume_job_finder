@echo off
rem Runs JobMatch with the keys saved in keys.secrets.json (never pushed to Git).
cd /d "%~dp0"
flutter run --dart-define-from-file=keys.secrets.json %*
