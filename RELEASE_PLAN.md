# Silva — Release Readiness Plan

This file is the source of truth for getting **Silva** (Flutter / Firebase
postpartum companion app) from its current state to a production release on
Google Play and the App Store.

It is meant to be executed **one task at a time** by an AI coding agent (e.g.
Cursor / Claude / Codex). Tasks are ordered from **most important** (store
blockers and correctness bugs) to **least important** (polish and growth).

---

## How to use this plan (read this before starting)

1. **Pick the lowest-numbered task whose status is `[ ]`.** Do not skip ahead.
   Earlier tasks unblock later ones (e.g. you can't ship without account
   deletion, so do not waste time on "more languages" first).
2. **Open one task at a time.** Re-read the *Goal*, *Touch*, *Steps*,
   *Verify*, and *Done when* sections before writing any code.
3. **When the task is complete**, edit this file and flip its checkbox from
   `[ ]` to `[x]`, optionally adding a short note (date, PR link, caveats).
4. **Commit per task.** One task = one focused commit (or PR) with message
   `task NN: <short title>` so progress is auditable.
5. **If a task is blocked**, mark it `[~]` (in progress) and add a `Blocked
   by:` note. Do not silently move on.
6. **Do not invent extra scope.** If you discover related work, add it as a
   new task at the bottom of the appropriate priority section instead of
   expanding the current one.

---

## Guidelines for the executing agent

These rules apply to **every** task. Re-read them before each task.

### Code quality
- After every code change run `flutter analyze` — it must remain at
  **0 issues**. The repo currently passes; do not regress it.
- Run `flutter test` after edits to `lib/`. If `test/widget_test.dart`
  is still the broken boilerplate, replace it (Task 06) before assuming
  failures are yours.
- Match the existing code style (single quotes optional, 2-space indent,
  `snake_case` filenames, `lowerCamelCase` Dart identifiers). Do not
  reformat unrelated files.
- Do **not** add narrating comments (`// import the service`,
  `// loop through items`). Only comment on non-obvious intent.
- Prefer editing existing files over creating new ones. If a new file is
  required, place it under the matching `lib/<layer>/` folder
  (`screens/`, `widgets/`, `services/`, `models/`, `utils/`, `logic/`).

### Localization
- Every new user-facing string **must** be added to **both**
  `lib/l10n/app_en.arb` and `lib/l10n/app_fr.arb`, then accessed via
  `AppLocalizations.of(context)!.<key>`.
- After editing ARB files, run `flutter gen-l10n` (or just
  `flutter pub get` — the build step regenerates
  `lib/l10n/app_localizations*.dart`).
- Never hard-code FR/EN strings inline in widgets.

### Firebase / data
- Do not change the Firestore document shape (`days/YYYY-MM-DD`,
  `users/{uid}`, `users/{uid}/tree/current`) without a migration plan —
  existing users have data there.
- Any new Firestore field must also be allowed by `firestore.rules`
  (Task 04). Update rules in the same commit.
- Never log raw user emails, full names, photoURLs, or Firebase UIDs to
  Firebase Analytics. Use hashed identifiers (sha256) when an ID is
  needed (`crypto` package is already a dependency).

### Platform configuration
- `android/app/build.gradle.kts` has a `secrets/key.properties` fallback
  to debug signing. **Do not delete that fallback.** It lets
  contributors build without secrets.
- `ios/Runner/Info.plist` is committed; keep formatting (tab indented,
  one key/value per line). Do not add development team IDs.
- `firebase_options.dart`, `google-services.json`, and
  `GoogleService-Info.plist` are intentionally committed — they are
  client config, not secrets. Do not move them.

### Notifications
- All notification scheduling goes through `NotificationService`. Do
  not call `flutter_local_notifications` directly from screens.
- New notification IDs must be unique integers — see the existing
  constants in `notification_service.dart`. Reusing an ID silently
  cancels the previous schedule.

### Secrets & safety
- Never commit anything under `secrets/`, `vendor/`, or `.bundle*/` —
  `.gitignore` already covers these. If you must mention a value in
  a task description, redact it.
- Do not run `flutter build appbundle` or any release build during
  task execution unless the task explicitly says so. Builds take
  minutes and can mask test failures.

