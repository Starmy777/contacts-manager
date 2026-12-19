@echo off
setlocal
cd /d "%~dp0"
echo Checking Contacts Manager. The first run may download packages.
call :check > build-check.txt 2>&1
if errorlevel 1 goto failed
type build-check.txt
echo Your APK is in build\app\outputs\flutter-apk\app-debug.apk
pause
exit /b 0
:failed
type build-check.txt
echo Check the first error in build-check.txt in this folder.
pause
exit /b 1
:check
call flutter --version || exit /b 1
call flutter pub get || exit /b 1
call flutter analyze --no-fatal-infos || exit /b 1
call flutter test --coverage || exit /b 1
call flutter build apk --debug || exit /b 1
exit /b 0
