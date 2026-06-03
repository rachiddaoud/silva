# Silva 🌳

Silva is a gentle daily well-being companion. Each small act of self-care — a
glass of water, a shower, a deep breath, asking for help — is a "victory" you
check off. Your victories, moods, and daily streaks make a personal tree grow
and bloom over time.

The app ships with three journeys (mother-to-be, new mother, everyday serenity)
that tailor the suggested victories, and supports English and French.

## Features

- **Daily victories** — tap to check off small wins; tap again to undo.
- **Mood check-in** — finish your day with a mood and an optional note.
- **Growth tree** — leaves, flowers, and special blooms reward consistency.
- **History & charts** — review past days and mood/victory trends.
- **Home-screen widgets** — quote and tree widgets (Android & iOS).
- **Reminders** — gentle local notifications (fully optional).
- **Themes** — color, seasonal, and dark themes.

## Tech stack

- Flutter (Dart SDK ^3.9.2)
- Firebase: Auth (Google / Apple Sign-In), Cloud Firestore, Analytics
- Local storage via `shared_preferences`
- `flutter_local_notifications`, `home_widget`, `fl_chart`

## Getting started

```bash
flutter pub get
flutter gen-l10n        # regenerate localizations after editing lib/l10n/*.arb
flutter run
```

### Firebase setup

`lib/firebase_options.dart`, `android/app/google-services.json`, and
`ios/Runner/GoogleService-Info.plist` configure Firebase. Auth requires:

- Google Sign-In: matching SHA-1/SHA-256 keys (Android) and the OAuth client IDs
  in `ios/Runner/Info.plist` / `AuthService`.
- Apple Sign-In: the Sign in with Apple capability enabled in Xcode.

Firestore access is locked to each user via `firestore.rules`.

### Release builds

Signing reads from `secrets/key.properties` (git-ignored). See `scripts/` for
the deploy/distribute helpers and `fastlane/` for store automation.

## Before publishing — checklist

- [ ] Host `PRIVACY_POLICY.md` and `TERMS_OF_SERVICE.md` at public URLs and
      update `lib/utils/app_constants.dart` (the stores require a reachable
      privacy policy).
- [ ] Drop the official Google "G" logo at `assets/icons/google_logo.png`
      (see Google's branding guidelines).
- [ ] Add `ios/Runner/PrivacyInfo.xcprivacy` to the Runner target in Xcode so
      it is bundled, and complete App Store privacy labels + Play Data Safety.
- [ ] Replace placeholder app icons in `assets/icons/` and rerun
      `flutter pub run flutter_launcher_icons`.

## Localization

Strings live in `lib/l10n/app_en.arb` and `lib/l10n/app_fr.arb`
(`app_fr.arb` is the template). After editing, run `flutter gen-l10n`.

## Analytics

Firebase Analytics is initialized at startup. Event/param names live in
`lib/services/analytics_service.dart`. Collection can be disabled via
`AnalyticsService.instance.setAnalyticsCollectionEnabled(false)`.
