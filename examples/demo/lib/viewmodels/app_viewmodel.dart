import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../config.dart';
import '../models/in_app_message_type.dart';
import '../models/notification_type.dart';
import '../models/user_data.dart';
import '../services/log_service.dart';
import '../services/onesignal_api_service.dart';
import '../services/preferences_service.dart';

List<MapEntry<String, String>> _mergePairs(
  List<MapEntry<String, String>> prev,
  Map<String, String> next,
) {
  final merged = <String, String>{
    for (final e in prev) e.key: e.value,
    ...next,
  };
  return merged.entries.toList();
}

List<T> _mergeUnique<T>(List<T> prev, List<T> next) =>
    {...prev, ...next}.toList();

class AppViewModel extends ChangeNotifier {
  final OneSignalApiService _apiService;
  final PreferencesService _prefs;

  AppViewModel(this._apiService, this._prefs);

  static const _statusLabels = {
    'preparing': 'Preparing',
    'on_the_way': 'On the Way',
    'delivered': 'Delivered',
  };

  static const _orderStatuses = [
    {
      'status': 'preparing',
      'message': 'Your order is being prepared',
      'estimatedTime': '15 min',
    },
    {
      'status': 'on_the_way',
      'message': 'Driver is heading your way',
      'estimatedTime': '10 min',
    },
    {'status': 'delivered', 'message': 'Order delivered!', 'estimatedTime': ''},
  ];

  // Loading state
  bool _isLoading = false;
  bool get isLoading => _isLoading;

  // Increments per fetchUserDataFromApi() call so stale results are dropped
  // when a newer fetch is already in flight (e.g. cold-start fetch racing the
  // user-change observer's fetch right after login).
  int _fetchSequence = 0;

  // Last identity pair seen by the User observer. Some native SDK versions
  // re-fire the observer on every user model hydration (e.g. after addEmail
  // or addTag), so only refetch when the identity actually changes.
  String? _observedOnesignalId;
  String? _observedExternalId;

  // App state
  String _appId = '';
  String get appId => _appId;

  bool get usesDefaultAppId => _appId == defaultAppId;

  bool _consentRequired = false;
  bool get consentRequired => _consentRequired;

  bool _privacyConsentGiven = false;
  bool get privacyConsentGiven => _privacyConsentGiven;

  String? _externalUserId;
  String? get externalUserId => _externalUserId;

  bool get isLoggedIn => _externalUserId != null;

  String? _oneSignalId;
  String? get oneSignalId => _oneSignalId;

  // Push state
  String? _pushSubscriptionId;
  // The native bridge can hand back an empty string before the subscription
  // id is provisioned. Treat that as "no id yet" so the UI's `?? '—'`
  // fallback renders the placeholder instead of an empty cell.
  String? get pushSubscriptionId =>
      (_pushSubscriptionId?.isEmpty ?? true) ? null : _pushSubscriptionId;

  bool _pushEnabled = false;
  bool get pushEnabled => _pushEnabled;

  bool _hasNotificationPermission = false;
  bool get hasNotificationPermission => _hasNotificationPermission;

  String? _pushToken;

  bool get isPushSubscribed =>
      _pushEnabled &&
      _hasNotificationPermission &&
      (_pushToken?.isNotEmpty ?? false);

  // Empty means device default.
  String _language = '';
  String get language => _language;

  // IAM state
  bool _iamPaused = false;
  bool get iamPaused => _iamPaused;

  // Location state
  bool _locationShared = false;
  bool get locationShared => _locationShared;

  // Live Activity state
  String _activityId = 'order-1';
  String get activityId => _activityId;

  String _orderNumber = 'ORD-1234';
  String get orderNumber => _orderNumber;

  int _statusIndex = 0;

  bool _isLaUpdating = false;
  bool get isLaUpdating => _isLaUpdating;

  bool get hasApiKey => _apiService.hasApiKey();

