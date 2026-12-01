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
