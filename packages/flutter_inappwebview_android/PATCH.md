# Vendored copy of flutter_inappwebview_android 1.1.3

Used through `dependency_overrides` in the root `pubspec.yaml` (needed by `flutter_3d_controller`).
The only change is in `android/build.gradle`: `proguard-android.txt` became
`proguard-android-optimize.txt`, because the Android Gradle plugin 9 rejects the former.

Delete this folder and the override once a published release builds with AGP 9.
