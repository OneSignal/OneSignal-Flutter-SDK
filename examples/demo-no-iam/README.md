# OneSignal No-IAM Demo

Minimal Flutter app for verifying OneSignal push without linking the native
in-app messages module.

## Why This Exists

Some apps use OneSignal for push notifications but do not use
`OneSignal.InAppMessages`. The in-app messages module includes a web view, and
App Review has flagged apps for it. Building with
`ONESIGNAL_DISABLE_IN_APP_MESSAGES=true` leaves the module out.

This demo shows the no-IAM configuration works in a small app:

- push initialization and notification permission requests still work
- the native in-app messages module is excluded from the build
- `OneSignal.InAppMessages` calls complete without errors, and `getPaused()`
  returns `true`

## Setup

The demo runs on the shared OneSignal demo app (`1154c350-e715-4b71-a58b-1b84b6745baa`) without any setup. To use your own app, copy `.env.example` to `env/.env` (gitignored) and set `ONESIGNAL_APP_ID`:

```sh
cp .env.example env/.env
```

## Running

Run with the helper script so Flutter resolves native dependencies with
`ONESIGNAL_DISABLE_IN_APP_MESSAGES=true`:

```sh
./run.sh -d ios
./run.sh -d android
```

If you build from Xcode, Android Studio, or `flutter build` directly, set
`ONESIGNAL_DISABLE_IN_APP_MESSAGES=true` in that environment too.

If you switch an existing checkout between flag values, clear cached packages and
rebuild with only the in-app messages flag set, so location stays included:

```sh
# iOS
flutter clean
rm -rf ios/.build
rm -rf ~/Library/Caches/org.swift.swiftpm ~/Library/Developer/Xcode/DerivedData/*
ONESIGNAL_DISABLE_IN_APP_MESSAGES=true flutter build ios

# Android
ONESIGNAL_DISABLE_IN_APP_MESSAGES=true flutter build apk
```

The iOS project includes a `OneSignalNotificationServiceExtension` and a
`OneSignalWidgetExtension` using Swift Package Manager. On iOS 16.2 or newer,
use the app's **Start Live Activity** button to launch the sample widget.

## App Code

`lib/main.dart` initializes OneSignal, requests notification permission, and
sends a test notification without calling `OneSignal.InAppMessages` during
normal app flow. The **Test In-App Message Calls** button calls the trigger and
pause APIs to confirm they complete safely without the module.
