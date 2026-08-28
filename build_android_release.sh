#!/usr/bin/env bash
set -euo pipefail
command -v flutter >/dev/null || { echo 'Flutter SDK not found in PATH'; exit 1; }
if [ ! -d android ]; then
  flutter create --platforms=android,ios --org com.babylifeshiraz .
fi
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter analyze
flutter build apk --release
flutter build appbundle --release
printf '\nAPK: build/app/outputs/flutter-apk/app-release.apk\n'
printf 'AAB: build/app/outputs/bundle/release/app-release.aab\n'
