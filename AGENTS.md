# heritage_lens

French/English Android app to view and share cultural artifacts, with 3D viewing and AR.

## App architecture

- `lib/core/`: shared infrastructure (config, firebase, l10n, navigation, storage, theme, widgets). It never
  imports a feature.
- `lib/features/<name>/`: `domain/` (models and rules, no UI), `data/` (repositories and services),
  `application/` (Riverpod providers), `presentation/` (screens and widgets).
- `lib/app/`: composition only (app widget, router, bootstrap).
- `test/architecture_test.dart` enforces these rules.

## App rules

- **The design must not change.** `test/design/` compares screens with renders of the original app. A failure
  means the look changed: ask the designer before `flutter test --update-goldens`. Renders are platform
  specific (made on Linux).
- `material_ui` differs from the old Flutter Material in places (dialog backdrop, restored in `AppTheme`).
- All user text lives in `lib/core/l10n/app_fr.arb` (default) and `app_en.arb`. The French wording belongs to
  the designer. Run `flutter gen-l10n` after editing.
- Nothing secret goes in the app. Build values come from `config/env.json` (see `config/env.example.json`):
  `flutter run --dart-define-from-file=config/env.json`.
- Uploads go through `FileUploader` (`FluppyFileUploader`). No `UploadSigner` implementation exists yet and no
  screen uploads; the signer must run on a server.
- "Voir en RA" stays "coming soon" unless the build has `VUFORIA_LICENSE_KEY` and the artifact has a model.
  The printed logo is the target (assumed 15 cm wide).

# target_ar

Federated Flutter plugin for target-based AR: Vuforia tracking and Filament rendering in one native
pass, shown in a Flutter `Texture`. The specification is the cahier des charges
(`C:\Users\dunam\AndroidStudioProjects\harness\docs\Target-Based AR for Flutter — Cahier des charges.md`).
The native core (C++ Vuforia + Filament, proven on a phone) lives in
`C:\Users\dunam\AndroidStudioProjects\harness`; it is copied into `target_ar_mobile` later, not linked.

## Layout

Pub workspace (root `pubspec.yaml`; every package has `resolution: workspace`). The root package is the
`heritage_lens` app, which depends on `target_ar`; the packages were copied in from the `target_ar` repository.

- `packages/target_ar` — app-facing API: `TargetAr.initialize`, `ArView`, `ArController`; re-exports the
  public types. `example/` is the demo app (it needs real assets and a license key to do more than
  show the error path).
- `packages/target_ar_platform_interface` — plain Dart, no Pigeon: `TargetArPlatform`, `ArError`
  (sealed), `ArEvent` (sealed), `ArSource`, `ImageTarget`, `ArModel`, `ArTransform`, view types.
- `packages/target_ar_mobile` — Android implementation. `pigeons/messages.dart` is the channel
  contract (generates `lib/src/messages.g.dart` and `Messages.g.kt`; never edit those). Public types
  are converted to `Platform...` messages in `lib/src/conversions.dart`. `CachedSourceResolver`
  turns assets and URLs into local files.

## Rules and decisions

- Dart resolves every asset, URL and target database to a **local path**; native only receives paths.
- Native failures are a platform error whose code is an `ArErrorCode`; `TargetArMobile` converts it to
  the sealed `ArError`. Native stubs currently fail with code `engine`.
- Pigeon pinned to 29.0.4 (exact). `@asyncCallback` for slow commands (callback style, no
  coroutines). `dartTestOut` is deprecated: tests fake the generated Dart `ArHostApi` instead.
  Pigeon forbids fields on sealed classes, so every event/target subclass declares its own `viewId`/`name`.
- Host calls arrive on Android's main thread: slow work must run elsewhere and call the callback
  exactly once. Events go through `ArEventSender`, which hops to the main thread.
- Sizes are physical pixels, distances meters, rotations unit quaternions (x, y, z, w).
- Deviations from the cahier: targets use `name` for both database and instant targets; `database` and
  `image` take an `ArSource` (not a plain string); `onNodeTapped` receives `NodeTapped` (`nodeName`);
  `ArView` also has `onPoseUpdated`; the Pigeon file lives in `target_ar_mobile/pigeons/`.
- Format with `dart format` (page width 100, set in each `analysis_options.yaml`).

## Commands

- `flutter pub get` at the repo root.
- `dart run pigeon --input pigeons/messages.dart` in `packages/target_ar_mobile`.
- `flutter analyze` / `flutter test` per package.
- Kotlin tests: `./gradlew.bat :target_ar_mobile:testDebugUnitTest` in `packages/target_ar/example/android`.

## The native core (moved in from the `harness` project)

`packages/target_ar_mobile/src/` is the C++ engine: Vuforia tracking, Filament rendering, glTF models, tap
picking. It was proven on a phone in `C:\Users\dunam\AndroidStudioProjects\harness` (its `AGENTS.md` has the
reasoning behind every decision and the findings that were not obvious), then copied here, not linked.
What changed on the way:

- JNI is `org.strifecyber.target_ar_mobile.NativeBridge` (`src/NativeBridge.cpp` and `NativeBridge.kt`).
  **Every underscore of the package is `_1` in the C++ function names** (`target_1ar_1mobile`); a wrong name
  fails at runtime with `UnsatisfiedLinkError`. Change both files together.
- **Nothing is shown by default.** No test cube, no test models, no default target: the plugin draws the camera
  and exactly what Dart sends (`setTargets`, `setContent`). Models are named after their target.
