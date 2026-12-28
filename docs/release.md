# Release on Google Play

Do part 1 once. Do part 2 for every release. Run commands from `mobile/` unless a step says otherwise.

## Facts

| Thing          | Value                                                        |
| -------------- | ------------------------------------------------------------ |
| Application id | `com.harrsh.ludo` (can never change after the first upload) |
| Version        | `version` in `mobile/pubspec.yaml`, as `name+number`         |
| Bundle         | `mobile/build/app/outputs/bundle/release/app-release.aab`    |
| Dart symbols   | `mobile/build/app/outputs/symbols`                           |

## 1. Once, before the first release

### App icon and store images

- [x] Our own icon: the `ic_launcher_*.png` layers in `android/app/src/main/res/mipmap-*/`, written by `tool/store_images_test.dart`, and the themed icon `drawable/ic_launcher_monochrome.xml`.
- [x] Play Store text and images: [store/listing.md](store/listing.md). After a change of the look, write the images again.

### Upload key

The key is the one of the Nudge app (user choice). Its file and password are in a password manager, never in git.

- [x] Copy `android/key.properties` from `../nudge/mobile/`. Git already ignores it. A new computer also needs the key file that `storeFile` in it names.

`android/app/build.gradle.kts` reads it. A computer without the file builds with the debug key. Google signs the final app with its own key (Play App Signing). If the upload key is lost, ask for a reset in Play Console.

### Privacy policy and Play Console

- [x] Write the privacy policy: `web/public/privacy.html`.
- [x] Deploy it ([api-release.md](api-release.md)) and open <https://ludo.harrsh.com/privacy>.
- [ ] Create the app, then fill every form on the App content page and the store listing, from [store/listing.md](store/listing.md).
- [ ] A personal developer account made after 13 November 2023 needs a closed test first: 12 testers or more, for 14 days in a row.

### Online play and Play Games

Once, before the first release with online play. Do them in this order.

- [ ] Release the server ([api-release.md](api-release.md)), with `PLAY_GAMES_CLIENT_ID` and `PLAY_GAMES_CLIENT_SECRET` in Infisical `prod`.
- [ ] Copy the SHA-1 and SHA-256 of the **app signing key** (not the upload key): **Test and release > Setup > App signing**, or **Protected with Play > Play Store distribution > Manage Play app signing**, as Google's pages name both.
- [ ] Play Games Services > Configuration > Credentials: add an Android credential for `com.harrsh.ludo` with that SHA-1, anti-piracy on. The one with the upload key stays, anti-piracy off.
- [ ] Add that SHA-256 to `web/public/.well-known/assetlinks.json`, next to the upload key's, and deploy the web pages.
- [ ] Google Cloud project `harrsh-ludo`: publish the OAuth consent screen. Its scopes include `games` and `games_lite`, which need no verification. If it shows a verification warning, check which other scope asks for it.
- [ ] **Grow users > Play Games Services > Setup and management > Publishing**: publish. It needs the name, description, category and graphics filled. Do it at least 2 hours before the app release goes live.
- [ ] **Manage account > Account details > About you**: declare the trader status.
- [ ] Deploy the privacy and delete-profile pages, then fill the forms of [store/listing.md](store/listing.md).

## 2. Every release

- [ ] All work is committed, and `git status` is clean.
- [ ] Raise `version` in `pubspec.yaml`. The number after `+` must be higher than in every earlier upload.
- [ ] Write the release notes in a new file, `docs/store/release-notes/<version>.md`, with the same layout as the one before. Take the commit from the file of the last published version and look at what changed since. Say only what is new for the player. The first release has no earlier commit.

```bash
git log --oneline <commit>..HEAD
git diff <commit> -- lib
```

- [ ] From the root: `bash scripts/check.sh`. Every step must pass.
- [ ] From the root, with a phone connected: `bash scripts/dev.sh`, and try the app.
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
- [Closed test for new accounts, Google](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Play App Signing, Google](https://support.google.com/googleplay/android-developer/answer/9842756)
