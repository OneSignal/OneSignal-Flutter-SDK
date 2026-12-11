import 'dart:async';

import 'package:flutter/services.dart';
import 'package:onesignal_flutter/src/pushsubscription.dart';
import 'package:onesignal_flutter/src/utils.dart';

typedef void OnUserChangeObserver(OSUserChangedState stateChanges);
typedef void OnUserJwtInvalidatedListener(OSUserJwtInvalidatedEvent event);

/// Represents the current user state with OneSignal.
class OSUserState extends JSONStringRepresentable {
  String? onesignalId;
  String? externalId;

  OSUserState(Map<String, dynamic> json) {
    if (json.containsKey('onesignalId'))
      this.onesignalId = json['onesignalId'] as String?;
    if (json.containsKey('externalId'))
      this.externalId = json['externalId'] as String?;
  }

  Map<String, dynamic> mapRepresentation() => {
    'onesignalId': this.onesignalId,
    'externalId': this.externalId,
  };

  String jsonRepresentation() => convertToJsonString(mapRepresentation());
}

/// An instance of this class describes a change in the user state.
class OSUserChangedState extends JSONStringRepresentable {
  late OSUserState current;

  OSUserChangedState(Map<String, dynamic> json) {
    if (json.containsKey('current'))
      this.current = OSUserState(json['current'].cast<String, dynamic>());
  }

  String jsonRepresentation() {
    return convertToJsonString(<String, dynamic>{
      'current': current.mapRepresentation(),
    });
  }
}

/// Fired when the JWT for [externalId] is rejected or has expired.
class OSUserJwtInvalidatedEvent extends JSONStringRepresentable {
  late String externalId;

  OSUserJwtInvalidatedEvent(Map<String, dynamic> json) {
    this.externalId = json['externalId'] as String;
  }

  String jsonRepresentation() {
    return convertToJsonString(<String, dynamic>{'externalId': externalId});
  }
}

class OneSignalUser {
  static OneSignalPushSubscription _pushSubscription =
      new OneSignalPushSubscription();

  OneSignalPushSubscription get pushSubscription => _pushSubscription;

  // private channels used to bridge to ObjC/Java
  MethodChannel _channel = const MethodChannel('OneSignal#user');

  List<OnUserChangeObserver> _observers = <OnUserChangeObserver>[];
  List<OnUserJwtInvalidatedListener> _jwtInvalidatedListeners =
      <OnUserJwtInvalidatedListener>[];
  // constructor method
  OneSignalUser() {
    this._channel.setMethodCallHandler(_handleMethod);
  }

  /// Sets the user's language.
  ///
  /// Sets the user's language to [language] this also applies to
  /// the email and/or SMS player if those are logged in on the device.
  Future<void> setLanguage(String language) async {
    // Empty string is the reset to the device language.
    return await _channel.invokeMethod("OneSignal#setLanguage", {
      'language': language,
    });
  }

  /// Set an [alias] for the current user.
  ///
  /// If this [alias] label already exists on this user,
  /// it will be overwritten with the new alias [id].
  Future<void> addAlias(String alias, dynamic id) async {
    if (isMissing(alias, 'addAlias: label') || isMissing(id, 'addAlias: id')) {
      return;
    }
    return await this.addAliases({alias: id});
  }

  /// Set [aliases] for the current user.
  ///
  /// If any alias already exists, it will be overwritten to the new values.
  Future<void> addAliases(Map<String, dynamic> aliases) async {
    for (final label in aliases.keys) {
      if (isMissing(label, 'addAliases: label') ||
          isMissing(aliases[label], 'addAliases: id')) {
        return;
      }
    }
    return await _channel.invokeMethod("OneSignal#addAliases", aliases);
  }

  /// Remove an [alias] from the current user.
  Future<void> removeAlias(String label) async {
    if (isMissing(label, 'removeAlias: label')) return;
    return await this.removeAliases([label]);
  }

  /// Remove [aliases] from the current user.
  Future<void> removeAliases(List<String> aliases) async {
    for (final label in aliases) {
      if (isMissing(label, 'removeAliases: label')) return;
    }
    return await _channel.invokeMethod("OneSignal#removeAliases", aliases);
  }

  /// Add a tag for the current user.
  ///
  /// Tags are [key] : [value] pairs used as building blocks for targeting
  /// specific users and/or personalizing messages. If the tag [key] already
  /// exists, it will be replaced with the [value] provided here.
  Future<void> addTagWithKey(String key, dynamic value) async {
    if (isMissing(key, 'addTag: key')) return;
    if (value == null) {
      logError('addTag: value is required');
      return;
    }
    return await this.addTags({key: value.toString()});
  }

  /// Add multiple [tags] for the current user.
  ///
  /// [Tags] are key:value pairs used as building blocks for targeting
  /// specific users and/or personalizing messages. If the tag key already
  /// exists, it will be replaced with the value provided here.
  Future<void> addTags(Map<String, dynamic> tags) async {
    for (final key in tags.keys) {
      if (isMissing(key, 'addTags: key')) return;
      if (tags[key] == null) {
        logError('addTags: value is required');
        return;
      }
    }
    tags.forEach((key, value) {
      tags[key] = value.toString();
    });
    return await _channel.invokeMethod("OneSignal#addTags", tags);
  }

  /// Remove the data tag with the provided [key] from the current user.
  Future<void> removeTag(String key) async {
    if (isMissing(key, 'removeTag: key')) return;
    return await this.removeTags([key]);
  }

