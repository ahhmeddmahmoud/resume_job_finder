@echo off
rem Runs JobMatch. The API keys are on the server, so the app needs none.
cd /d "%~dp0"
flutter run %*
