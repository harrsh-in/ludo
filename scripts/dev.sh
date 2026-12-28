#!/usr/bin/env bash
# Runs the Flutter app as a release build, because debug builds lag. Release has no hot reload.
# Pass --hot as the first argument for a debug build with hot reload.
# More than one phone connected: set ANDROID_SERIAL=<serial>.
set -u

mode=--release
if [ "${1:-}" = "--hot" ]; then
  mode=--debug
  shift
fi

# The phone reaches the API of this computer (cd api && pnpm dev) through adb.
if [ "${1:-}" = "--local-api" ]; then
  shift
  adb reverse tcp:8000 tcp:8000 || exit
  set -- --dart-define=API_ADDRESS=http://127.0.0.1:8000 "$@"
fi

cd "$(dirname "$0")/../mobile" || exit
flutter run "$mode" "$@"
