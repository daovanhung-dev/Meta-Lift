#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
cp -a lib assets pubspec.yaml pubspec.lock .env "$stage/"
mkdir -p "$stage/android" "$stage/docs/design_screen"
cp -a android/{app,gradle,gradlew,gradlew.bat,gradle.properties,settings.gradle.kts,build.gradle.kts,local.properties} "$stage/android/"
cp -a docs/design_screen/stitch_meta_life "$stage/docs/design_screen/"
sed -i '/^  integration_test:$/,+1d' "$stage/pubspec.yaml"
cd "$stage"
flutter pub get --offline
flutter build apk --release --no-pub
cd - >/dev/null
mkdir -p build/demo
cp "$stage/build/app/outputs/flutter-apk/app-release.apk" build/demo/metalift.apk
sha256sum build/demo/metalift.apk