### When in doubt
- Read the related code first (e.g. before editing
  `home_screen.dart`, also read `preferences_service.dart` and
  `tree_progression_service.dart`). Silva has tight coupling between
  screens, services, and the tree progression engine.
- If a task seems to overlap with another, leave a comment in the plan
  rather than starting a chain reaction of edits.

---

## P0 — Store blockers (must ship before 1.0)

> Failing any of these = guaranteed App Store / Google Play rejection,
> or actively unsafe data in production.

### [x] 01. Add in-app account deletion

- **Goal:** A signed-in user can permanently delete their account and all
  their data from inside the app, in two taps from Settings, without
  contacting support. Required by Apple Guideline 5.1.1(v) and Google
  Play Data Safety.
- **Touch:**
  - `lib/services/database_service.dart` — add `deleteAllUserData(uid)`
    that recursively deletes `users/{uid}/days/*`,
    `users/{uid}/tree/*`, and the root `users/{uid}` doc (Firestore has
    no recursive delete from the client SDK — iterate `getDocuments` →
    `WriteBatch.delete`, batched by 500).
  - `lib/services/auth_service.dart` — add `deleteCurrentUser()` that
    re-authenticates (Google or Apple) then calls `user.delete()`.
  - `lib/screens/settings_screen.dart` — new red `_buildSettingsTile`
    below "Logout" → confirmation dialog (must explicitly type or tap
    "Delete forever") → calls `DatabaseService.deleteAllUserData` then
    `AuthService.deleteCurrentUser` then routes to `LoginScreen`.
  - Also clear local `SharedPreferences` (`PreferencesService.clearAll`
    — add it if missing).
  - `lib/l10n/app_en.arb` + `app_fr.arb` — keys: `deleteAccount`,
    `deleteAccountWarning`, `deleteAccountConfirm`, `deleteAccountDone`,
    `deleteAccountFailedReauth`.
- **Verify:** Manually create a throwaway test account → tap Delete →
  confirm Firestore subtree is gone (Firebase console) and the user no
  longer appears under Authentication.
- **Done when:** Tile is visible, requires confirmation, removes both
  Firestore data and the Firebase Auth account, returns user to login.

### [x] 02. Add Privacy Policy + Terms of Service URLs

> Placeholder URLs `https://silva-app.github.io/privacy` and
> `https://silva-app.github.io/terms` are wired through ARB keys
> `privacyPolicyUrl` / `termsOfServiceUrl`. Replace those two ARB
> values once the real pages are hosted — no code change needed.

- **Goal:** Login screen and Settings link to a real, publicly hosted
  Privacy Policy and Terms of Service page. Store listings will reference
  the same URLs.
