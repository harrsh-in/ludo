# Ludo mobile app

Flutter app, Android first. Application ID `com.harrsh.ludo`.

Run from the repository root with `pnpm build`, `pnpm test` and `pnpm lint`, or here with `flutter build apk --debug`, `flutter test` and `flutter analyze`.

Strings live in `lib/l10n/app_en.arb` (keys in docs/design/system.md). `flutter pub get`, `flutter test` and builds regenerate `lib/l10n/app_localizations*.dart` from it; commit the generated files with the ARB change.
