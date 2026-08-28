@echo off
flutter create --platforms=android,ios --org com.babylifeshiraz .
if errorlevel 1 exit /b 1
flutter pub get
if errorlevel 1 exit /b 1
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter analyze
pause