  String get nextStatusLabel {
    final nextIndex = (_statusIndex + 1) % _orderStatuses.length;
    return _statusLabels[_orderStatuses[nextIndex]['status']]!;
  }

  // Data lists
  List<MapEntry<String, String>> _aliasesList = [];
  List<MapEntry<String, String>> get aliasesList =>
      List.unmodifiable(_aliasesList);

  List<String> _emailsList = [];
  List<String> get emailsList => List.unmodifiable(_emailsList);

  List<String> _smsNumbersList = [];
  List<String> get smsNumbersList => List.unmodifiable(_smsNumbersList);

  List<MapEntry<String, String>> _tagsList = [];
  List<MapEntry<String, String>> get tagsList => List.unmodifiable(_tagsList);

  List<MapEntry<String, String>> _triggersList = [];
  List<MapEntry<String, String>> get triggersList =>
      List.unmodifiable(_triggersList);

  // Initialize
  Future<void> loadInitialState(String appId) async {
    _appId = appId;

    _consentRequired = _prefs.consentRequired;
    _privacyConsentGiven = _prefs.privacyConsent;
    _externalUserId = _prefs.externalUserId;

    _iamPaused = _prefs.iamPaused;
    _locationShared = _prefs.locationShared;
    _language = _prefs.language;

    if (_externalUserId != null) {
      OneSignal.login(_externalUserId!, _prefs.jwt);
    }

    _pushSubscriptionId = OneSignal.User.pushSubscription.id;
    _pushEnabled = OneSignal.User.pushSubscription.optedIn ?? false;
    _pushToken = OneSignal.User.pushSubscription.token;
    _hasNotificationPermission = OneSignal.Notifications.permission;

    final onesignalId = await OneSignal.User.getOnesignalId();
    _oneSignalId = onesignalId;
    _observedOnesignalId ??= onesignalId;
    _observedExternalId ??= await OneSignal.User.getExternalId();

    notifyListeners();

    if (onesignalId == null) return;

    // fetchUserDataFromApi owns _isLoading + notifyListeners.
    await fetchUserDataFromApi();
  }

  // Observers
  void setupObservers() {
    OneSignal.User.pushSubscription.addObserver((state) {
      _pushSubscriptionId = state.current.id;
      _pushEnabled = state.current.optedIn;
      _pushToken = state.current.token;

      String fmtToken(String? t) {
        if (t == null || t.isEmpty) return 'null';
        return t.length > 8 ? '${t.substring(0, 8)}…' : t;
      }

      LogService.show(
        'Push subscription changed: '
        'id=${state.previous.id ?? 'null'} → ${state.current.id ?? 'null'}, '
        'optedIn=${state.previous.optedIn} → ${state.current.optedIn}, '
        'token=${fmtToken(state.previous.token)} → ${fmtToken(state.current.token)}',
      );
      notifyListeners();
    });

    OneSignal.Notifications.addPermissionObserver((permission) {
      _hasNotificationPermission = permission;
      LogService.show('Permission changed: $permission');
      notifyListeners();
    });

    // The tester recovers with Update User JWT. Native has already dropped the
    // token, so drop the cached copy too; otherwise the next launch's login
    // sends it again.
    OneSignal.User.addJwtInvalidatedListener((event) {
      LogService.show('JWT invalidated: ${event.externalId}');
      if (event.externalId == _prefs.externalUserId) _prefs.setJwt(null);
    });

    OneSignal.User.addObserver((state) {
      final nextOnesignalId = state.current.onesignalId;
      LogService.show(
        'User changed: onesignalId=${nextOnesignalId ?? 'null'}, '
        'externalId=${state.current.externalId ?? 'null'}',
      );

      final nextExternalId = state.current.externalId;
      final identityChanged =
          nextOnesignalId != _observedOnesignalId ||
          nextExternalId != _observedExternalId;
      _observedOnesignalId = nextOnesignalId;
      _observedExternalId = nextExternalId;

      _oneSignalId = nextOnesignalId;
      notifyListeners();

      if (!identityChanged) return;

      // Drive the post-login fetch from the observer so it runs only once the
      // SDK has actually assigned a new onesignalId. Logout clears it to null;
      // skip the fetch in that case (logoutUser already clears local lists).
      if (nextOnesignalId == null) return;
      fetchUserDataFromApi();
    });
  }