- The license key arrives at runtime (`initialize(licenseKey)`), not from a header.
- Rendering goes into the Flutter `SurfaceProducer`'s Surface through the same `ANativeWindow` path the harness
  used with a `SurfaceView`; `TargetArMobilePlugin` keeps the wanted state and re-applies it after every
  pause/resume (native forgets its models when the render thread stops).
- Commands are completed per request id (`NativeBridge.request`), so Dart gets the real outcome (`targetLoad`,
  `assetLoad`); the display rotation is read from the Activity, not from Dart.
- The video background material is an asset of this package: `android/src/main/assets/target_ar/video_background.filamat`
  (source `src/materials/video_background.mat`; recompile with `matc -a opengl -p mobile`).
- Host tests for the pure C++ (no Android): `src/tests/*.cpp`, each file says how to build it with `g++`.

## Touching the models

`ArView(interactive: true)` lets the user handle the model of the first target that has content: one finger drags
sideways to turn it (about the target's up axis, in place), two fingers pinch to scale it and drag to move it, a
double tap puts it back. `ArController.resetModel(name)` does the same reset from code.

- **Dart** (`target_ar/lib/src/`): `ModelGestureTracker` turns Flutter's scale-gesture updates into small
  `ArModelDelta` steps (scale by, rotate by, move by in physical pixels); `DoubleTapDetector` finds the double tap
  from raw pointer events in a `Listener`, so it never joins the gesture arena and does not delay an app's own tap
  handler. Steps are sent straight away (not queued behind content commands) and a failing step is ignored.
- **Pigeon**: `adjustModel(viewId, targetName, PlatformModelDelta)` and `resetModel(viewId, targetName)`, fire and
  forget. One combined delta per gesture frame, applied scale, then turn, then move.
- **Native**: C++ keeps each model's current offset and the one the app declared (`FilamentRenderer::adjustModel`,
  `resetModel`; math in `src/ModelGesture.h`, host test `src/tests/ModelGestureTest.cpp`), so reset is one command and
  late steps cannot reorder (the render thread's queue is in order). Scale stays within 0.1x to 10x of the declared
  scale. A move is not a plain offset: the model's origin is projected to the screen, shifted by the finger's
  pixels, and unprojected onto the plane parallel to the target through the model, so it follows the finger on a
  tilted target too. It is ignored while the target is not tracked.
- **Transform-only command**: a changed offset in `content` no longer reloads the model. Kotlin compares the model
  the engine has with the wanted one (`contentChange` in `ContentChange.kt`) and sends `setModelTransform` when only
  the offset differs; a different file or animation still reloads. `setModelTransform` also makes the new offset the
  one reset returns to.

## Building

Neither SDK is in the repo. `target_ar_mobile/android/build.gradle.kts` reads the gradle properties
`vuforiaSdkDir` / `filamentRoot` (or the environment variables `VUFORIA_SDK_DIR` / `FILAMENT_ROOT`); the
fallback is this machine's paths (`C:/Users/dunam/Downloads/vuforia-sdk-android-11-4-4` and
`C:/Users/dunam/third_party/filament/v1.77.1`). The build is **arm64-v8a only** and needs `minSdk 29`; an app must set
`ndk.abiFilters += "arm64-v8a"` and `disable-abi-filtering=true` in its `gradle.properties` (the example does).
Run the example with a real key: `flutter run --dart-define=VUFORIA_LICENSE_KEY=<key>` from `packages/target_ar/example`.

## Future improvements

### A SurfaceView / platform view instead of the Texture (considered, not worth it)

With a native view (platform view hosting a `SurfaceView`) touches would reach Kotlin and C++ directly, saving that
hop. It was rejected: the Texture lets Flutter widgets draw over the AR picture cleanly (buttons, labels), a platform
view sits on top of Flutter and behaves differently across Android versions, and the saving is a fraction of a
millisecond. Worth revisiting only if a use case needs native touch handling that Dart cannot do (for example very
high-rate stylus input), or if a future Flutter makes platform-view compositing cheap.

## Not done

- The example works on a phone (confirmed 2026-12-01). The app's own AR screen has not been tried on one.
- One view and one tracked target at a time (multi-target is F12); `setTargets` with more than one fails with
  `targetLoad`. Target status is found/lost only (no `limited`). No `FrameStats` events.
- A pause that arrives while the view is still starting can leave the camera running; not guarded yet.
- Vuforia start-up failures are classified by their message text (license / device / other).
- Lifecycle stress and memory (rotate, pause/resume many times) were never measured; the harness has
  `scripts/stress_lifecycle.ps1` to adapt.
- Torch needs a device that allows it without ARCore (worked on the TECNO CK6); skinned models are tapped by their
  bind-pose box; lighting and post-processing are rough (see the harness `AGENTS.md`, "Known gaps").
- Camera permission is asked inside `initialize`; a permanent denial reports `cameraPermission` each time.
- **Touch handling was never tried on a phone** (unit and host tests only). Things to look at there: how the rotate
  speed (0.01 rad per logical pixel, `ModelGestureTracker`) and the move feel, whether a model that is tapped
  while being dragged picks well, and the extra Pigeon traffic on a slow device (a step is sent per touch event,
  not per frame; coalesce them in Dart if it shows).
- Touch changes are lost when the app is paused and resumed (native forgets its models and the plugin reloads
  them as `content` declared). The gestures act on one model only (the first target with content); rotation is
  about the target's up axis only, there is no tilt.
- Cache eviction for downloaded files, iOS (week 7), Cylinder/Multi/VuMark/Cloud/Ground Plane (F13 to F16).
