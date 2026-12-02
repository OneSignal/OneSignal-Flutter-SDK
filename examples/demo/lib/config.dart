import 'package:flutter_dotenv/flutter_dotenv.dart';

const defaultAppId = '1154c350-e715-4b71-a58b-1b84b6745baa';

String? _env(String key) {
  try {
    return dotenv.env[key]?.trim();
  } catch (_) {
    return null;
  }
}

/// `ONESIGNAL_APP_ID` from `env/.env`, or the shared example app.
String resolveAppId() {
  final appId = _env('ONESIGNAL_APP_ID') ?? '';
  return appId.isNotEmpty ? appId : defaultAppId;
}

/// Gates the JWT UI (build.md Configuration). Unused until the Flutter SDK
/// exposes the JWT APIs.
bool get showJwt => _env('SHOW_JWT') == 'true';
