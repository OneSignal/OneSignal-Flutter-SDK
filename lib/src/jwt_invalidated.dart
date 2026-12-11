import 'package:flutter/foundation.dart';
import 'package:onesignal_flutter/src/user.dart';

/// Fans JWT-invalidated events out to the app's listeners.
///
/// Native Android only delivers to listeners registered when the 401 lands,
/// and iOS replays a pending event as soon as the plugin registers. Both can
/// fire before the app adds its listener, so the latest event per user is held
/// here until one is added. This is the only replay source on either platform.
class JwtInvalidatedListeners {
  static final List<OnUserJwtInvalidatedListener> _listeners = [];
  static final Map<String, OSUserJwtInvalidatedEvent> _pending = {};

  static void add(OnUserJwtInvalidatedListener listener) {
    _listeners.add(listener);
    final pending = _pending.values.toList();
    _pending.clear();
    for (final event in pending) {
      listener(event);
    }
  }

  static void remove(OnUserJwtInvalidatedListener listener) {
    _listeners.remove(listener);
  }

  static void dispatch(OSUserJwtInvalidatedEvent event) {
    if (_listeners.isEmpty) {
      _pending[event.externalId] = event;
      return;
    }
    for (final listener in List.of(_listeners)) {
      listener(event);
    }
  }

  /// A fresh token for [externalId] makes any held event for it stale.
  static void clearPending(String externalId) {
    _pending.remove(externalId);
  }

  @visibleForTesting
  static void reset() {
    _listeners.clear();
    _pending.clear();
  }
}
