@echo off
setlocal
where flutter >nul 2>&1
if errorlevel 1 (
  echo Flutter SDK پيدا نشد. Flutter را نصب و به PATH اضافه کنيد.
  pause
  exit /b 1
)
if not exist android (
  flutter create --platforms=android,ios --org com.babylifeshiraz .
  if errorlevel 1 exit /b 1
)
flutter pub get
if errorlevel 1 exit /b 1
dart run flutter_launcher_icons
if errorlevel 1 exit /b 1
dart run flutter_native_splash:create
if errorlevel 1 exit /b 1
flutter analyze
if errorlevel 1 exit /b 1
flutter build apk --release
if errorlevel 1 exit /b 1
flutter build appbundle --release
if errorlevel 1 exit /b 1
echo.
echo APK: build\app\outputs\flutter-apk\app-release.apk
echo AAB: build\app\outputs\bundle\release\app-release.aab
pause
