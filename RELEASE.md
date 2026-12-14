# Release notes for Daira (com.daira.app)

## Signing

Every release build is signed with the Daira upload key. Keep the keystore and its
passwords: Google Play ties the app to this key, and a lost key means a new listing.

- Keystore file: `android/app/daira.jks`, injected into CI from the `KEYSTORE_B64` secret.
  It is never committed to this repo.
- Key alias, store password, key password: `KEY_ALIAS`, `KEYSTORE_PASSWORD`, `KEY_PASSWORD`
  secrets. The values live in the Instinct secret store, not here.
- Certificate DN: `CN=Daira, OU=Daira, O=Daira, L=Cairo, C=EG`
- Certificate SHA-256: `E8:4B:66:9F:A3:28:BD:E3:18:55:AB:D4:BA:2A:5A:B9:B5:01:BF:A7:C2:A8:A1:BD:E3:F4:11:BD:A5:D0:FA:A1`
  (lowercase, no separators: `e84b669fa328bde31855abd4ba2a5ab9b501bfa7c2a8a1bde3f411bda5d0faa1`)

The workflow refuses to build if any of the four keystore secrets is missing, so a
release build can never come out debug-signed.

## Versioning

- `pubspec.yaml` holds `versionName+versionCode`, e.g. `1.0.0+165`.
- versionCode must increase for every upload to Play, and for every build installed
  over an older one on a phone.
- versionName is the number people see. `1.0.0` is the first store release.

## Building

GitHub Actions, `.github/workflows/release-apk.yml` (workflow_dispatch on any branch).

- Flutter 3.50.2, JDK 17, `flutter build apk --release --target-platform android-arm64`.
- Supabase URL and the publishable key are passed as `--dart-define`s. No service key
  is ever compiled into the app.
- Output: `app-release.apk` as a workflow artifact.

For a Play upload the same build is needed as an `.aab` (`flutter build appbundle`),
which the workflow does not produce yet.

## Platform facts

- minSdk 24 (Android 7.0), targetSdk 36, arm64-v8a only.
- Declared permissions: INTERNET, ACCESS_FINE_LOCATION, ACCESS_COARSE_LOCATION,
  POST_NOTIFICATIONS, VIBRATE, WRITE_EXTERNAL_STORAGE (maxSdk 28), RECORD_AUDIO,
  SYSTEM_ALERT_WINDOW, FOREGROUND_SERVICE, FOREGROUND_SERVICE_SPECIAL_USE,
  MODIFY_AUDIO_SETTINGS.
- RECORD_AUDIO and MODIFY_AUDIO_SETTINGS are for the live voice rooms; SYSTEM_ALERT_WINDOW
  is for the floating room bubble; the voice-note recorder is compiled out of release
  builds (see `voiceNotesInBuild` in `lib/voice_notes.dart`).
