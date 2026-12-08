<p align="center">
  <img src="https://media.onesignal.com/cms/Website%20Layout/logo-red.svg"/>
</p>

### OneSignal Flutter SDK [![Build Status](https://travis-ci.org/OneSignal/OneSignal-Flutter-SDK.svg?branch=master)](https://travis-ci.org/OneSignal/OneSignal-Flutter-SDK)

---

[OneSignal](https://onesignal.com/) is a free email, sms, push notification, and in-app message service for mobile apps. This SDK makes it easy to integrate your Flutter iOS and/or Android apps with OneSignal.

<p align="center"><img src="https://app.onesignal.com/images/android_and_ios_notification_image.gif" width="500" alt="Flutter Notification"></p>

#### Installation
See the [Setup Guide](https://documentation.onesignal.com/docs/flutter-sdk-setup) for setup instructions.

#### iOS: CocoaPods is deprecated, switch to Swift Package Manager

CocoaPods trunk became read-only on December 2, 2026, so new OneSignal iOS SDK versions are published only through Swift Package Manager. CocoaPods installs of this plugin stay on OneSignal iOS SDK 5.8.1 and won't get newer iOS fixes or features. CocoaPods support will be removed in the next major release.

Swift Package Manager is on by default in Flutter 3.44 and newer. To migrate an existing app:

1. Turn on Swift Package Manager if it's off: run `flutter config --enable-swift-package-manager` and remove any `enable-swift-package-manager: false` setting from your `pubspec.yaml`.
2. Remove every `OneSignalXCFramework` pod from your `Podfile`, including any in a Notification Service Extension or Live Activity widget target.
   - If other plugins still need CocoaPods, run `pod install` in `ios/`.
   - If nothing else needs CocoaPods, run `pod deintegrate` in `ios/` and delete the `Podfile` and `Podfile.lock`.
3. If you have a Notification Service Extension or Live Activity widget, add the `https://github.com/OneSignal/OneSignal-XCFramework` package in Xcode with the rule **Up to Next Major Version** from `5.8.1`. The plugin pins an exact version in its `Package.swift`, and this range lets Xcode resolve to that pin, so plugin updates don't require changing it. Link `OneSignalExtension` to the extension target and `OneSignalFramework` to the widget target.
4. Run `flutter build ios` (or `flutter run`). Flutter adds the plugin's Swift package to your Xcode project.

#### Disabling OneSignal Location

If your app does not use `OneSignal.Location`, you can exclude the native OneSignal location module from iOS and Android builds.

For Swift Package Manager, CocoaPods, and Android Gradle builds, set
`ONESIGNAL_DISABLE_LOCATION=true` in the environment before resolving or
building. The value is case-insensitive, and `1` is also accepted.

In GitHub Actions, you can set it once at the job or step level so Swift Package
Manager, CocoaPods, and Gradle builds inherit it:

```yaml
env:
  ONESIGNAL_DISABLE_LOCATION: true
```

With the location module disabled, calls to `OneSignal.Location` are ignored on Android and `OneSignal.Location.isShared()` returns `false`.

##### CocoaPods (deprecated): app extension targets

CocoaPods only builds `OneSignalXCFramework` once when **every** target in your
Podfile resolves the same set of subspecs. If the sets differ, it creates one
pod variant per set, and each variant tries to write the same extracted
framework, which fails the build with:

```
error: Multiple commands produce '.../XCFrameworkIntermediates/OneSignalXCFramework/OneSignalCore/OneSignalCore.framework'
```

With location disabled the plugin resolves `OneSignalXCFramework/OneSignal` and
`OneSignalXCFramework/OneSignalInAppMessages`, so every Notification Service
Extension or Widget Extension target must declare those same two subspecs:

```ruby
target 'OneSignalNotificationServiceExtension' do
  use_frameworks!
  pod 'OneSignalXCFramework/OneSignal', '>= 5.0.0', '< 6.0'
  pod 'OneSignalXCFramework/OneSignalInAppMessages', '>= 5.0.0', '< 6.0'
end
```

Without the environment variable set, the plugin resolves the umbrella pod, so
extension targets should declare `pod 'OneSignalXCFramework'` instead. Either
way the rule is the same: the app target and every extension target must request
an identical subspec set.

##### Applying the change (clearing cached packages)

The environment variable is only read when dependencies are **resolved**, and
each platform caches the resolved set. If you change the variable on an existing
project, you must clear the relevant cache and re-resolve in a shell where the
variable is exported. Otherwise a stale build can keep (or drop) the location
module regardless of the new value.

> [!IMPORTANT]
> When using Xcode or Android Studio, launch the IDE from a terminal that has
> `ONESIGNAL_DISABLE_LOCATION` exported. An IDE launched from the Dock/Finder
> does not inherit variables set only in your shell profile.

Swift Package Manager:

```sh
flutter clean
rm -rf ios/.build
rm -rf ~/Library/Caches/org.swift.swiftpm ~/Library/Developer/Xcode/DerivedData/*
ONESIGNAL_DISABLE_LOCATION=true flutter build ios
```

In Xcode, you can instead use **File → Packages → Reset Package Caches** (with
the variable exported), then build.

CocoaPods:

```sh
cd ios
pod deintegrate
rm -rf Pods Podfile.lock
ONESIGNAL_DISABLE_LOCATION=true pod install
```

Android Gradle (Gradle re-reads the variable on each configuration, so a clean
build is usually enough):

```sh
ONESIGNAL_DISABLE_LOCATION=true flutter build apk
```

On CI, key any DerivedData / SwiftPM / CocoaPods / Gradle caches on the value of
`ONESIGNAL_DISABLE_LOCATION` (or skip restoring them for no-location builds) so a
restored cache does not resurrect the location module.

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
