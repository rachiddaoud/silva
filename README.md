# Silva

**Silva** is a Flutter companion app for the postpartum period: daily small wins, mood check-ins, a growing tree, and gentle reminders. It uses **Firebase** (Auth, Firestore, Analytics, Crashlytics) and ships on **Android** and **iOS**.

## Features (overview)

- Sign in with Google or Apple; optional local-first flows.
- Onboarding by journey (category), home screen with victories grid, end-of-day mood flow.
- History, charts, tree progression, home-screen widgets on **Android** (WidgetKit on iOS is not in scope for v1.0 — see below).
- Theming, FR/EN UI, notifications (morning quote, evening reminder, day reminders).

## Requirements

- [Flutter](https://docs.flutter.dev/get-started/install) (stable), Dart SDK as in `pubspec.yaml`.
- Xcode (iOS), Android Studio or SDK (Android).
- Firebase config files are committed for this project (`firebase_options.dart`, `google-services.json`, `GoogleService-Info.plist`).

## Build & run

```bash
flutter pub get
flutter gen-l10n   # optional; also runs via build
flutter run
```

Debug on a device or simulator:

```bash
flutter run -d chrome   # limited; mobile is the target
flutter run -d <device_id>
```

## Deploy / release

Store and internal release steps are scripted:

- See **`scripts/deploy.sh`** for the orchestrated flow (build, signing assumptions, Fastlane hooks as configured in-repo).

Read that script before running it: it may expect `secrets/`, keystores, or CI env vars.

## iOS home-screen widgets (v1.0)

Android exposes quote and tree **app widgets**. **iOS does not include a WidgetKit extension in this release** — parity is documented for App Store text. iOS users rely on in-app content and notifications.

## Replacing app icons

Icons are generated with **flutter_launcher_icons** (see `pubspec.yaml`). Replace the source image under `assets/icons/` and run:

```bash
dart run flutter_launcher_icons
```

## Analytics (Firebase)

The app initializes Firebase Analytics; user IDs are hashed before being sent. You can disable collection in code via `AnalyticsService.instance.setAnalyticsCollectionEnabled(false)`.

**Android debug logging:**

```bash
adb shell setprop debug.firebase.analytics.app com.rachid.silva
```

**iOS:** add `-FIRDebugEnabled` to the Xcode scheme to use DebugView in the Firebase console.

## License

Specify your license here (proprietary / MIT / etc.).

## Screenshots

_Add store screenshots to `docs/screenshots/` when available._
