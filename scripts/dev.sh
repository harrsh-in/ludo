#!/usr/bin/env bash
# Runs the Flutter app as a release build, because debug builds lag. Release has no hot reload.
# Pass --hot as the first argument for a debug build with hot reload.
# The app uses the API on this computer. Start it with `cd api && pnpm dev`. A build without API_URL, such as the bundle for Google Play, uses the real server (mobile/lib/core/api_url.dart).
# More than one phone connected: set ANDROID_SERIAL=<serial>.
set -u

mode=--release
if [ "${1:-}" = "--hot" ]; then
  mode=--debug
  shift
fi

cd "$(dirname "$0")/../mobile" || exit
adb="$(command -v adb || echo "${ANDROID_HOME:-$HOME/Library/Android/sdk}/platform-tools/adb")"
# Makes localhost on the phone lead to this computer, until the phone is disconnected.
"$adb" reverse tcp:8000 tcp:8000 >/dev/null || echo "The phone cannot reach the local API."
flutter run "$mode" --dart-define=API_URL=http://localhost:8000 "$@"
