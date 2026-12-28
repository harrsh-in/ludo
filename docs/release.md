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

- [ ] Make the key and answer its questions:

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -storetype JKS -keysize 2048 -validity 10000 -alias upload
```

- [ ] Save the file and its password in a password manager. Never put them in git.
- [ ] Create `android/key.properties`. Git already ignores it. Use the full path of the key, not `~`:

```properties
storePassword=<password>
keyPassword=<password>
keyAlias=upload
storeFile=/Users/<name>/upload-keystore.jks
```

`android/app/build.gradle.kts` reads it. A computer without the file builds with the debug key. Google signs the final app with its own key (Play App Signing). If the upload key is lost, ask for a reset in Play Console.

### Privacy policy and Play Console

- [x] Write the privacy policy: `web/public/privacy.html`.
- [ ] Deploy it ([api-release.md](api-release.md)) and open <https://ludo.harrsh.com/privacy>.
- [ ] Create the app, then fill every form on the App content page and the store listing, from [store/listing.md](store/listing.md).
- [ ] A personal developer account made after 13 November 2023 needs a closed test first: 12 testers or more, for 14 days in a row.

## 2. Every release

- [ ] All work is committed, and `git status` is clean.
- [ ] Raise `version` in `pubspec.yaml`. The number after `+` must be higher than in every earlier upload.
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
- [ ] Upload the bundle to Internal testing, try it on a real phone, then move it to Production.

## Sources

- [Sign and build, Flutter](https://docs.flutter.dev/deployment/android)
- [Obfuscate, Flutter](https://docs.flutter.dev/deployment/obfuscate)
- [Closed test for new accounts, Google](https://support.google.com/googleplay/android-developer/answer/14151465)
- [Play App Signing, Google](https://support.google.com/googleplay/android-developer/answer/9842756)
