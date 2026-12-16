# OneSignal Flutter Sample App - Build Guide

This document extends the shared build guide with Flutter-specific details.

**Read the shared guide first:**
https://raw.githubusercontent.com/OneSignal/sdk-shared/refs/heads/main/demo/build.md

Replace `{{PLATFORM}}` with `Flutter` everywhere in that guide. Everything below either overrides or supplements sections from the shared guide.

---

## Project Setup

Create a new Flutter project at `examples/demo/` (relative to the SDK repo root).

- Dart 3+ with null safety
- Material 3 theming with `ColorScheme.fromSeed`
- Use `const` constructors wherever possible for performance
- Reference the OneSignal Flutter SDK via path dependency:
  ```yaml
  onesignal_flutter:
    path: ../onesignal_flutter
  ```

App bar logo: render via `flutter_svg` with `centerTitle: true` on `AppBar`.

App icon generation:
```bash
dart run flutter_launcher_icons
rm assets/onesignal_logo_icon_padded.png
```

### Dependencies (pubspec.yaml)

```yaml
dependencies:
  flutter:
    sdk: flutter
  onesignal_flutter:
    path: ../onesignal_flutter
  provider: ^6.1.0
  shared_preferences: ^2.3.0
  http: ^1.2.0
  url_launcher: ^6.2.0
  flutter_svg: ^2.0.0
  flutter_dotenv: ^5.2.1

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^5.0.0
  flutter_launcher_icons: ^0.14.3

flutter_launcher_icons:
  android: true
  ios: true
  remove_alpha_ios: true
  image_path: "assets/onesignal_logo_icon_padded.png"
  adaptive_icon_background: "#FFFFFF"
  adaptive_icon_foreground: "assets/onesignal_logo_icon_padded.png"
```

`assets/onesignal_logo_icon_padded.png` is referenced in `pubspec.yaml` but is not checked in -- it is generated via `flutter_launcher_icons` from `assets/onesignal_logo.svg`. Remove the generated PNG after icon generation if desired.

### Environment variables

