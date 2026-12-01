# nextstep-app

The Next Step Android app for ASHA, ANM, PHC and DH staff: it shows each patient's current step and lets the worker take the next action. It does not capture clinical data. Hybrid Flutter app, installed once from the Play Store.

**Status:** Flutter project created (OPHC-102): Flutter 3.50.1 / Dart 3.14, Android only. Login (OPHC-105) and home with search (OPHC-175) come next.

## Project layout

Folders are added when the first code for them lands, following [Detailed Architecture](https://mdtlabs.atlassian.net/wiki/spaces/OpenPHC/pages/815300609):

* `lib/core/`: auth, API client, remote config, analytics, logging
* `lib/features/<name>/`: worklist, referral, alerts, patient, insights, copilot, ocr. Each holds its screens and its BLoC (`flutter_bloc`)
* `lib/integrations/micro_coaching/`: MicroCoach SDK

The application ID is `org.medtroniclabs.nextstep` (OPHC-186); it cannot change after the first Play upload. Three flavours install side by side: `dev` (`.dev`, "Next Step Dev"), `staging` (`.staging`) and `prod`. Always pass `--flavor`, for example `flutter run --flavor dev`.

## What it does

* Landing page and worklists for the worker's own members (the default view); referred members and CCE alerts appear there.
* Search for any member in the worker's district (name, phone, ABHA or QR slip), read-only, no verification step. ASHAs see only the members mapped to them.
* Referral flow: create a referral with a QR slip, accept or reject, mark arrival.
* Reminders and alerts inbox.

## Decisions that shape the code (from the architecture pages)

* Flutter on Android, because the MicroCoach SDK is Flutter and OCR capture is needed. It can later become a PWA. No offline mode in the pilot.
* Updates: Shorebird for silent Dart-only updates, plus remote config. Never a forced update.
* Telemetry: Google Analytics (Firebase) with a pseudonymous user ID and no patient names, IDs or phone numbers in any event. Crashlytics for crashes.
* Trust: short-lived JWT plus a refresh token; Play Integrity at login and refresh, so only the Play Store build gets tokens. **No secret or HMAC key inside the app**: it can be pulled out of the APK.
* The API base address comes from remote config, so the move from the existing server to GKE needs no new release.

## Talks to

The gateway (`/api/*`): `nextstep-user-service` (login), `nextstep-registry-service` (`/api/members/*`), `nextstep-journey-service` (referrals, steps, alerts), `nextstep-insights-service`, `nextstep-copilot-service`, `nextstep-ocr-service`.

## Build and run

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --flavor dev          # internal build
flutter build appbundle --release --flavor prod  # Play build (needs android/key.properties to sign)
```

## CI

`.github/workflows/ci.yml` runs `flutter analyze` and `flutter test`, and builds a debug APK as a workflow artifact for the pilot team. Skipped until the repo has a `pubspec.yaml`. The Play closed testing track comes later (OPHC-103). Flutter is not installed on the architect's laptop, so the first build has not been run anywhere.

## Rules

* The repo is public: never commit a keystore, `google-services.json` with live keys, a token, real patient data or a real phone number. Use synthetic data in tests and demos.
* Signing keys and Play credentials live in GitHub Actions secrets, never in the repo.

## Licence

Apache License 2.0: see `LICENSE`.
