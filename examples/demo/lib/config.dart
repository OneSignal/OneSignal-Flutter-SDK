import 'package:flutter_dotenv/flutter_dotenv.dart';

const defaultAppId = 'b321b8aa-675e-4da4-aad0-cf10f04b50e2';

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