  // Fetch user data from API. Owns the isLoading toggle and uses a
  // request-sequence guard so stale results are dropped if a newer fetch
  // started before this one finishes.
  Future<void> fetchUserDataFromApi({bool replace = false}) async {
    final requestId = ++_fetchSequence;
    _isLoading = true;
    notifyListeners();

    try {
      // Identity Verification apps reject unauthenticated lookups, and a
      // logged-in user there always has a JWT, so a cached token selects the
      // signed lookup.
      final cachedExternalId = _prefs.externalUserId;
      final jwt = cachedExternalId != null ? _prefs.jwt : null;
      final UserData? userData;
      if (cachedExternalId != null && jwt != null) {
        userData = await _apiService.fetchUser(
          externalId: cachedExternalId,
          jwt: jwt,
        );
      } else {
        final onesignalId = await OneSignal.User.getOnesignalId();
        if (onesignalId == null) return;
        userData = await _apiService.fetchUser(onesignalId: onesignalId);
      }
      if (userData == null) return;

      if (_fetchSequence != requestId) return;
      // Logout or a user switch while this was in flight; the result is for a
      // user who is no longer stored.
      if (_prefs.externalUserId != cachedExternalId) return;

      if (replace) {
        _aliasesList = userData.aliases.entries.toList();
        _tagsList = userData.tags.entries.toList();
        _emailsList = List.of(userData.emails);
        _smsNumbersList = List.of(userData.smsNumbers);
      } else {
        _aliasesList = _mergePairs(_aliasesList, userData.aliases);
        _tagsList = _mergePairs(_tagsList, userData.tags);
        _emailsList = _mergeUnique(_emailsList, userData.emails);
        _smsNumbersList = _mergeUnique(_smsNumbersList, userData.smsNumbers);
      }

      if (userData.externalId != null) _externalUserId = userData.externalId;
    } catch (e) {
      LogService.error('Fetch user data error: $e');
    } finally {
      if (_fetchSequence == requestId) {
        _isLoading = false;
      }
      notifyListeners();
    }
  }