  /// Remove multiple [tags] with the provided keys from the current user.
  Future<void> removeTags(List<String> tags) async {
    for (final key in tags) {
      if (isMissing(key, 'removeTags: key')) return;
    }
    return await _channel.invokeMethod("OneSignal#removeTags", tags);
  }

  /// Returns the local tags of the current user.
  Future<Map<String, String>> getTags() async {
    Map<dynamic, dynamic> tags = await _channel.invokeMethod(
      "OneSignal#getTags",
    );
    return tags.cast<String, String>();
  }

  /// Add a new [email] subscription to the current user.
  Future<void> addEmail(String email) async {
    if (isMissing(email, 'addEmail: email')) return;
    return await _channel.invokeMethod("OneSignal#addEmail", email);
  }

  /// Remove an [email] subscription from the current user.
  ///
  /// Returns false if the specified [email] does not exist
  /// on the user within the SDK, and no request will be made.
  Future<void> removeEmail(String email) async {
    if (isMissing(email, 'removeEmail: email')) return;
    return await _channel.invokeMethod("OneSignal#removeEmail", email);
  }

  /// Add a new SMS subscription to the current user.
  ///
  /// Add an SMS subscription by adding an [smsNumber]
  Future<void> addSms(String smsNumber) async {
    if (isMissing(smsNumber, 'addSms: smsNumber')) return;
    return await _channel.invokeMethod("OneSignal#addSms", smsNumber);
  }

  /// Remove an SMS subscription from the current user.
  ///
  /// Returns false if the specified [smsNumber] does not
  /// exist on the user within the SDK, and no request will be made.
  Future<void> removeSms(String smsNumber) async {
    if (isMissing(smsNumber, 'removeSms: smsNumber')) return;
    return await _channel.invokeMethod("OneSignal#removeSms", smsNumber);
  }

  /// Returns the nullable External ID for the current user.
  Future<String?> getExternalId() async {
    return await _channel.invokeMethod("OneSignal#getExternalId");
  }

  /// Returns the nullable OneSignal ID for the current user.
  Future<String?> getOnesignalId() async {
    return await _channel.invokeMethod("OneSignal#getOnesignalId");
  }

  /// Track a custom event for the current user.
  ///
  /// [name] is the event name to track.
  /// [properties] is an optional map of custom properties associated with the event.
  Future<void> trackEvent(
    String name, [
    Map<String, dynamic>? properties,
  ]) async {
    if (isMissing(name, 'trackEvent: name')) return;
    return await _channel.invokeMethod("OneSignal#trackEvent", {
      'name': name,
      'properties': properties,
    });
  }

  /// Add an observer that fires when the OneSignal User state changes.
  /// *Important* When using the observer to retrieve the onesignalId, check the
  /// externalId as well to confirm the values are associated with the expected user.*
  void addObserver(OnUserChangeObserver observer) {
    _observers.add(observer);
  }

  // Remove a user state observer that has been previously added.
  void removeObserver(OnUserChangeObserver observer) {
    _observers.remove(observer);
  }

  /// Add a listener that fires when the JWT for a user is rejected or has
  /// expired, when Identity Verification is enabled for the app.
  ///
  /// Fetch a fresh JWT for the event's `externalId` from your backend and pass
  /// it to `OneSignal.updateUserJwt`. Requests for that user are held until
  /// then. An event that fired while no listener was added is delivered once
  /// one is.
  void addJwtInvalidatedListener(OnUserJwtInvalidatedListener listener) {
    final isFirst = _jwtInvalidatedListeners.isEmpty;
    _jwtInvalidatedListeners.add(listener);
    // Native holds events (Android) or pending token requests (iOS) while Dart
    // has no listener, and delivers them once told one exists.
    if (isFirst) {
      _channel.invokeMethod("OneSignal#addJwtInvalidatedListener").catchError((
        Object error,
      ) {
        logError(
          'addJwtInvalidatedListener: native registration failed: $error',
        );
      });
    }
  }

  /// Remove a JWT invalidated listener that has been previously added.
  void removeJwtInvalidatedListener(OnUserJwtInvalidatedListener listener) {
    _jwtInvalidatedListeners.remove(listener);
  }

  Future<void> lifecycleInit() async {
    return await _channel.invokeMethod("OneSignal#lifecycleInit");
  }

  // Private function that gets called by ObjC/Java
  Future<dynamic> _handleMethod(MethodCall call) async {
    if (call.method == 'OneSignal#onUserStateChange') {
      this._onUserStateChange(
        OSUserChangedState(call.arguments.cast<String, dynamic>()),
      );
    } else if (call.method == 'OneSignal#onUserJwtInvalidated') {
      return this._onUserJwtInvalidated(
        OSUserJwtInvalidatedEvent(call.arguments.cast<String, dynamic>()),
      );
    }
    return null;
  }

  // The reply tells Android whether to hold the event for the next listener.
  bool _onUserJwtInvalidated(OSUserJwtInvalidatedEvent event) {
    if (_jwtInvalidatedListeners.isEmpty) return false;
    for (var listener in List.of(_jwtInvalidatedListeners)) {
      // A throw here would skip later listeners and make Android hold and resend the event.
      try {
        listener(event);
      } catch (e) {
        logError('JWT invalidated listener threw: $e');
      }
    }
    return true;
  }

  void _onUserStateChange(OSUserChangedState stateChanges) async {
    for (var observer in _observers) {
      observer(stateChanges);
    }
  }
}
