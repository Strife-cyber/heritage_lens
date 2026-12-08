# Heritage Lens

Visualiser et partager les artéfacts culturels à travers la réalité augmentée.

## Setup

1. `flutter pub get`
2. `flutterfire configure` (creates `lib/firebase_options.dart`, which is not committed).
3. Copy `config/env.example.json` to `config/env.json` and fill it in. Only public values go there.
4. For Android and AR, install the Vuforia and Filament SDKs: see `packages/target_ar_mobile/README.md`.
5. `flutter run --dart-define-from-file=config/env.json`

## Checks

    flutter analyze
    flutter test

The architecture and design rules are in `AGENTS.md`.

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