  // Login / Logout
  Future<void> loginUser(String externalUserId, [String? jwt]) async {
    if (externalUserId == _prefs.externalUserId) {
      // Same user: native emits no user change and keeps its token when none
      // is passed.
      try {
        await OneSignal.login(externalUserId, jwt);
        if (jwt != null) await _prefs.setJwt(jwt);
        await _resetLanguagePicker();
        LogService.info('Logged in as: $externalUserId');
      } catch (e) {
        LogService.error('Login error: $e');
        return;
      }
      // A held Create User leaves no OneSignal ID, and a signed GET for it fails.
      if (await OneSignal.User.getOnesignalId() != null) {
        await fetchUserDataFromApi(replace: true);
      } else {
        _isLoading = false;
        notifyListeners();
      }
      return;
    }

    final previousExternalId = _prefs.externalUserId;
    final previousJwt = _prefs.jwt;
    final previousAliases = _aliasesList;
    final previousEmails = _emailsList;
    final previousSmsNumbers = _smsNumbersList;
    final previousTags = _tagsList;
    final previousTriggers = _triggersList;
    // Drops an in-flight fetch so it can't restore the previous user.
    _fetchSequence++;
    _aliasesList = [];
    _emailsList = [];
    _smsNumbersList = [];
    _tagsList = [];
    _triggersList = [];
    _externalUserId = externalUserId;
    _isLoading = true;
    notifyListeners();

    try {
      // fetchUserDataFromApi reads these back, and the User observer can fire
      // before login returns.
      await _prefs.setExternalUserId(externalUserId);
      await _prefs.setJwt(jwt);
      await OneSignal.login(externalUserId, jwt);
      await _resetLanguagePicker();
      LogService.info('Logged in as: $externalUserId');
      // The User observer runs fetchUserDataFromApi once the new onesignalId
      // is assigned; that call clears _isLoading in its finally.
    } catch (e) {
      LogService.error('Login error: $e');
      // Drops a fetch the User observer started during login.
      _fetchSequence++;
      await _prefs.setExternalUserId(previousExternalId);
      await _prefs.setJwt(previousJwt);
      _externalUserId = previousExternalId;
      _aliasesList = previousAliases;
      _emailsList = previousEmails;
      _smsNumbersList = previousSmsNumbers;
      _tagsList = previousTags;
      _triggersList = previousTriggers;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logoutUser() async {
    // Drops an in-flight fetch so it can't restore the logged-out user.
    _fetchSequence++;
    _isLoading = false;
    _externalUserId = null;
    _aliasesList = [];
    _emailsList = [];
    _smsNumbersList = [];
    _tagsList = [];
    _triggersList = [];
    notifyListeners();

    try {
      // Before the native call, so a fetch starting in this window sees no user.
      await _prefs.setExternalUserId(null);
      await _prefs.setJwt(null);
      await OneSignal.logout();
      await _resetLanguagePicker();
      LogService.info('Logged out');
    } catch (e) {
      LogService.error('Logout error: $e');
    }
  }

  Future<void> updateUserJwt(String externalUserId, String token) async {
    try {
      await OneSignal.updateUserJwt(externalUserId, token);
    } catch (e) {
      LogService.error('Update user JWT error: $e');
      return;
    }
    LogService.info('Updated JWT for: $externalUserId');
    // Only one token is cached, and it belongs to the logged-in user.
    if (externalUserId != _prefs.externalUserId) return;
    await _prefs.setJwt(token);
    // A user whose Create User is still held has no OneSignal ID; the User
    // observer fetches once native sends it. Until then nothing else clears
    // the spinner a rejected different-user login left up.
    if (await OneSignal.User.getOnesignalId() != null) {
      await fetchUserDataFromApi(replace: true);
    } else {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Language
  // Clears only the cached choice. setLanguage('') would send the device
  // language and overwrite the user's backend value.
  Future<void> _resetLanguagePicker() async {
    _language = '';
    notifyListeners();
    await _prefs.setLanguage('');
  }

  Future<void> setLanguage(String language) async {
    _language = language;
    notifyListeners();

    try {
      await OneSignal.User.setLanguage(language);
      await _prefs.setLanguage(language);
      LogService.info(
        'Language set to: ${language.isEmpty ? 'device default' : language}',
      );
    } catch (e) {
      LogService.error('Set language error: $e');
    }
  }

  // Consent
  Future<void> setConsentRequired(bool value) async {
    _consentRequired = value;
    OneSignal.consentRequired(value);
    await _prefs.setConsentRequired(value);
    if (!value) {
      _privacyConsentGiven = false;
      await _prefs.setPrivacyConsent(false);
    }
    notifyListeners();
  }

  Future<void> setPrivacyConsent(bool value) async {
    _privacyConsentGiven = value;
    OneSignal.consentGiven(value);
    await _prefs.setPrivacyConsent(value);
    notifyListeners();
  }

  // Push
  void togglePush(bool enabled) {
    if (enabled) {
      OneSignal.User.pushSubscription.optIn();
    } else {
      OneSignal.User.pushSubscription.optOut();
    }
    _pushEnabled = enabled;
    notifyListeners();
    LogService.info('Push ${enabled ? "enabled" : "disabled"}');
  }

  Future<void> promptPush() => OneSignal.Notifications.requestPermission(true);

  // Notifications
  Future<void> sendNotification(NotificationType type) async {
    final subscriptionId = OneSignal.User.pushSubscription.id;
    if (subscriptionId == null) {
      LogService.info('No subscription ID for notification');
      return;
    }
    final success = await _apiService.sendNotification(type, subscriptionId);
    if (success) {
      LogService.info('Notification sent: ${type.name}');
    } else {
      LogService.info('Failed to send notification');
    }
  }

  Future<void> sendCustomNotification(String title, String body) async {
    final subscriptionId = OneSignal.User.pushSubscription.id;
    if (subscriptionId == null) {
      LogService.info('No subscription ID for custom notification');
      return;
    }
    final success = await _apiService.sendCustomNotification(
      title,
      body,
      subscriptionId,
    );
    if (success) {
      LogService.info('Custom notification sent');
    } else {
      LogService.info('Failed to send notification');
    }
  }

  void clearAllNotifications() {
    OneSignal.Notifications.clearAll();
    LogService.info('All notifications cleared');
  }

  // IAM
  Future<void> setIamPaused(bool paused) async {
    _iamPaused = paused;
    OneSignal.InAppMessages.paused(paused);
    await _prefs.setIamPaused(paused);
    notifyListeners();
  }

  void sendInAppMessage(InAppMessageType type) {
    OneSignal.InAppMessages.addTrigger('iam_type', type.triggerValue);
    _triggersList = _mergePairs(_triggersList, {'iam_type': type.triggerValue});
    notifyListeners();
    LogService.info('Sent In-App Message: ${type.label}');
  }

  // Aliases
  void addAlias(String label, String id) {
    OneSignal.User.addAlias(label, id);
    _aliasesList = _mergePairs(_aliasesList, {label: id});
    notifyListeners();
    LogService.info('Alias added: $label');
  }

  void addAliases(Map<String, String> aliases) {
    OneSignal.User.addAliases(aliases);
    _aliasesList = _mergePairs(_aliasesList, aliases);
    notifyListeners();
    LogService.info('${aliases.length} alias(es) added');
  }

  // Emails
  void addEmail(String email) {
    OneSignal.User.addEmail(email);
    _emailsList = _mergeUnique(_emailsList, [email]);
    notifyListeners();
    LogService.info('Email added: $email');
  }

  void removeEmail(String email) {
    OneSignal.User.removeEmail(email);
    _emailsList = List.from(_emailsList)..remove(email);
    notifyListeners();
    LogService.info('Email removed: $email');
  }

  // SMS
  void addSms(String smsNumber) {
    OneSignal.User.addSms(smsNumber);
    _smsNumbersList = _mergeUnique(_smsNumbersList, [smsNumber]);
    notifyListeners();
    LogService.info('SMS added: $smsNumber');
  }

  void removeSms(String smsNumber) {
    OneSignal.User.removeSms(smsNumber);
    _smsNumbersList = List.from(_smsNumbersList)..remove(smsNumber);
    notifyListeners();
    LogService.info('SMS removed: $smsNumber');
  }

  // Tags
  void addTag(String key, String value) {
    OneSignal.User.addTagWithKey(key, value);
    _tagsList = _mergePairs(_tagsList, {key: value});
    notifyListeners();
    LogService.info('Tag added: $key');
  }

  void addTags(Map<String, String> tags) {
    OneSignal.User.addTags(tags);
    _tagsList = _mergePairs(_tagsList, tags);
    notifyListeners();
    LogService.info('${tags.length} tag(s) added');
  }

  void removeTag(String key) {
    OneSignal.User.removeTag(key);
    _tagsList = List.from(_tagsList)..removeWhere((e) => e.key == key);
    notifyListeners();
    LogService.info('Tag removed: $key');
  }

  void removeSelectedTags(List<String> keys) {
    OneSignal.User.removeTags(keys);
    _tagsList = List.from(_tagsList)..removeWhere((e) => keys.contains(e.key));
    notifyListeners();
    LogService.info('${keys.length} tag(s) removed');
  }

  // Triggers (in-memory only)
  void addTrigger(String key, String value) {
    OneSignal.InAppMessages.addTrigger(key, value);
    _triggersList = _mergePairs(_triggersList, {key: value});
    notifyListeners();
    LogService.info('Trigger added: $key');
  }

  void addTriggers(Map<String, String> triggers) {
    OneSignal.InAppMessages.addTriggers(triggers);
    _triggersList = _mergePairs(_triggersList, triggers);
    notifyListeners();
    LogService.info('${triggers.length} trigger(s) added');
  }

  void removeTrigger(String key) {
    OneSignal.InAppMessages.removeTrigger(key);
    _triggersList = List.from(_triggersList)..removeWhere((e) => e.key == key);
    notifyListeners();
    LogService.info('Trigger removed: $key');
  }

  void removeSelectedTriggers(List<String> keys) {
    OneSignal.InAppMessages.removeTriggers(keys);
    _triggersList = List.from(_triggersList)
      ..removeWhere((e) => keys.contains(e.key));
    notifyListeners();
    LogService.info('${keys.length} trigger(s) removed');
  }

  void clearAllTriggers() {
    OneSignal.InAppMessages.clearTriggers();
    _triggersList = [];
    notifyListeners();
    LogService.info('All triggers cleared');
  }

  // Outcomes
  void sendOutcome(String name) {
    OneSignal.Session.addOutcome(name);
    LogService.info('Outcome sent: $name');
  }

  void sendUniqueOutcome(String name) {
    OneSignal.Session.addUniqueOutcome(name);
    LogService.info('Unique outcome sent: $name');
  }

  void sendOutcomeWithValue(String name, double value) {
    OneSignal.Session.addOutcomeWithValue(name, value);
    LogService.info('Outcome sent: $name = $value');
  }

  // Custom Events
  void trackEvent(String name, Map<String, dynamic>? properties) {
    OneSignal.User.trackEvent(name, properties);
    LogService.info('Event tracked: $name');
  }

  // Live Activities
  void setActivityId(String id) {
    _activityId = id;
    notifyListeners();
  }

  void setOrderNumber(String number) {
    _orderNumber = number;
    notifyListeners();
  }

  Future<void> startLiveActivity() async {
    final attributes = {'orderNumber': _orderNumber};
    final content = Map<String, dynamic>.from(_orderStatuses[0]);
    _statusIndex = 0;
    await OneSignal.LiveActivities.startDefault(
      _activityId,
      attributes,
      content,
    );
    notifyListeners();
    LogService.info('Started Live Activity: $_activityId');
  }

  Future<void> updateLiveActivity() async {
    _isLaUpdating = true;
    notifyListeners();

    final nextIndex = (_statusIndex + 1) % _orderStatuses.length;
    final content = Map<String, dynamic>.from(_orderStatuses[nextIndex]);
    final eventUpdates = {'data': content};
    final success = await _apiService.updateLiveActivity(
      _activityId,
      eventUpdates,
    );

    _isLaUpdating = false;
    if (success) {
      _statusIndex = nextIndex;
      LogService.info('Updated Live Activity: $_activityId');
    } else {
      LogService.info('Failed to update Live Activity');
    }
    notifyListeners();
  }

  Future<void> endLiveActivity() async {
    final success = await _apiService.endLiveActivity(_activityId);
    if (success) {
      _statusIndex = 0;
      LogService.info('Ended Live Activity: $_activityId');
    } else {
      LogService.info('Failed to end Live Activity');
    }
    notifyListeners();
  }

  // Location
  Future<void> setLocationShared(bool shared) async {
    _locationShared = shared;
    OneSignal.Location.setShared(shared);
    await _prefs.setLocationShared(shared);
    notifyListeners();
    LogService.info('Location sharing ${shared ? "enabled" : "disabled"}');
  }

  void promptLocation() {
    OneSignal.Location.requestPermission();
  }

  Future<bool> checkLocationShared() async {
    return await OneSignal.Location.isShared();
  }
}
