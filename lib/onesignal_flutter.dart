import 'dart:async';

import 'package:flutter/services.dart';
import 'package:onesignal_flutter/src/debug.dart';
import 'package:onesignal_flutter/src/inappmessages.dart';
import 'package:onesignal_flutter/src/liveactivities.dart';
import 'package:onesignal_flutter/src/location.dart';
import 'package:onesignal_flutter/src/notifications.dart';
import 'package:onesignal_flutter/src/session.dart';
import 'package:onesignal_flutter/src/user.dart';
import 'package:onesignal_flutter/src/utils.dart';

export 'src/defines.dart';
export 'src/inappmessage.dart';
export 'src/inappmessages.dart';
export 'src/liveactivities.dart';
export 'src/notification.dart';
export 'src/notifications.dart';
export 'src/pushsubscription.dart';
export 'src/subscription.dart';
export 'src/user.dart';

class OneSignal {
  /// A singleton representing the OneSignal SDK.
  /// Note that the iOS and Android native libraries are static,
  /// so if you create multiple instances of OneSignal, they will
  /// mostly share the same state.
  // ignore: non_constant_identifier_names
  static OneSignalDebug Debug = new OneSignalDebug();
  // ignore: non_constant_identifier_names
  static OneSignalUser User = new OneSignalUser();
  // ignore: non_constant_identifier_names
  static OneSignalNotifications Notifications = new OneSignalNotifications();
  // ignore: non_constant_identifier_names
  static OneSignalSession Session = new OneSignalSession();
  // ignore: non_constant_identifier_names
  static OneSignalLocation Location = new OneSignalLocation();
  // ignore: non_constant_identifier_names
  static OneSignalInAppMessages InAppMessages = new OneSignalInAppMessages();
  // ignore: non_constant_identifier_names
  static OneSignalLiveActivities LiveActivities = new OneSignalLiveActivities();

  // private channels used to bridge to ObjC/Java
  static MethodChannel _channel = const MethodChannel('OneSignal');

  /// The initializer for OneSignal, taking the [appId] from the OneSignal console.
  ///
  /// An empty [appId] goes to native. Android then uses the app ID cached by an
  /// earlier launch. iOS rejects it and does not use the cached ID.
  static Future<void> initialize(String appId) async {
    await _channel.invokeMethod('OneSignal#initialize', {'appId': appId});
    await Future.wait([
      InAppMessages.lifecycleInit(),
      User.lifecycleInit(),
      User.pushSubscription.lifecycleInit(),
      Notifications.lifecycleInit(),
    ]);
  }

  /// Login to OneSignal under the user identified by the [externalId] provided,
  /// switching the user context to that specific user.
  ///
  /// Pass the [jwt] your backend generated for this user when Identity
  /// Verification is enabled for the app. An empty [jwt], or one containing a
  /// NUL, is treated as none.
  ///
  /// An empty [externalId] goes to native, which logs it and ignores it.
  static Future<void> login(String externalId, [String? jwt]) async {
    final token = jwt == null || jwt.isEmpty || jwt.contains('\u0000')
        ? null
        : jwt;
    return await _channel.invokeMethod('OneSignal#login', {
      'externalId': externalId,
      'jwt': token,
    });
  }

  /// Login to OneSignal under the user identified by the [externalId] provided,
  /// using the [jwt] your backend generated for this user.
  @Deprecated('Use login(externalId, jwt) instead.')
  static Future<void> loginWithJWT(String externalId, String jwt) async {
    return await login(externalId, jwt);
  }

  /// Replace the JWT for [externalId], typically after a JWT invalidated event
  /// (see `OneSignal.User.addJwtInvalidatedListener`). Requests held while the
  /// token was invalid are sent once a valid one is supplied.
  static Future<void> updateUserJwt(String externalId, String token) async {
    if (_isMissingJwtArg(externalId, 'updateUserJwt: externalId') ||
        _isMissingJwtArg(token, 'updateUserJwt: token')) {
      return;
    }
    return await _channel.invokeMethod('OneSignal#updateUserJwt', {
      'externalId': externalId,
      'token': token,
    });
  }

  // Android native ignores a value containing a NUL; iOS native would store it.
  static bool _isMissingJwtArg(String value, String api) {
    if (value.contains('\u0000')) {
      logError('$api contains a NUL');
      return true;
    }
    return isMissing(value, api);
  }

  /// Logout the user previously logged in via [login]. The user property now
  ///
  /// references a new device-scoped user. A device-scoped user has no user identity
  /// that can later be retrieved, except through this device as long as the app
  /// remains installed and the app data is not cleared.
  static Future<void> logout() async {
    return await _channel.invokeMethod('OneSignal#logout');
  }

  /// Sets the whether or not privacy consent has been [granted]
  ///
  /// This field is only relevant when the application has
  /// opted into data privacy protections. See [consentRequired].
  static Future<void> consentGiven(bool granted) async {
    return await _channel.invokeMethod("OneSignal#consentGiven", {
      'granted': granted,
    });
  }

  /// Allows you to completely disable the SDK until your app calls the
  /// OneSignal.consentGiven(true) function. This is useful if you want
  /// to show a Terms and Conditions or privacy popup for GDPR.
  static Future<void> consentRequired(bool require) async {
    return await _channel.invokeMethod("OneSignal#consentRequired", {
      'required': require,
    });
  }
}
