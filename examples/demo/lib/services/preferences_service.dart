import 'package:shared_preferences/shared_preferences.dart';

class PreferencesService {
  static const _keyConsentRequired = 'consent_required';
  static const _keyPrivacyConsent = 'privacy_consent';
  static const _keyExternalUserId = 'external_user_id';
  static const _keyLocationShared = 'location_shared';
  static const _keyIamPaused = 'iam_paused';
  static const _keyLanguage = 'language';
  static const _keyJwt = 'jwt';

  late final SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // Consent required
  bool get consentRequired => _prefs.getBool(_keyConsentRequired) ?? false;
  Future<void> setConsentRequired(bool value) =>
      _prefs.setBool(_keyConsentRequired, value);

  // Privacy consent
  bool get privacyConsent => _prefs.getBool(_keyPrivacyConsent) ?? false;
  Future<void> setPrivacyConsent(bool value) =>
      _prefs.setBool(_keyPrivacyConsent, value);

  // External user ID
  String? get externalUserId => _prefs.getString(_keyExternalUserId);
  Future<void> setExternalUserId(String? value) {
    if (value == null) return _prefs.remove(_keyExternalUserId);
    return _prefs.setString(_keyExternalUserId, value);
  }

  // JWT for the logged-in user
  String? get jwt => _prefs.getString(_keyJwt);
  Future<void> setJwt(String? value) {
    if (value == null || value.isEmpty) return _prefs.remove(_keyJwt);
    return _prefs.setString(_keyJwt, value);
  }

  // Location shared
  bool get locationShared => _prefs.getBool(_keyLocationShared) ?? false;
  Future<void> setLocationShared(bool value) =>
      _prefs.setBool(_keyLocationShared, value);

  // In-app messaging paused
  bool get iamPaused => _prefs.getBool(_keyIamPaused) ?? false;
  Future<void> setIamPaused(bool value) => _prefs.setBool(_keyIamPaused, value);

  // Language
  String get language => _prefs.getString(_keyLanguage) ?? '';
  Future<void> setLanguage(String value) =>
      _prefs.setString(_keyLanguage, value);
}
