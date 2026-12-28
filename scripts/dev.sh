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

cd "$(dirname "$0")/../mobile" || exit
flutter run "$mode" "$@"
