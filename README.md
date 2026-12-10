# <a href="https://onesignal.com"><img src="https://raw.githubusercontent.com/OneSignal/sdk-shared/main/assets/onesignal_logo_icon.png" alt="OneSignal" height="32" align="absmiddle"></a> OneSignal Flutter SDK

[![pub package](https://img.shields.io/pub/v/onesignal_flutter.svg)](https://pub.dev/packages/onesignal_flutter)

The [Flutter](https://flutter.dev/) plugin for [OneSignal](https://onesignal.com/), providing push notifications, in-app messaging, live activities, and more.

## Install

```bash
flutter pub add onesignal_flutter
```

See the [Setup Guide](https://documentation.onesignal.com/docs/flutter-sdk-setup) for credentials and native project configuration.

### iOS: Swift Package Manager recommended

CocoaPods trunk became read-only on December 2, 2026, so new OneSignal iOS SDK versions are published only through Swift Package Manager. CocoaPods installs still work but stay on OneSignal iOS SDK 5.8.1 and will not receive iOS fixes or features. CocoaPods support will be removed in the next major release.

Swift Package Manager is on by default in Flutter 3.44 and newer. To migrate an existing CocoaPods app:

1. Turn on Swift Package Manager if it's off: run `flutter config --enable-swift-package-manager` and remove any `enable-swift-package-manager: false` setting from your `pubspec.yaml`.
2. Remove every `OneSignalXCFramework` pod from your `Podfile`, including any in a Notification Service Extension or Live Activity widget target. If nothing else needs CocoaPods, run `pod deintegrate` in `ios/` and delete the `Podfile` and `Podfile.lock`; otherwise run `pod install`.
3. If you have a Notification Service Extension or Live Activity widget, add the `https://github.com/OneSignal/OneSignal-XCFramework` package in Xcode with the rule **Up to Next Major Version** from `5.8.1`: `OneSignalExtension` for the extension and `OneSignalFramework` for the widget.
4. Run `flutter build ios` or `flutter run`.

## Excluding optional native modules

If your app does not use `OneSignal.Location` or `OneSignal.InAppMessages`, you can exclude those native OneSignal modules from iOS and Android builds.

| Environment variable                | Excludes               | Behavior when excluded                                                                                   |
| ----------------------------------- | ---------------------- | -------------------------------------------------------------------------------------------------------- |
| `ONESIGNAL_DISABLE_LOCATION`        | Location module        | `OneSignal.Location` calls are ignored and `isShared()` returns `false` on Android.                      |
| `ONESIGNAL_DISABLE_IN_APP_MESSAGES` | In-app messages module | `OneSignal.InAppMessages` calls are ignored, no in-app messages display, `arePaused()` returns `true`.   |

Set the variable to `true` in the environment before resolving or building native dependencies. The value is case-insensitive, and `1` is also accepted. The variables can be combined.

```bash
ONESIGNAL_DISABLE_LOCATION=true flutter build ios
ONESIGNAL_DISABLE_LOCATION=true flutter build apk
```

In GitHub Actions, set them once at the job or step level so Swift Package Manager and Gradle builds inherit them:

```yaml
env:
  ONESIGNAL_DISABLE_LOCATION: true
  ONESIGNAL_DISABLE_IN_APP_MESSAGES: true
```

### Applying the change

The environment variables are read when native dependencies are resolved. If you change a variable in an existing project, clear the relevant cache and re-resolve in a shell where the variable is exported.

> [!IMPORTANT]
> When using Xcode or Android Studio, launch the IDE from a terminal that has the variables exported. An IDE launched from the Dock/Finder does not inherit variables set only in your shell profile.

Swift Package Manager:

```bash
flutter clean
rm -rf ios/.build ~/Library/Caches/org.swift.swiftpm ~/Library/Developer/Xcode/DerivedData/*
ONESIGNAL_DISABLE_LOCATION=true flutter build ios
```

In Xcode, you can instead use **File -> Packages -> Reset Package Caches** with the variable exported, then build.

Android Gradle re-reads the variables on each configuration, so a clean build is usually enough.

On CI, key any DerivedData, SwiftPM, or Gradle caches on the values of these variables so a restored cache does not resurrect an excluded module.

## Usage

```dart
import 'package:onesignal_flutter/onesignal_flutter.dart';

await OneSignal.initialize('YOUR_ONESIGNAL_APP_ID');
await OneSignal.Notifications.requestPermission(true);
```

See [`examples/demo`](examples/demo) for a full working example.

## API

See the [Client SDK Reference](https://documentation.onesignal.com/docs/sdk-reference) for all available methods.

## Support

- Change log: [releases](https://github.com/OneSignal/OneSignal-Flutter-SDK/releases)
- SDK bugs and feature requests: [GitHub issues](https://github.com/OneSignal/OneSignal-Flutter-SDK/issues)
- Account issues: contact support from the [OneSignal dashboard](https://onesignal.com)
