<p align="center">
  <img src="https://media.onesignal.com/cms/Website%20Layout/logo-red.svg"/>
</p>

### OneSignal Flutter SDK [![Build Status](https://travis-ci.org/OneSignal/OneSignal-Flutter-SDK.svg?branch=master)](https://travis-ci.org/OneSignal/OneSignal-Flutter-SDK)

---

#### ⚠️ Migration Advisory for current OneSignal customers

Our new [user-centric APIs and v5.x.x SDKs](https://onesignal.com/blog/unify-your-users-across-channels-and-devices/) offer an improved user and data management experience. However, they may not be at 1:1 feature parity with our previous versions yet.

If you are migrating an existing app, we suggest using iOS and Android’s Phased Rollout capabilities to ensure that there are no unexpected issues or edge cases. Here is the documentation for each:

- [iOS Phased Rollout](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/)
- [Google Play Staged Rollouts](https://support.google.com/googleplay/android-developer/answer/6346149?hl=en)

If you run into any challenges or have concerns, please contact our support team at support@onesignal.com

---

[OneSignal](https://onesignal.com/) is a free email, sms, push notification, and in-app message service for mobile apps. This SDK makes it easy to integrate your Flutter iOS and/or Android apps with OneSignal.

<p align="center"><img src="https://app.onesignal.com/images/android_and_ios_notification_image.gif" width="500" alt="Flutter Notification"></p>

#### Installation
See the [Setup Guide](https://documentation.onesignal.com/docs/flutter-sdk-setup) for setup instructions.

#### iOS: Swift Package Manager only

The plugin supports iOS only through Swift Package Manager and requires Flutter 3.44 or newer, where Swift Package Manager is on by default. CocoaPods is no longer supported, because CocoaPods trunk became read-only on December 2, 2026 and new OneSignal iOS SDK versions are no longer published there.

To migrate an existing app:

1. Upgrade to Flutter 3.44 or newer. If you turned Swift Package Manager off, turn it back on with `flutter config --enable-swift-package-manager` and remove any `enable-swift-package-manager: false` setting from your `pubspec.yaml`.
2. Remove every `OneSignalXCFramework` pod from your `Podfile`, including any in a Notification Service Extension or Live Activity widget target.
   - If other plugins still need CocoaPods, run `pod install` in `ios/`.
   - If nothing else needs CocoaPods, run `pod deintegrate` in `ios/` and delete the `Podfile` and `Podfile.lock`.
3. If you have a Notification Service Extension or Live Activity widget, add the `https://github.com/OneSignal/OneSignal-XCFramework` package in Xcode with the rule **Up to Next Major Version** from `5.8.1`. The plugin pins an exact version in its `Package.swift`, and this range lets Xcode resolve to that pin, so plugin updates don't require changing it. Link `OneSignalExtension` to the extension target and `OneSignalFramework` to the widget target.
4. Run `flutter build ios` (or `flutter run`). Flutter adds the plugin's Swift package to your Xcode project.

#### Excluding optional native modules

If your app does not use `OneSignal.Location` or `OneSignal.InAppMessages`, you can exclude those native OneSignal modules from iOS and Android builds.

| Environment variable | Excludes | Behavior when excluded |
| --- | --- | --- |
| `ONESIGNAL_DISABLE_LOCATION` | Location module | `OneSignal.Location` calls are ignored on Android, and `OneSignal.Location.isShared()` returns `false`. |
| `ONESIGNAL_DISABLE_IN_APP_MESSAGES` | In-app messages module, including its web view | `OneSignal.InAppMessages` calls are ignored, no in-app messages are shown, and `OneSignal.InAppMessages.getPaused()` returns `true`. |

For Swift Package Manager and Android Gradle builds, set the variable to `true`
in the environment before resolving or building. The value is case-insensitive,
and `1` is also accepted. The variables can be combined.

In GitHub Actions, you can set them once at the job or step level so Swift
Package Manager and Gradle builds inherit them:

```yaml
env:
  ONESIGNAL_DISABLE_LOCATION: true
  ONESIGNAL_DISABLE_IN_APP_MESSAGES: true
```

##### Applying the change (clearing cached packages)

The environment variables are only read when dependencies are **resolved**, and
each platform caches the resolved set. If you change a variable on an existing
project, you must clear the relevant cache and re-resolve in a shell where the
variable is exported. Otherwise a stale build can keep (or drop) a module
regardless of the new value.

The commands below set both variables. Keep only the ones your app needs.

> [!IMPORTANT]
> When using Xcode or Android Studio, launch the IDE from a terminal that has
> the variables exported. An IDE launched from the Dock/Finder does not inherit
> variables set only in your shell profile.

Swift Package Manager:

```sh
flutter clean
rm -rf ios/.build
rm -rf ~/Library/Caches/org.swift.swiftpm ~/Library/Developer/Xcode/DerivedData/*
ONESIGNAL_DISABLE_LOCATION=true ONESIGNAL_DISABLE_IN_APP_MESSAGES=true flutter build ios
```

In Xcode, you can instead use **File → Packages → Reset Package Caches** (with
the variables exported), then build.

Android Gradle (Gradle re-reads the variables on each configuration, so a clean
build is usually enough):

```sh
ONESIGNAL_DISABLE_LOCATION=true ONESIGNAL_DISABLE_IN_APP_MESSAGES=true flutter build apk
```

On CI, key any DerivedData / SwiftPM / Gradle caches on the values of these
variables (or skip restoring them for builds that exclude modules) so a restored
cache does not resurrect an excluded module.

#### Change Log
See this repository's [release tags](https://github.com/onesignal/onesignal-flutter-sdk/releases) for a complete change log of every released version.

#### Support
Please visit this repository's [Github issue tracker](https://github.com/onesignal/onesignal-flutter-sdk/issues) for feature requests and bug reports related specificly to the SDK.
For account issues and support please contact OneSignal support from the [OneSignal.com](https://onesignal.com) dashboard.

#### Demo Project
To make things easier, we have published a demo project in the [`examples/demo`](examples/demo) folder of this repository.

#### Supports: 
* iOS 15 and newer
* Tested from Android 4.0.3 (API level 15) to Android 12.0 (31)
