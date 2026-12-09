import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:onesignal_flutter/src/utils.dart';

class OneSignalLiveActivities {
  // private channels used to bridge to ObjC/Java
  MethodChannel _channel = const MethodChannel('OneSignal#liveactivities');

  /// Indicate this device has entered a live activity, identified within OneSignal by the [activityId]. The
  /// [token] is the ActivityKit's update token that will be used to update the live activity.
  ///
  /// Only applies to iOS.
  Future<void> enterLiveActivity(String activityId, String token) async {
    if (isMissing(activityId, 'enterLiveActivity: activityId') ||
        isMissing(token, 'enterLiveActivity: token')) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _channel.invokeMethod("OneSignal#enterLiveActivity", {
        'activityId': activityId,
        'token': token,
      });
    }
  }

  /// Indicate this device has exited a live activity, identified within OneSignal by the [activityId].
  ///
  /// Stops OneSignal updates for the activity on this device. Does not end or
  /// dismiss the activity.
  ///
  /// Only applies to iOS.
  Future<void> exitLiveActivity(String activityId) async {
    if (isMissing(activityId, 'exitLiveActivity: activityId')) return;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _channel.invokeMethod("OneSignal#exitLiveActivity", {
        'activityId': activityId,
      });
    }
  }

  /// Enable the OneSignalSDK to setup the default`DefaultLiveActivityAttributes` structure,
  /// which conforms to the `OneSignalLiveActivityAttributes`. When using this function, the
  /// widget attributes are owned by the OneSignal SDK, which will allow the SDK to handle the
  /// entire lifecycle of the live activity.  All that is needed from an app-perspective is to
  /// create a Live Activity widget in a widget extension, with a `ActivityConfiguration` for
  /// `DefaultLiveActivityAttributes`. This is most useful for users that (1) only have one Live
  /// Activity widget and (2) are using a cross-platform framework and do not want to create the
  /// cross-platform <-> iOS native bindings to manage ActivityKit. An optional [options]
  /// parameter can be provided for more granular setup options.
  ///
  /// Only applies to iOS.
  Future<void> setupDefault({LiveActivitySetupOptions? options}) async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      dynamic optionsMap;

      if (options != null) {
        optionsMap = {
          'enablePushToStart': options.enablePushToStart,
          'enablePushToUpdate': options.enablePushToUpdate,
        };
      }

      return await _channel.invokeMethod("OneSignal#setupDefault", {
        'options': optionsMap,
      });
    }
  }

  /// Start a new LiveActivity that is modelled by the default`DefaultLiveActivityAttributes`
  /// structure. The `DefaultLiveActivityAttributes` is initialized with the dynamic [attributes]
  /// and [content] passed in.  The live activity started can be updated with the [activityId]
  /// provided.
  ///
  /// Only applies to iOS.
  Future<void> startDefault(
    String activityId,
    dynamic attributes,
    dynamic content,
  ) async {
    if (isMissing(activityId, 'startDefault: activityId') ||
        !_isMap(attributes, 'startDefault: attributes') ||
        !_isMap(content, 'startDefault: content')) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _channel.invokeMethod("OneSignal#startDefault", {
        'activityId': activityId,
        'attributes': attributes,
        'content': content,
      });
    }
  }

  /// Indicate this device is capable of receiving pushToStart live activities for the
  /// [activityType]. The [activityType] **must** be the name of the struct conforming
  /// to `ActivityAttributes` that will be used to start the live activity. The [token]
  /// is ActivityKit's pushToStart token that will be used to start the live activity.
  ///
  /// Only applies to iOS.
  Future<void> setPushToStartToken(String activityType, String token) async {
    if (isMissing(activityType, 'setPushToStartToken: activityType') ||
        isMissing(token, 'setPushToStartToken: token')) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _channel.invokeMethod("OneSignal#setPushToStartToken", {
        'activityType': activityType,
        'token': token,
      });
    }
  }

  /// Indicate this device is no longer capable of receiving pushToStart live activities
  /// for the [activityType]. The [activityType] **must** be the name of the struct conforming
  /// to `ActivityAttributes` that will be used to start the live activity.
  ///
  /// Only applies to iOS.
  Future<void> removePushToStartToken(String activityType) async {
    if (isMissing(activityType, 'removePushToStartToken: activityType')) {
      return;
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _channel.invokeMethod("OneSignal#removePushToStartToken", {
        'activityType': activityType,
      });
    }
  }

  bool _isMap(Object? value, String api) {
    if (value is Map) return true;
    logError('$api must be a map');
    return false;
  }
}

/// The setup options for [OneSignal.LiveActivities.setupDefault].
class LiveActivitySetupOptions {
  /// When true, OneSignal will listen for pushToStart tokens.
  final bool enablePushToStart;

  /// When true, OneSignal will listen for pushToUpdate tokens for each started live activity.
  final bool enablePushToUpdate;

  LiveActivitySetupOptions({
    this.enablePushToStart = true,
    this.enablePushToUpdate = true,
  });
}