- `flutter_dotenv` loads `env/.env` from the `pubspec.yaml` `assets:` block (the `env/` folder is listed alongside `assets/onesignal_logo.svg`). `env/` is tracked with a `.gitkeep` so the build works without `env/.env`; `env/.env` itself is gitignored.
- `ONESIGNAL_APP_ID` -- OneSignal app id. Optional; `main.dart` falls back to `1154c350-e715-4b71-a58b-1b84b6745baa` when unset or empty.
- `ONESIGNAL_API_KEY` -- REST API key used by `OneSignalApiService` for Live Activity update/end and notification sends.
- `ONESIGNAL_ANDROID_CHANNEL_ID` -- optional Android notification channel id used by the REST send paths.
- The JWT UI (the Login dialog's JWT field, Update User JWT) always shows; this demo has no `SHOW_JWT` flag. Login With Profile isn't available yet.
- `lib/config.dart` also holds `defaultAppId` and `resolveAppId()`. `AppViewModel.usesDefaultAppId` shows the App section's guidance banner only for the shared default app.

### Fonts

Google Sans Flex ships as four static TTFs in `assets/fonts/` (copied from the native Android demo), registered under the `GoogleSansFlex` family in `pubspec.yaml`, with the OFL license at `assets/licenses/GoogleSansFlex-OFL.txt`. `AppTheme.light` sets it as the theme font, so every `Text` inherits it, including the Log View.

### Theme types

- `lib/theme.dart` exports `AppSpacing`, `AppColors` (the styles.md tokens), `AppText` (the styles.md text scale), and `AppTheme` alongside the `AppSnackBar` extension on `BuildContext`.
- Buttons are `PrimaryButton` and `SecondaryButton` in `lib/widgets/action_button.dart`, both `TextButton`s with an explicit `ButtonStyle`: 40 tall, `MaterialTapTargetSize.shrinkWrap` so they carry no vertical margin, and a 12% black press overlay.
- Card rows use `CardRow` / `CardKvRow` in `lib/widgets/card_kv_row.dart`. `CardKvRow(copyable: true)` adds the copy button on the App ID, External ID and Push ID rows.
- `AppTheme.light` is the Material 3 `ThemeData` applied to `MaterialApp`.

---

## State Management

Use **Provider** for dependency injection and **ChangeNotifier** for reactive state.

- `ChangeNotifierProvider<AppViewModel>` at the root widget tree in `main.dart`
- `AppViewModel extends ChangeNotifier` holds all UI state as private fields with public getters
- Exposes action methods that update state and call `notifyListeners()`
- Receives `OneSignalApiService` and `PreferencesService` via constructor injection
- Initialize OneSignal SDK before `runApp()`
- Section widgets read the viewmodel via `context.watch<AppViewModel>()` (for rebuilds) or `context.read<AppViewModel>()` (one-shot, for callbacks). No `Consumer`/`Selector` usage anywhere in `lib/`.
- SDK calls (`OneSignal.User.*`, `OneSignal.Notifications.*`, `OneSignal.InAppMessages.*`, etc.) are invoked directly from `AppViewModel`. There is no repository wrapper.

### REST client

- `OneSignalApiService` is a plain Dart class (not a `ChangeNotifier`) that owns the OneSignal REST API calls -- send notification, fetch user, Live Activity update/end.

### Persistence

- `PreferencesService` wraps `SharedPreferences`
- In-memory lists use `List<MapEntry<String, String>>` for triggers, aliases, tags
- Triggers list (`triggersList`) is NOT persisted to `SharedPreferences`
- After fetching the user from the REST API, merge results into existing in-memory lists (`_mergePairs` for tag/alias maps, `_mergeUnique` for emails/SMS) so locally-added entries that have not yet round-tripped through the API are preserved. Refetches merge too: writes held while the JWT was invalid can still be queued when the GET returns, and replacing would drop them until the next login. A server value wins for an existing key, and a refetch never drops a row the server stopped returning; a switch to another user clears the lists first.

### SDK State Restoration

In `main.dart`, restore SDK state from `SharedPreferences` cache BEFORE `initialize`:
```dart
OneSignal.Debug.setLogLevel(OSLogLevel.verbose);
OneSignal.consentRequired(prefs.consentRequired);
OneSignal.consentGiven(prefs.privacyConsent);
await OneSignal.initialize(appId);
```

Then AFTER initialize:
```dart
OneSignal.LiveActivities.setupDefault(
  options: LiveActivitySetupOptions(
    enablePushToStart: true,
    enablePushToUpdate: true,
  ),
);
OneSignal.InAppMessages.paused(prefs.iamPaused);
```

`main.dart` also registers listeners before `runApp()`:
- IAM: `addWillDisplayListener`, `addDidDisplayListener`, `addWillDismissListener`, `addDidDismissListener`, `addClickListener`
- Notifications: `addClickListener`, `addForegroundWillDisplayListener` (calls `event.notification.display()`)
- `TooltipHelper().init()` fetches tooltip content in the background.
- `appId` comes from `ONESIGNAL_APP_ID` in `env/.env`, falling back to `1154c350-e715-4b71-a58b-1b84b6745baa`.

The SDK keeps the external ID and location shared across launches, so the demo does not store them. In `AppViewModel.loadInitialState(appId)`, read those from the SDK and the rest from `_prefs`:
```dart
_consentRequired = _prefs.consentRequired;
_privacyConsentGiven = _prefs.privacyConsent;
_iamPaused = _prefs.iamPaused;
_language = _prefs.language;

_externalUserId = await OneSignal.User.getExternalId();
_locationShared = await OneSignal.Location.isShared();
```

iOS reports no external ID while consent is required and not given, so it is read again when consent is given or no longer required. Push subscription id, opted-in flag, token, and permission are also read from the live SDK state, and the OneSignal ID is fetched via `OneSignal.User.getOnesignalId()`. `PreferencesService` keeps an external ID only to record which user the cached JWT belongs to. Don't call `OneSignal.login(...)` on launch: native persists the external ID and its token, and passing a just-invalidated token would put it back.

### Observers

Register in `AppViewModel`:
```dart
OneSignal.User.pushSubscription.addObserver(...)
OneSignal.Notifications.addPermissionObserver(...)
OneSignal.User.addObserver(...)
OneSignal.User.addJwtInvalidatedListener(...)
```

The JWT invalidated listener only logs `JWT invalidated: {externalId}` and clears the cached JWT for the logged-in user; the tester recovers with Update User JWT.

### Identity Verification
- Login and Update User JWT both use `UserJwtDialog` (External User Id plus a multi-line JWT field). The login JWT is optional; a blank one is passed as null.
- Login writes the external ID and JWT to `PreferencesService` before calling `OneSignal.login`, because the User observer can fire before login returns and its fetch reads them back. If login throws, the previous values are restored.
- Every login, Update User JWT for the logged-in user, the User observer and the initial load call `fetchUserDataFromApi`, the only place that sets and clears the loading state. A same-user login without a JWT keeps the cached one, as native keeps its token. The fetch skips the GET when native's external ID differs from the cached one (without privacy consent native ignores `login`), and when there is no JWT and no OneSignal ID yet.
- The User observer refetches only when the (OneSignal ID, external ID) pair changes. Logout and a switch to another user forget the last pair, since native can report the same pair again for the next login (Android replaces the user on logout without a user change).
- The JWT from Login and Update User JWT is cached in `PreferencesService` for the user fetch, which uses `GET /users/by/external_id/{id}` with `Authorization: Bearer` when a JWT is cached. Logout clears it. The signed lookup needs no OneSignal ID, so a returning user with a JWT loads even when iOS sends no user change. A 404 from it (Create User still held) is logged as info, and the User observer fetches once native sends it.
- An email or SMS removed right after a login with a JWT, before native has fetched the user, can still be on the server: the signed GET can list it before native's subscription store has it, and native skips removing a subscription it does not have. A refetch cannot tell this apart from a normal remove the server has not processed yet.
- Fetch failures go to the on-screen log via `LogService.error`, naming the lookup used (`external_id {id}` or `onesignal_id {id}`) and the status code or error. The bearer token is never logged.

---

## Flutter-Specific UI Details

### Notification Permission
- Wraps the call in `WidgetsBinding.instance.addPostFrameCallback` inside `initState()` (`home_screen.dart` lines ~39-41) so the prompt fires after the first frame.

### Loading State
- No global loading overlay. `vm.isLoading` is passed to `PairList(loading: ...)` in **aliases**, **emails**, **sms**, and **tags** sections only. `user_section.dart` has no loading UI.
- The viewmodel uses a request-sequence counter (`_fetchSequence`) so stale REST results are dropped when a newer fetch is already in flight.

### Push Status
- The Push section shows a read-only **Status** row above the **Opted In** toggle: `Subscribed` when `pushSubscription.optedIn` is true, notification permission is granted, and a push token is present; otherwise `Unsubscribed`. `AppViewModel.isPushSubscribed` derives this from the push subscription and permission observers.

### Language
- The User section has a **Language** dropdown (`Device Default` plus the shared language list) after External ID. The selection is cached in `PreferencesService`. Logout and every login (same user or different) reset the picker to `Device Default` locally (clear the cached value and UI state) without calling `OneSignal.User.setLanguage`, since `''` would send the device language and overwrite the user's backend value.
- Selecting `Device Default` in the picker calls `OneSignal.User.setLanguage('')`, which the native SDK resolves to the device language.
- `DropdownButton` sizes itself to its widest option, so set `alignment: AlignmentDirectional.centerEnd` to keep the selected value next to the arrow, and `menuMaxHeight` so the open menu doesn't cover the screen.

### SnackBar Messages
- `AppSnackBar` extension on `BuildContext` defined in `lib/theme.dart` exposes `context.showSnackBar(message)`.
- The extension calls `ScaffoldMessenger.of(this)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(message), duration: _toastDuration))` for replace-on-show behavior.
- Duration is the file-private constant `const Duration _toastDuration = Duration(seconds: 3);` in `theme.dart`.
- Section widgets call `context.showSnackBar(...)` from button callbacks, guarded by `if (context.mounted)`. Only Outcomes, Custom Events, Location check, and the copy buttons trigger snackbars; everything else uses `debugPrint(...)`. Outcomes and Custom Events call synchronous viewmodel methods then show the snackbar (no `await` on the SDK). Only Location's `CHECK LOCATION SHARED` button truly awaits (`vm.checkLocationShared()`) before showing the result.
- The `ChangeNotifier` / viewmodel must not hold snackbar state or expose snackbar messages.
- The copy buttons skip the snackbar on Android 13+, where the OS shows its own clipboard preview. Flutter has no SDK-version API, so `MainActivity` answers `sdkInt` on the `com.onesignal.sdkdemo/device` method channel.

### Dialogs
- The home screen widget owns layout + the tooltip dialog only. Tooltip presentation is via a private method `_showTooltipDialog(BuildContext, String key)` on the home state (`home_screen.dart` line ~44), wired to each section through an `onInfoTap` callback. No `_activeTooltipKey` field, no `ChangeNotifier` involvement.
- Section action dialogs call `showDialog<T>(context: context, builder: ...)` inline inside each button's `onPressed` handler (see `aliases_section.dart`, `outcomes_section.dart`) and `await` the typed result. Only `HomeScreen` has a private `_show*Dialog` method, and only for the tooltip. No `*Open` booleans are required because Flutter presents dialogs imperatively; the awaited result drives the SDK call + optional `context.showSnackBar(...)`.
- Shared dialog widgets live in `lib/widgets/dialogs.dart` (or `lib/widgets/dialogs/`). Reuse the single `SingleInputDialog` widget for any one-field input (takes `title`, `fieldLabel`, `confirmLabel`, `semanticsLabel`) -- do not create per-screen one-field dialogs.
- All dialogs build on `AppDialog`, a scrollable `AlertDialog` anchored to the top below the safe area with the styles.md paddings, and `DialogAction` for the action row (`DialogAction.cancel` is osGrey700). Radio and checkbox rows (`OutcomeDialog`, `MultiSelectRemoveDialog`) are compact rows with the whole row tappable; the checkbox keeps the `remove_checkbox_{key}` identifier. `TextEditingController`s are disposed in the dialog's `StatefulWidget`. JSON parsing via `jsonDecode` returns `Map<String, dynamic>` for Track Event.
- `dialogs.dart` also defines `PairInputDialog`, `MultiPairInputDialog`, `OutcomeDialog`, `TrackEventDialog`, `CustomNotificationDialog`, and `TooltipDialog` beyond `SingleInputDialog` and `MultiSelectRemoveDialog`.
- The viewmodel must not hold dialog visibility flags or dialog input drafts.

### Live Activities (iOS only)
- `LiveActivitiesSection` is rendered only when `defaultTargetPlatform == TargetPlatform.iOS` (`home_screen.dart` line ~118).
- `OneSignal.LiveActivities.setupDefault(options: LiveActivitySetupOptions(enablePushToStart: true, enablePushToUpdate: true))` is called in `main.dart` after `OneSignal.initialize`.
- REST update/end is performed via `OneSignalApiService` using `ONESIGNAL_API_KEY`. The update/end buttons are disabled when `vm.hasApiKey` is false.
- While an update is in flight, `isLaUpdating` disables the update button rather than showing a spinner (`live_activities_section.dart`).
- Native sources live at `ios/OneSignalWidget/` (Live Activity widget extension) and `ios/OneSignalNotificationServiceExtension/`.

---

## iOS native config

- `ios/Runner/Info.plist` includes:
  - `NSSupportsLiveActivities` (enables ActivityKit-backed Live Activities).
  - Location usage strings (`NSLocationWhenInUseUsageDescription`, etc.).
  - `UIBackgroundModes` containing `remote-notification` for silent push handling.

---

## File Structure

```
examples/demo/
├── lib/
│   ├── main.dart
│   ├── config.dart
│   ├── theme.dart
│   ├── models/
│   │   ├── user_data.dart
│   │   ├── notification_type.dart
│   │   └── in_app_message_type.dart
│   ├── services/
│   │   ├── onesignal_api_service.dart
│   │   ├── preferences_service.dart
│   │   └── tooltip_helper.dart
│   ├── viewmodels/
│   │   └── app_viewmodel.dart
│   ├── screens/
│   │   ├── home_screen.dart
│   │   └── secondary_screen.dart
│   └── widgets/
│       ├── section_card.dart
│       ├── toggle_row.dart
│       ├── action_button.dart
│       ├── card_kv_row.dart
│       ├── app_text_field.dart
│       ├── list_widgets.dart
│       ├── dialogs.dart
│       └── sections/
│           ├── app_section.dart
│           ├── user_section.dart
│           ├── push_section.dart
│           ├── send_push_section.dart
│           ├── in_app_section.dart
│           ├── send_iam_section.dart
│           ├── aliases_section.dart
│           ├── emails_section.dart
│           ├── sms_section.dart
│           ├── tags_section.dart
│           ├── outcomes_section.dart
│           ├── triggers_section.dart
│           ├── custom_events_section.dart
│           ├── live_activities_section.dart
│           └── location_section.dart
├── assets/
│   ├── onesignal_logo.svg
│   ├── fonts/
│   └── licenses/
├── android/
│   └── app/
│       └── build.gradle.kts
├── ios/
│   ├── OneSignalWidget/
│   └── OneSignalNotificationServiceExtension/
├── env/
│   └── .env (gitignored)
└── pubspec.yaml
```

---

## Flutter Best Practices

- **const constructors** on all stateless widgets and immutable data classes
- **Provider** for dependency injection, avoiding global mutable state
- **Single responsibility** per file: one widget/class per file, sections split into their own files
- **TextEditingController disposal** in all StatefulWidgets
- **Keys** on list items via `ValueKey` for efficient rebuilds
- **Semantics** widgets for accessibility and Appium test automation
- **Immutable state** where possible; lists exposed as unmodifiable views from the ViewModel
- **Material 3** theming with `ColorScheme.fromSeed`
- **Scoped rebuilds** via `context.watch<AppViewModel>()` in `build`, `context.read<AppViewModel>()` in callbacks
- **No platform channels needed** since the OneSignal Flutter SDK handles all bridging

---

## Sibling examples

- `examples/demo_pods/` exists alongside the pub-based `examples/demo/` in the SDK repo. It is a separate sample whose dependency wiring differs from `demo/`.
