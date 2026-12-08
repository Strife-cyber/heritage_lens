# Heritage Lens

Visualiser et partager les artéfacts culturels à travers la réalité augmentée.

A French and English Android app to browse cultural artifacts, turn them around in 3D and place them in
augmented reality on a printed logo.

## Features

- Catalogue of artifacts with search and categories
- 3D preview of each artifact, also full screen
- Augmented reality on the Heritage Lens logo: drag to turn, pinch to scale, double tap to reset
- Email and Google sign-in, likes, favorites and comments
- Profile with your favorites and models

Shared spaces and adding your own models are not built yet; the app says "coming soon".

## Requirements

- An Android phone with a 64-bit ARM processor and Android 10 or newer (no iOS yet)
- Flutter, with Dart 3.13.7 or newer
- A Firebase project (Authentication and Firestore)
- For AR: the Vuforia Engine Android SDK 11.4.x with a license key, and Filament 1.77.1

## Setup

1. `flutter pub get`
2. `flutterfire configure` creates `lib/firebase_options.dart`, which is not committed.
3. Tell Gradle where the native SDKs are, with `VUFORIA_SDK_DIR` and `FILAMENT_ROOT`
   (details in [`packages/target_ar_mobile`](packages/target_ar_mobile/README.md)).
4. Copy `config/env.example.json` to `config/env.json` and fill it in:

   | Key | Used for | If empty |
   | --- | --- | --- |
   | `S3_PUBLIC_BASE_URL` | Reading images and 3D models | No files are shown |
   | `GOOGLE_WEB_CLIENT_ID` | Overriding the Google sign-in client | Read from `google-services.json` |
   | `VUFORIA_LICENSE_KEY` | Augmented reality | AR says "coming soon" |

   These values can be read inside the APK, so never put a secret there.
5. `flutter run --dart-define-from-file=config/env.json`

## Trying augmented reality

Print [`assets/images/logo_target.png`](assets/images/logo_target.png), or show it on another screen, with the
black square **15 cm wide**. Open an artifact, tap **Voir en RA** and point the camera at it.

## Project layout

| Path | Content |
| --- | --- |
| `lib/app/` | Composition: app widget, router, startup |
| `lib/core/` | Shared infrastructure; never imports a feature |
| `lib/features/<name>/` | `domain/`, `data/`, `application/`, `presentation/` |
| `packages/target_ar*` | The AR plugin (Vuforia tracking, Filament rendering) |
| `app_testing/` | Test cases for the Firebase App Testing agent |

The architecture and design rules are in [`AGENTS.md`](AGENTS.md). The design must not change without the
designer's agreement.

## Checks

    flutter analyze
    flutter test

`test/design/` compares screens with reference renders made on Linux.

## Releasing to testers

Release builds are signed with the keystore named in `android/key.properties` (not committed). Raise the build
number in `pubspec.yaml`, then:

    flutter build apk --release --dart-define-from-file=config/env.json
    firebase appdistribution:distribute build/app/outputs/flutter-apk/app-release.apk \
      --app 1:622954274334:android:20a98bb6eddc98fbf5580f --groups team --release-notes "What changed"

## App testing (Firebase)

`app_testing/*.yaml` holds the test cases for the Firebase App Testing agent (preview, Android).

1. Enable the preview once, on the App Distribution page of the Firebase console.
2. `firebase login`
3. `tool/app_testing.sh` (see the script for signed-in tests and options).

The free quota was 200 tests a month per project when this was written; each test on each device counts.

## Analytics

Events go through `lib/core/analytics/` and carry no personal data: screen views, `login`, `sign_up`,
`artifact_view`, `like_toggle`, `favorite_add`, `favorite_remove`, `comment_add`, `ar_open`, `ar_error`.
Google Analytics must be enabled in the Firebase project.
