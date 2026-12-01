# target_ar_mobile

The Android implementation of `target_ar`: Vuforia Engine tracks the targets, Filament draws the camera image and
the glTF models, and the result is a Flutter `Texture`.

You normally depend on `target_ar`, not on this package.

## Setup

Neither SDK ships with this package:

1. Download the Vuforia Engine Android SDK (11.4.x) from the Vuforia developer portal and get a license key.
2. Download Filament's `filament-v1.77.1-android-native.tgz` from its GitHub release and extract it.
3. Tell Gradle where they are: `-PvuforiaSdkDir=<path>` and `-PfilamentRoot=<path>`, or the environment variables
   `VUFORIA_SDK_DIR` and `FILAMENT_ROOT`.
4. In your app: `minSdk 29`, `ndk { abiFilters += "arm64-v8a" }`, and `disable-abi-filtering=true` in
   `android/gradle.properties`. Only 64-bit ARM is supported (Vuforia has no other Android ABI since 11.2).
5. Pass the license key at runtime: `TargetAr.initialize(licenseKey: ...)`.

See `packages/target_ar/example` for a working app, and `AGENTS.md` in the repository root for how the native part
is built and what is still open.
