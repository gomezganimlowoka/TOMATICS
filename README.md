# Tomatic (Flutter)

AI-powered tomato plant disease detection — on-device inference with
`flutter_tflite` + a MobileNetV2 model.

## Project structure

See [PROJECT_STRUCTURE.md](PROJECT_STRUCTURE.md) for the application folders,
their responsibilities, and the main data flows.

## Setup

1. `flutter pub get`
2. Drop your trained `.tflite` file at `assets/models/tomato_disease_model.tflite`
   (MobileNetV2, 224×224 input, 10-class softmax — matches your existing model).
3. Confirm `assets/models/labels.txt` lines match your training class order exactly.
   If your class names differ, also update the `label` fields in
   `lib/models/disease_info.dart` so results map to the right symptoms/cause/management text.

## Local weather

The Weather tab shows brief, agriculture-focused rain and temperature
summaries for all Malawi districts until you save a location to monitor.
Forecasts come from Open-Meteo; device location is only requested when you
choose **Monitor my location instead**. Enable **Weather alerts** on a saved
location to receive notifications when its forecast changes. Forecasts refresh
while the app is active. Android and iOS location permission descriptions are
configured in their respective native app settings.

## Required native permissions

**Android** — add to `android/app/src/main/AndroidManifest.xml`, inside `<manifest>`:

```xml
<uses-permission android:name="android.permission.CAMERA"/>
<uses-permission android:name="android.permission.READ_MEDIA_IMAGES"/>
<!-- for devices below Android 13 -->
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>

<uses-feature android:name="android.hardware.camera" android:required="false"/>
```

Also make sure `minSdkVersion` in `android/app/build.gradle` is at least 21
(flutter_tflite / image_picker requirement).

**iOS** — add to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>Tomatic needs camera access to photograph tomato leaves for disease detection.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>Tomatic needs photo library access so you can select an existing leaf photo.</string>
```

## Notes on the Gradle/Kotlin toolchain

Given the JVM target mismatches you've been hitting with Gradle 9.1.0 / AGP 9.0.1 /
Kotlin 2.3.20, add this once to `android/build.gradle` (project-level) if it isn't
already there from your other Tomatic build:

```gradle
subprojects {
    afterEvaluate { project ->
        if (project.hasProperty('android')) {
            project.android {
                compileOptions {
                    sourceCompatibility JavaVersion.VERSION_17
                    targetCompatibility JavaVersion.VERSION_17
                }
            }
        }
        tasks.withType(org.jetbrains.kotlin.gradle.tasks.KotlinCompile).configureEach {
            kotlinOptions { jvmTarget = "17" }
        }
    }
}
```

## Suggestions to improve the app further

1. **Confidence gating in the UI** — the results screen already flags
   predictions below `AppConstants.confidenceThreshold` (60%), but consider
   adding a dedicated "Uncertain — try again" state instead of showing a
   low-confidence label at all, to avoid misleading users.
2. **Offline history** — save each scan (image + result) locally (e.g.
   `sqflite` or `hive`) so users can track disease trends on the same plant
   over time — useful for a farming use case.
3. **Multi-leaf batch scan** — allow picking multiple images at once and
   show a summary list, since a real inspection usually covers several leaves.
4. **Localization** — since you're building for Malawi, adding Chichewa
   alongside English via `flutter_localizations` would meaningfully widen
   who can use this.
5. **Model versioning** — store a model version string in `AppConstants` and
   show it in a Settings/About screen, so you can tell which model a saved
   result came from as you retrain over time.
6. **Migrate off `flutter_tflite`** — it's unmaintained and blocks newer
   Flutter/AGP versions, which is likely a factor in the Gradle/Kotlin
   version conflicts you've been fighting. `tflite_flutter` (the actively
   maintained package, different from `flutter_tflite`) supports newer
   toolchains and the same MobileNetV2 workflow with slightly different API
   calls — worth a migration once the app is stable.
7. **Accessibility** — add `Semantics` labels to the camera/gallery buttons
   and result badges for screen reader users.
8. **Unit tests for `DiseaseCatalog.byLabel`** — cheap to add and protects
   against label/text mismatches silently breaking the results screen when
   you retrain with a different class order.