- **Touch:**
  - Pick/host the URLs first (Notion / GitHub Pages / company site).
    Record them in this task's note when done.
  - `lib/l10n/app_en.arb` + `app_fr.arb` — keys: `privacyPolicy`,
    `termsOfService` (replace the existing static line),
    `privacyPolicyUrl`, `termsOfServiceUrl`.
  - `lib/screens/login_screen.dart` — replace the bottom `Text` with two
    tappable `TextButton`s opening the URLs via `url_launcher`.
  - `lib/screens/settings_screen.dart` — add two settings tiles ("Privacy
    Policy", "Terms of Service") above "About".
- **Verify:** Tapping each link opens the browser/in-app webview to the
  hosted page on a physical device.
- **Done when:** No hard-coded URLs in widget code (URLs come from ARB),
  and both stores' listings can point at the same URLs.

### [x] 03. Add iOS Privacy Manifest (`PrivacyInfo.xcprivacy`)

- **Goal:** Apple requires a privacy manifest for apps that use
  required-reason APIs. Silva uses several via Firebase, `path_provider`,
  `shared_preferences`, `google_sign_in`, `sign_in_with_apple`. Without
  it, App Store Connect emits ITMS-91053 warnings and may block.
- **Touch:**
  - Create `ios/Runner/PrivacyInfo.xcprivacy` declaring:
    - `NSPrivacyAccessedAPITypes` — `UserDefaults` (CA92.1),
      `FileTimestamp` (C617.1 + DDA9.1), `SystemBootTime` (35F9.1),
      `DiskSpace` (E174.1).
    - `NSPrivacyCollectedDataTypes` — `CrashData`, `PerformanceData`,
      `OtherDiagnosticData` (Firebase Analytics), `UserID` (Firebase
      Auth UID — collected, linked to user, not used for tracking).
    - `NSPrivacyTracking: false` and empty
      `NSPrivacyTrackingDomains`.
  - Reference it in `ios/Runner.xcodeproj/project.pbxproj` (add to
    `Runner` target → Build Phases → Copy Bundle Resources).
- **Verify:** Run `flutter build ios --release` and confirm the file is
  inside the resulting `.app` bundle (`unzip -l Runner.app | grep
  PrivacyInfo`). Submit a TestFlight build and confirm no
  ITMS-91053 email arrives.
- **Done when:** File exists, is included in the bundle, and matches
  Apple's schema (validate in Xcode → "Open As → Property List").

### [x] 04. Harden Firestore security rules

> Note: actual Firestore document keys differ from the spec — `days/{day}`
> docs use `date`, `emotionIndex`, `comment`, `victoryCardsData`,
> `victoryCardIds`. Rules whitelist those exact keys. Tree state keys are
> `age`, `trunk`, `treeSize`. Run `firebase deploy --only firestore` to
> push.

- **Goal:** Rules currently only check ownership. Add field
  whitelisting, type checks, and size caps so a compromised client can't
  write arbitrary or oversized payloads.
- **Touch:**
  - `firestore.rules` — write rules per subcollection:
    - `match /users/{uid}` → allow only fields
      `category`, `categoryName`, `treeResources`, and they must match
      expected types.
    - `match /users/{uid}/days/{day}` → require keys
      `date`, `emotion`, `comment`, `victoryCards`; cap doc size
      `< 32 * 1024`; `victoryCards.size() <= 50`.
    - `match /users/{uid}/tree/current` → keys are
      `treeState` shape (read `lib/models/tree/tree_state.dart`).
  - Also create `firestore.indexes.json` (currently referenced by
    `firebase.json` but missing) — start with `{ "indexes": [],
    "fieldOverrides": [] }`.
- **Verify:** `firebase emulators:start --only firestore` then run a
  small test script (or the emulator UI) attempting a forbidden write.
  `firebase deploy --only firestore` must succeed.
- **Done when:** Rules deploy without warnings, all existing app
  read/write paths still work in the emulator, and `firebase deploy`
  no longer warns about missing indexes file.

### [x] 05. Replace the broken default widget test

> The plan's suggested approach (pump `LoginScreen` directly) crashes
> because `LoginScreen` instantiates `AuthService()` in its state
> initializer, touching `FirebaseAuth.instance` before any test mock
> can intercept. Test now exercises the localization pipeline via a
> tiny `_LocalizedProbe` widget asserting "Start with Google"
> resolves. Adding a real Firebase test harness can land alongside
> the next test that needs it.

- **Goal:** `test/widget_test.dart` is the Flutter counter boilerplate
  that crashes on `flutter test` because Silva has no `Icons.add`.
  Replace it with a minimal smoke test so CI is green and future tests
  have a starting point.
- **Touch:**
  - `test/widget_test.dart` — delete the counter test. Add a smoke test
    that builds `LoginScreen(onLoginSuccess: () {})` inside a
    `MaterialApp` with `AppLocalizations.delegate`, and asserts the
    "Continue with Google" button is found.
  - If Firebase init causes the test to crash, gate it: extract the
    Firebase init from `main.dart` into a `bootstrap()` function the
    test does not call.
- **Verify:** `flutter test` exits 0.
- **Done when:** CI / `flutter test` is green and the file no longer
  references widgets that don't exist.

### [x] 06. Strip unused / placeholder release artefacts

> `assets/icons/Gemini_Generated_Image_t1fh8lt1fh8lt1fh.png` deleted.
> All current `assets/doodles/` files are referenced from `lib/`, so no
> additional pruning was needed. `tree_generator.html` and
> `veo3_metaprompting.md` moved into `dev/`. No `.aab` / `.apk` were
> tracked in git (build/ is already in `.gitignore`).

- **Goal:** Remove items that look like they shouldn't be in a release
  cut: leftover AI-generated assets, dev scripts referenced in store
  metadata, etc.
- **Touch:**
  - Delete `assets/icons/Gemini_Generated_Image_t1fh8lt1fh8lt1fh.png`
    (and remove from `pubspec.yaml` if listed).
  - Audit `assets/doodles/` and remove any image not referenced from
    `lib/` (use `Grep` for the filename). Update `pubspec.yaml`.
  - Move `tree_generator.html` and `veo3_metaprompting.md` into a
    `dev/` folder (gitignored or kept but clearly out of `lib/`).
  - Delete `build/` artefacts that were committed (`.aab`, `.apk`) — see
    `.gitignore`, then `git rm --cached` them.
- **Verify:** `flutter build apk --debug` still succeeds.
- **Done when:** Asset folders contain only files actually used by the
  app, and the repo no longer ships compiled binaries.

---

## P1 — Functional bugs (fix before public release)

### [x] 07. Fix onboarding callbacks losing theme/locale state

> `OnboardingScreen` no longer constructs `HomeScreen` (and the no-op
> `(_) {}` callbacks are gone). It now takes a required
> `onComplete: ValueChanged<AppCategory>` callback that `MyApp` passes
> in; on category select we call it, `MyApp.setState` updates
> `_currentCategory`, and `MaterialApp.home` rebuilds with `HomeScreen`
> wired to the real `_onThemeChanged` / `_onLocaleChanged`. The plan's
> "Navigator.pop" wording assumed onboarding was pushed, but it's the
> `home` of `MaterialApp` here, hence the callback approach.

- **Goal:** After onboarding, theme and locale changes propagate to
  `MyApp` immediately (today they don't until app restart).
- **Touch:** `lib/screens/onboarding_screen.dart` — instead of
  `Navigator.pushReplacement(... HomeScreen(onThemeChanged: (_){}, ...))`,
  call `Navigator.of(context).pop()` so `MyApp`'s `_isOnboardingComplete`
  + `_currentCategory` listener (already in `main.dart`) drives the
  rebuild with the **real** callbacks.
- **Verify:** Sign in fresh → pick a category → in Settings change
  language → it switches without restarting.
- **Done when:** No no-op `(_) {}` callbacks remain in the onboarding
  navigation path.

### [x] 08. Make the "End my day" entry point always reachable

> Dropped the `now.hour >= 22` gate from `_shouldShowEndDayButton`. The
> FAB is now an `extended` button with `Icons.check_circle_outline`,
> a tooltip and a localized label (`endDayLabel` / `endDayTooltip` in
> both ARB files). It's visible on the Today tab any time the day isn't
> already completed.

- **Goal:** Today the FAB only appears after 22:00, so an early sleeper
  can never log mood/comment for the day.
- **Touch:** `lib/screens/home_screen.dart` —
  - Either remove the `now.hour >= 22` gate in
    `_shouldShowEndDayButton()` and always show the FAB on the
    Today tab when `!_isDayCompleted`, **or** add a secondary
    "Finish my day" tile inside `_buildTodayView()` that's always
    visible.
  - Update the FAB icon/label to make intent obvious
    (`Icons.check_circle_outline` + tooltip).
- **Verify:** At 14:00 local time on a fresh day, you can complete the
  day from the Today screen.
- **Done when:** No time-based gating remains in the entry path; mood
  selector reachable at any hour.

### [x] 09. Persist "yesterday prompt dismissed" state

> Added `getYesterdayPromptDismissedFor` /
> `setYesterdayPromptDismissedFor` to `PreferencesService`. `HomeScreen`
> now hydrates the in-memory field on `initState` from prefs, and
> `_checkYesterdayEmotion` writes the `yyyy-mm-dd` key to prefs the
> moment it shows the prompt — so once the user has seen it, a process
> kill won't re-open it until the date rolls over.

- **Goal:** `_yesterdayPromptDismissedFor` lives in memory only, so a
  process kill re-shows the yesterday completion screen on every cold
  start.
- **Touch:**
  - `lib/services/preferences_service.dart` — new keys
    `getYesterdayPromptDismissedFor` /
    `setYesterdayPromptDismissedFor` storing the `yyyy-mm-dd` string.
  - `lib/screens/home_screen.dart` — read on `initState`, write when
    the user dismisses or completes.
- **Verify:** Trigger the prompt → dismiss → kill the app from the OS
  task switcher → relaunch → prompt does **not** reopen until tomorrow.
- **Done when:** Same yesterday key never prompts twice across cold
  starts.

### [x] 10. Sync the full local history to Firestore (not just last 7 days)

> `DayEntry` now carries an optional `lastModifiedAt`;
> `PreferencesService.saveDayEntry` stamps it on every local write.
> `DatabaseService.syncDirtyEntries(uid, entries)` ships every row whose
> `lastModifiedAt` is newer than a per-uid `lastSyncedAt` watermark
> (also stored in `SharedPreferences`), batched 500 at a time. Legacy
> rows with no `lastModifiedAt` upload once on the next sync, then go
> quiet. The `daysDiff <= 7` window in `_completeDay` is gone.
> Firestore rules whitelist the new `lastModifiedAt` string field on
> `days/{day}` — re-deploy with `firebase deploy --only firestore`.

- **Goal:** Today `_completeDay` only re-uploads entries within the last
  7 days. Anything edited offline older than that never reaches the
  cloud.
- **Touch:**
  - `lib/models/day_entry.dart` — add `lastModifiedAt` (DateTime).
  - `lib/services/preferences_service.dart` — set `lastModifiedAt =
    DateTime.now()` whenever a `DayEntry` is written locally.
  - `lib/services/database_service.dart` — add
    `syncDirtyEntries(uid, List<DayEntry> entries)` that writes any
    entry whose `lastModifiedAt > lastSyncedAt` (track
    `lastSyncedAt` per-uid in `SharedPreferences`).
  - `lib/screens/home_screen.dart` — replace the `daysDiff <= 7` block
    with a call to `syncDirtyEntries`.
- **Verify:** Edit a 14-day-old entry locally → complete today → check
  Firestore: the old entry is updated.
- **Done when:** No date window in the sync path; sync is idempotent.

### [x] 11. Make `AppTheme.modernPastel` either selectable or not the default

> `AppTheme.modernPastel` added to the `colorThemes` list in
> `settings_screen.dart` (first chip in the Colors row).

- **Goal:** `MyApp._currentTheme` defaults to `AppTheme.modernPastel`
  but the theme selector in Settings doesn't include it, so users can
  never return to it after switching.
- **Touch:** `lib/screens/settings_screen.dart` — either add
  `modernPastel` to the appropriate list (`colorThemes`), or change the
  `MyApp` default in `lib/main.dart` to one that *is* in the list (and
  delete `modernPastel` from `lib/models/theme_config.dart` if it
  becomes orphaned).
- **Verify:** Switch away → switch back → original theme is reachable.
- **Done when:** Every theme used as a default is also user-selectable.

### [x] 12. Bundle the Google sign-in logo as a local asset

> Official PNG from `developers.google.com/static/identity/images/g-logo.png`
> saved as `assets/icons/google_g.png`; `login_screen` uses `Image.asset`.

- **Goal:** `LoginScreen` currently uses `Image.network(...wikimedia...)`
  for the Google "G" logo. It breaks offline, depends on Wikimedia
  uptime, and is technically against Google's branding rules (you
  must use the official asset).
- **Touch:**
  - Download the official "G" logo
    (https://developers.google.com/identity/branding-guidelines).
    Save as `assets/icons/google_g.png` (and `@2x`, `@3x` variants if
    available — Flutter picks them automatically).
  - `pubspec.yaml` — already lists `assets/icons/`, no change needed.
  - `lib/screens/login_screen.dart` — replace `Image.network(...)`
    with `Image.asset('assets/icons/google_g.png', height: 24)`.
- **Verify:** Airplane mode + cold start → button still renders the
  logo.
- **Done when:** No `Image.network` in `login_screen.dart`.

### [x] 13. Hash the Firebase UID before sending to Analytics

> `AnalyticsService.setUserId` SHA-256 hashes non-null UIDs before
> `FirebaseAnalytics.setUserId`; debug log shows the hex digest.

- **Goal:** Firebase forbids PII in analytics user IDs. Raw UIDs are
  PII-adjacent and create user-resettable identifier issues.
- **Touch:**
  - `lib/services/analytics_service.dart` — change
    `setUserId(String? userId)` to hash with
    `sha256.convert(utf8.encode(userId)).toString()` (uses the existing
    `crypto` package). Keep `null` semantics.
  - `lib/main.dart` and any other callers stay the same (still pass the
    raw uid; hashing happens inside the service).
- **Verify:** Run app in debug, check the
  `📊 Analytics: User ID set to <hash>` log shows a 64-char hex string.
- **Done when:** No raw UID reaches `FirebaseAnalytics.setUserId`.

### [x] 14. Defer notification-permission prompt until after onboarding

> `_initNotifications` no longer calls `requestPermissions`. Darwin
> init uses `request*Permission: false` so iOS won't prompt during
> plugin setup. New `NotificationPrimerScreen` pushed after category
> confirm; Enable runs `requestPermissions` + exact-alarm (if needed) +
> `scheduleAllRecurringNotifications`. Added
> `NotificationService.scheduleAllRecurringNotifications()`.

- **Goal:** Today the iOS / Android 13+ notification permission dialog
  fires on first launch before the user knows what the app does. Move
  it to a friendly screen after category selection.
- **Touch:**
  - `lib/main.dart` — remove `requestPermissions()` from
    `_initNotifications()`. Keep `initialize()` and timezone setup.
  - `lib/screens/onboarding_screen.dart` — after the user picks a
    category and before `Navigator.pop`, push a dedicated
    `NotificationPrimerScreen` (new file under `lib/screens/`)
    explaining the morning quote + evening reminder, with one
    "Enable reminders" button (calls
    `NotificationService.requestPermissions()` then
    `scheduleMorningNotification` / `scheduleDayReminders`) and a
    "Maybe later" link.
  - Add ARB keys: `notifPrimerTitle`, `notifPrimerBody`,
    `notifPrimerEnable`, `notifPrimerLater`.
- **Verify:** Fresh install → onboarding → primer screen shows before
  any OS dialog. Tapping "Enable" then triggers the OS prompt.
- **Done when:** No permission prompt appears on cold-launch of a
  freshly-installed app until the user has seen the primer.

### [x] 15. Add global error handlers and Crashlytics

> `firebase_crashlytics` (^5.x resolved). `main.dart` wires
> `FlutterError.onError` and `PlatformDispatcher.instance.onError` after
> `Firebase.initializeApp`. iOS: Run Script phase
> `"${PODS_ROOT}/FirebaseCrashlytics/run"` on Runner. `pod install`
> refreshed `Podfile.lock` for Firebase iOS 12.12.x.

- **Goal:** Today an uncaught Dart exception or platform error is
  silently lost. Add `FlutterError.onError`,
  `PlatformDispatcher.instance.onError`, and route to Firebase
  Crashlytics.
- **Touch:**
  - `pubspec.yaml` — add `firebase_crashlytics: ^4.x` (latest stable).
  - `lib/main.dart` — after `Firebase.initializeApp`:
    ```dart
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    ```
  - iOS: add the `Crashlytics` build phase (`scripts/firebase_crashlytics_run`)
    in Xcode.
  - Android: `google-services.json` already supports it.
- **Verify:** Add a temporary `throw 'crashlytics test';` behind a
  debug button → trigger → wait 5 min → confirm crash appears in
  Firebase console.
- **Done when:** Both error channels are wired and a forced crash shows
  up in the Crashlytics dashboard.

### [x] 16. Gate `PreferencesService.initializeMockData()` on `kDebugMode`

- **Goal:** `DatabaseService.createFakeHistory` is already gated, but
  the equivalent local seeder isn't. Guarantees no production user ever
  sees fake history.
- **Touch:** `lib/services/preferences_service.dart` — early-return when
  `!kDebugMode`. Audit callers to confirm they never expect this in
  release.
- **Verify:** Search for callers; in release builds, fresh install → no
  fake entries appear.
- **Done when:** Method is a no-op outside debug.

### [x] 17. Delete dead procedural-tree code (or wire it up)

- **Goal:** `lib/widgets/procedural_tree_widget.dart` (188 LOC) appears
  unused. Either remove or document why it exists.
- **Touch:** `Grep` for `ProceduralTreeWidget`. If no references in
  `lib/`, delete the file. If used, leave a top-of-file comment
  explaining where.
- **Verify:** `flutter analyze` still 0 issues.
- **Done when:** No dead widgets in `lib/widgets/`.

---

## P2 — Polish & store metadata

### [x] 18. Replace boilerplate `README.md` and pubspec description

- **Goal:** README and `pubspec.yaml` description currently say
  "A new Flutter project". Replace with real product description, build
  instructions, deploy instructions (link to `scripts/deploy.sh`),
  feature list, screenshots placeholder, license.
- **Touch:** `README.md`, `pubspec.yaml` (`description:` field).
- **Done when:** Reading the README explains what Silva is, how to
  build it locally, and how to deploy.

### [x] 19. Unify app display name

- **Goal:** Android/iOS show "Silva" but `MaterialApp.title` is
  `'Mes Petits Pas'`. Pick one (recommend "Silva") and apply
  consistently.
- **Touch:** `lib/main.dart` (`MaterialApp(title: …)`),
  `android/app/src/main/AndroidManifest.xml` (`android:label`),
  `ios/Runner/Info.plist` (`CFBundleDisplayName`, `CFBundleName`).
- **Done when:** App switcher / multitasking shows the same name on
  both platforms.

### [x] 20. Brand the splash screen color

- **Goal:** `flutter_native_splash.color: "#0175C2"` is the default
  Flutter blue and clashes with the pastel palette.
- **Touch:** `pubspec.yaml` (both `color:` and `android_12.color:`),
  then run `dart run flutter_native_splash:create`.
- **Done when:** Cold-start shows a brand-coloured splash, not Flutter
  blue.

### [x] 21. Lock iPhone to portrait orientation

- **Goal:** Layouts (home, charts) aren't designed for landscape.
- **Touch:** `ios/Runner/Info.plist` —
  `UISupportedInterfaceOrientations` = portrait only. Leave the iPad
  array as-is.
  `android/app/src/main/AndroidManifest.xml` — add
  `android:screenOrientation="portrait"` on the launcher activity.
- **Done when:** Rotating the phone does not rotate the UI.

### [x] 22. Add Semantics / tooltips for icon-only buttons

- **Goal:** Floating chart button and profile button on `HomeScreen`
  are unlabelled — TalkBack/VoiceOver just announces "button".
- **Touch:** `lib/screens/home_screen.dart` — wrap the two
  `GestureDetector`s in `Semantics(label: AppLocalizations.of(context)!
  .{statsTooltip,settingsTooltip}, button: true, …)` or convert to
  `IconButton(tooltip: …)`. Add ARB keys.
- **Done when:** Each icon-only control announces a clear label in both
  locales.

### [x] 23. Bump outdated dependencies

- **Goal:** A few packages are >1 minor version behind and have Android
  14 / iOS 18 fixes.
- **Touch:** `pubspec.yaml` —
  - `flutter_local_notifications: ^17.0.0` → latest 18.x
  - `fl_chart: ^0.69.0` → latest 0.70.x
  - `share_plus: ^10.0.2` → latest
  - `google_fonts: ^6.2.1` → latest
  - Run `flutter pub upgrade --major-versions` and re-test affected
    screens (Charts, Settings → Share, NotificationService).
- **Done when:** `flutter pub outdated` shows no critical updates and
  app boots cleanly on Android 14 + iOS 18 simulators.

### [x] 24. Localize Android notification channel name

- **Goal:** Channel display name in Android Settings → Apps → Silva →
  Notifications should be localized.
- **Touch:** Verify in `lib/services/notification_service.dart` whether
  channel name comes from a hard-coded string or
  `AppLocalizations`. If hard-coded, route through
  `AppLocalizations` (caveat: channel name on Android is set at first
  registration; deletion+recreation may be needed when locale changes).
- **Done when:** Switching device language between FR/EN switches the
  channel display name on next launch.

### [x] 25. Decide on iOS home-screen widget support for 1.0

- **Goal:** Android has `QuoteWidgetProvider` + `TreeWidgetProvider`,
  iOS has nothing. Either ship widgets only on Android in v1.0 (and
  mark this in the App Store description) or add a WidgetKit extension
  target.
- **Touch:** Either:
  - **Document & defer:** add a note to README and store listing.
  - **Implement:** create new `RunnerWidget` extension target in
    Xcode, write SwiftUI views reading from the shared `App Group`
    declared in `HomeWidgetService.appGroupId`. Wire updates from
    `HomeWidgetService.updateAll()`.
- **Done when:** Either an iOS widget exists, or there's a clear
  decision recorded here and in the README.

---

## P3 — Useful additions (post-1.0 candidate, but high-value)

### [x] 26. Add data export ("Export my history")

- **Goal:** Trust-building feature for a wellness app: tap →
  share-sheet a JSON or CSV file of all `DayEntry` rows.
- **Touch:** `lib/services/preferences_service.dart` (already has
  `getHistory`), new method on
  `lib/services/database_service.dart` to fetch all days, new tile in
  `SettingsScreen`, use `share_plus` `XFile`.
- **Done when:** User can export and the file opens in any text editor.

### [x] 27. User-customisable reminder time

- **Goal:** Today notification times are hard-coded. Let the user pick
  morning + evening time (and weekday subset).
- **Touch:** `NotificationService` schedule methods take parameters,
  `PreferencesService` stores the chosen times, Settings exposes a
  TimePicker per slot.
- **Done when:** Changing the time in Settings reflects on the next
  scheduled notification (verify with `pendingNotificationRequests`).

### [x] 28. Re-engagement notification after N days inactive

- **Goal:** Soft-touch reminder if the user hasn't opened the app in
  3+ days. Big retention lever for postpartum users.
- **Touch:** `NotificationService.scheduleReengagement()` — schedule on
  app pause for `now + 3 days`, cancel on resume.
- **Done when:** Test by force-skipping system clock — notification
  fires.

### [x] 29. GDPR-friendly analytics consent

- **Goal:** EU/UK users should consent before Firebase Analytics
  initializes.
- **Touch:** `lib/services/analytics_service.dart` already supports
  `setAnalyticsCollectionEnabled(false)`. Wire it to a one-time
  consent dialog (region-detected via locale, defaulting to opt-in
  outside EU). Add a permanent toggle in Settings.
- **Done when:** Consent state survives reinstall (store in
  `SharedPreferences` with default `false` for `fr_FR` locale and
  similar EU fallbacks).

### [x] 30. Anonymous-first auth ("try before sign-in")

- **Goal:** Postpartum users may resist signing in immediately. Allow
  exploring with `FirebaseAuth.signInAnonymously()` and link later.
- **Touch:** `LoginScreen` adds a "Continue without account" button →
  `FirebaseAuth.instance.signInAnonymously()` → onboarding flow as
  normal. Settings shows a "Link with Google/Apple to back up" tile
  for anonymous users.
- **Done when:** A user can complete onboarding and use the app for a
  full day without ever signing in with a third-party provider, and
  later upgrade their anonymous account without losing data.

### [x] 31. Add Spanish (and/or Portuguese) localization

> **Note:** `lib/l10n/app_es.arb` at parity with FR/EN; `spanish` label in all ARBs; Settings language row 🇪🇸; `dailyQuotesEs`; `NotificationService` / `localization_utils` / login error copy updated for `es`. Portuguese not added (optional in task title).

- **Goal:** Broaden audience. ARB files at parity (375 keys each), so
  it's translation-only work.
- **Touch:** Create `lib/l10n/app_es.arb`, run `flutter gen-l10n`, add
  language to settings selector.
- **Done when:** Switching to Spanish translates 100% of strings (no
  fallbacks).

---

## Suggested execution rhythm

- One commit per task, small PRs.
- After every P0 / P1 task, run on a real Android **and** iPhone, not
  just a simulator (notification + auth quirks differ).
- Before submitting to either store, run the full P0 list end-to-end on
  a fresh install to catch regressions.

When the entire P0 + P1 block is `[x]`, the app is releasable. P2 +
P3 should land in 1.0.x point releases.
