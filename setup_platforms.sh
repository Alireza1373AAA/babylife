#!/usr/bin/env bash
set -euo pipefail
flutter create --platforms=android,ios --org com.babylifeshiraz .
flutter pub get
dart run flutter_launcher_icons
dart run flutter_native_splash:create
flutter analyze
printf '\nReady. Run: flutter run\n'
