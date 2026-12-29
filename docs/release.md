# Release on Google Play

The app is live. Run commands from `mobile/` unless a step says otherwise.

## Facts

| Thing          | Value                                                        |
| -------------- | ------------------------------------------------------------ |
| Application id | `com.harrsh.ludo` (can never change)                         |
| Version        | `version` in `mobile/pubspec.yaml`, as `name+number`         |
| Bundle         | `mobile/build/app/outputs/bundle/release/app-release.aab`    |
| Dart symbols   | `mobile/build/app/outputs/symbols`                           |

## What is set up

Done once, and needed again only if it is lost or changes.

- **Icon and store images:** our own. `tool/store_images_test.dart` writes the `ic_launcher_*.png` layers in `android/app/src/main/res/mipmap-*/` and the Play Store images, and the themed icon is `drawable/ic_launcher_monochrome.xml`. After a change of the look, write them again. The text of the page is in [store/listing.md](store/listing.md).
- **Upload key:** the one of the Nudge app (user choice). Its file and password are in a password manager, never in git. A new computer needs `android/key.properties`, copied from `../nudge/mobile/`, and the key file that `storeFile` in it names. Without them `android/app/build.gradle.kts` builds with the debug key. Google signs the final app with its own key (Play App Signing). If the upload key is lost, ask for a reset in Play Console.
- **Privacy policy:** `web/public/privacy.html`, at <https://ludo.harrsh.com/privacy>.
- **Play Games Services:** published, with two Android credentials for `com.harrsh.ludo`: the SHA-1 of the upload key with anti-piracy off, and of the app signing key with anti-piracy on. `PLAY_GAMES_CLIENT_ID` and `PLAY_GAMES_CLIENT_SECRET`, of the game server credential, are in Infisical `prod`.
- **Google Cloud project `harrsh-ludo`:** the OAuth consent screen is published. Its scopes include `games` and `games_lite`, which need no verification. If it shows a verification warning, check which other scope asks for it.
- **App links:** `web/public/.well-known/assetlinks.json` holds the SHA-256 of the upload key and of the app signing keys of Google, shown under **Test and release > Setup > App signing**, or **Protected with Play > Play Store distribution > Manage Play app signing**. A new key goes into this file, then deploy the web pages ([api-release.md](api-release.md)).
- **Play Integrity** ([online play](ONLINE.md#proof-of-google-play)): the API is on in `harrsh-ludo`, and Infisical `prod` has the JSON key of a service account with no role as `PLAY_INTEGRITY_SERVICE_ACCOUNT`. Play Console must link this project (**Protected with Play** > Play Integrity API).
  - A new key: Google Cloud Console > **IAM and Admin** > **Service Accounts** > **Keys** > **Add key** > **JSON**, then delete the file once it is in Infisical.
  - Keep every response on (**Protected with Play** > Play Integrity API > **Manage**): the server refuses every proof that lacks recent device activity, device attributes, Play Protect status or app access risk. Profile delete also needs the strong device integrity label (`MEETS_STRONG_INTEGRITY`).
  - A new app signing key (**App signing** page) goes into `api/src/modules/integrity/verdict.ts` and `assetlinks.json`.

Still open:

- [ ] Trader status ([store/listing.md](store/listing.md#the-other-forms)).
- [ ] Before the next server deploy: under **Change responses** of the Play Integrity API, turn on device attributes and `MEETS_STRONG_INTEGRITY`. Without the first, no one can sign up, sign in or delete. Without the second, profile delete is refused on Android 13 and newer.
- [ ] Play Integrity: with the app installed from Google Play, make an online game and delete the profile. Only this shows that the Cloud project is linked.
- [ ] **Policy and programs** > **App content** > **Data safety**: add what Play Integrity collects ([store/listing.md](store/listing.md#data-safety)).

## Every release

- [ ] All work is committed, and `git status` is clean.
- [ ] Raise `version` in `pubspec.yaml`. The number after `+` must be higher than in every earlier upload.
- [ ] Write the release notes in a new file, `docs/store/release-notes/<version>.md`, with the same layout as the one before. Take the commit from the file of the last published version and look at what changed since. Say only what is new for the player.

```bash
git log --oneline <commit>..HEAD
git diff <commit> -- lib
```

- [ ] From the root: `bash scripts/check.sh`. Every step must pass.
- [ ] From the root, with a phone connected: `bash scripts/dev.sh`, and try the app. The live server refuses a sign up from this build: try online play from Internal testing.
- [ ] Build the bundle:

```bash
flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols
```

- [ ] Check who signed it. The owner must be your key, not `CN=Android Debug`:

```bash
keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab
```

- [ ] Copy `build/app/outputs/symbols` to a safe place, in a folder named after the version. The next build overwrites it, and a crash report cannot be read without it.
- [ ] Upload the bundle to Internal testing and add the release notes. Try it on a real phone, then move it to Production.
- [ ] Write the commit the bundle was built from and the date in `docs/store/release-notes/<version>.md`.

## Sources

- [Sign and build, Flutter](https://docs.flutter.dev/deployment/android)
- [Obfuscate, Flutter](https://docs.flutter.dev/deployment/obfuscate)
- [Play App Signing, Google](https://support.google.com/googleplay/android-developer/answer/9842756)
