# Random Team Generator — Android

Flutter source for the Android app. The Android application ID is `team.generator`.

## Features

- Generate balanced random teams by number of teams or people per team.
- Put a full stop after a name to distribute that marked group evenly. Four marked people across three teams are divided 2, 1, 1.
- Copy or share results through Android's share sheet.
- Save, rename, reopen, reuse, and delete team sets locally on the device.
- About Us, Privacy Policy, and Terms & Conditions are available in the app without internet.
- No account, ads, analytics, tracking SDK, or Android internet permission in the release app.

## Build and test

Install Flutter and an Android SDK with API 36, then run:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

The user supplied the splash artwork and logo in `assets/`. On Android 12 and newer, Android first shows the system splash with the logo; the full supplied artwork then appears briefly in Flutter.

## Play release

The app targets API 36. A release upload requires a private upload keystore and a signed Android App Bundle. Do not commit a keystore or passwords. Set `UPLOAD_STORE_FILE`, `UPLOAD_STORE_PASSWORD`, `UPLOAD_KEY_ALIAS`, and `UPLOAD_KEY_PASSWORD` in your local environment, then run `flutter build appbundle --release`. If those variables are absent, the bundle is unsigned and cannot be uploaded to Play.

The public privacy-policy URL is [this repository's README](https://github.com/itsashishpandey/random-team-generator/blob/main/README.md). It must remain public and show the Privacy Policy before it is entered in Play Console. Complete the Play Console Data safety and App content declarations to match the final app. The app's About page links to the policy, and the full text is available offline in the app.

No Play submission or approval is guaranteed by source code alone. Check the final signed bundle, store listing, screenshots, and declarations before submitting.
