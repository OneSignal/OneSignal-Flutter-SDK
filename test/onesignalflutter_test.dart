import 'package:flutter_test/flutter_test.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:onesignal_flutter/src/jwt_invalidated.dart';

import 'mock_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  OneSignalMockChannelController channelController =
      OneSignalMockChannelController();

  setUp(() {
    channelController.resetState();
  });

  group('OneSignal', () {
    test('initialize sets appId and calls lifecycle methods', () async {
      await OneSignal.initialize('test-app-id');

      expect(channelController.state.appId, equals('test-app-id'));
      expect(channelController.state.lifecycleInitCalled, isTrue);
      expect(channelController.state.userLifecycleInitCalled, isTrue);
    });

    test(
      'initialize forwards an empty appId and still runs lifecycle',
      () async {
        await OneSignal.initialize('');

        expect(channelController.state.appId, equals(''));
        expect(channelController.state.lifecycleInitCalled, isTrue);
        expect(channelController.state.userLifecycleInitCalled, isTrue);
      },
    );

    test('login after initialize with an empty appId reaches native', () async {
      await OneSignal.initialize('');
      await OneSignal.login('user-123');

      expect(channelController.state.appId, equals(''));
      expect(channelController.state.externalId, equals('user-123'));
    });

    group('login', () {
      test('login invokes native method with externalId', () async {
        await OneSignal.login('user-123');

        expect(channelController.state.externalId, equals('user-123'));
      });

      test('login forwards an empty externalId to native', () async {
        await OneSignal.login('');

        expect(channelController.state.externalId, equals(''));
      });
    });

    group('login with JWT', () {
      setUp(JwtInvalidatedListeners.reset);

      test('login forwards the jwt to native', () async {
        await OneSignal.login('user-123', 'jwt-token');

        expect(channelController.state.externalId, equals('user-123'));
        expect(channelController.state.loginJwt, equals('jwt-token'));
      });

      test('login without a jwt sends null', () async {
        await OneSignal.login('user-123');

        expect(channelController.state.loginJwt, isNull);
      });

      test('login treats an empty jwt as none', () async {
        await OneSignal.login('user-123', '');

        expect(channelController.state.externalId, equals('user-123'));
        expect(channelController.state.loginJwt, isNull);
      });

      test('deprecated loginWithJWT forwards to login', () async {
        // ignore: deprecated_member_use_from_same_package
        await OneSignal.loginWithJWT('user-123', 'jwt-token');

        expect(channelController.state.externalId, equals('user-123'));
        expect(channelController.state.loginJwt, equals('jwt-token'));
      });

      test('login with a jwt drops a held event for that user', () async {
        channelController.simulateUserJwtInvalidated('user-123');
        channelController.simulateUserJwtInvalidated('other');
        await OneSignal.login('user-123', 'fresh');

        final received = <String>[];
        OneSignal.User.addJwtInvalidatedListener(
          (event) => received.add(event.externalId),
        );

        expect(received, equals(['other']));
      });

      test('login without a jwt keeps a held event', () async {
        channelController.simulateUserJwtInvalidated('user-123');
        await OneSignal.login('user-123');

        final received = <String>[];
        OneSignal.User.addJwtInvalidatedListener(
          (event) => received.add(event.externalId),
        );

        expect(received, equals(['user-123']));
      });
    });

    group('updateUserJwt', () {
      setUp(JwtInvalidatedListeners.reset);

      test('updateUserJwt forwards externalId and token', () async {
        await OneSignal.updateUserJwt('user-123', 'fresh');

        expect(channelController.state.updatedJwtExternalId, 'user-123');
        expect(channelController.state.updatedJwtToken, 'fresh');
      });

      test('updateUserJwt ignores an empty externalId or token', () async {
        await OneSignal.updateUserJwt('', 'fresh');
        await OneSignal.updateUserJwt('user-123', '');

        expect(channelController.state.updateUserJwtCallCount, 0);
      });

      test('updateUserJwt drops a held event for that user', () async {
        channelController.simulateUserJwtInvalidated('user-123');
        await OneSignal.updateUserJwt('user-123', 'fresh');

        final received = <String>[];
        OneSignal.User.addJwtInvalidatedListener(
          (event) => received.add(event.externalId),
        );

        expect(received, isEmpty);
      });

      test('a rejected updateUserJwt keeps a held event', () async {
        channelController.simulateUserJwtInvalidated('user-123');
        await OneSignal.updateUserJwt('user-123', '');

        final received = <String>[];
        OneSignal.User.addJwtInvalidatedListener(
          (event) => received.add(event.externalId),
        );

        expect(received, equals(['user-123']));
      });
    });

    group('logout', () {
      test('logout invokes native method', () async {
        // First login
        await OneSignal.login('user-123');
        expect(channelController.state.externalId, equals('user-123'));

        // Then logout
        await OneSignal.logout();
        expect(channelController.state.externalId, isNull);
      });
    });

    group('consentGiven', () {
      test('consentGiven sets consent given to a boolean value', () async {
        await OneSignal.consentGiven(true);
        expect(channelController.state.consentGiven, isTrue);

        await OneSignal.consentGiven(false);
        expect(channelController.state.consentGiven, isFalse);
      });
    });

    group('consentRequired', () {
      test('consentRequired sets requirement to a boolean value', () async {
        await OneSignal.consentRequired(true);
        expect(channelController.state.requiresPrivacyConsent, isTrue);

        await OneSignal.consentRequired(false);
        expect(channelController.state.requiresPrivacyConsent, isFalse);
      });
    });

    group('static properties', () {
      test('static properties are initialized', () {
        expect(OneSignal.Debug, isNotNull);
        expect(OneSignal.User, isNotNull);
        expect(OneSignal.Notifications, isNotNull);
        expect(OneSignal.Session, isNotNull);
        expect(OneSignal.Location, isNotNull);
        expect(OneSignal.InAppMessages, isNotNull);
        expect(OneSignal.LiveActivities, isNotNull);
      });

      test('static properties are singletons', () {
        final debug1 = OneSignal.Debug;
        final debug2 = OneSignal.Debug;
        expect(identical(debug1, debug2), isTrue);

        final user1 = OneSignal.User;
        final user2 = OneSignal.User;
        expect(identical(user1, user2), isTrue);

        final notifications1 = OneSignal.Notifications;
        final notifications2 = OneSignal.Notifications;
        expect(identical(notifications1, notifications2), isTrue);

        final session1 = OneSignal.Session;
        final session2 = OneSignal.Session;
        expect(identical(session1, session2), isTrue);

        final location1 = OneSignal.Location;
        final location2 = OneSignal.Location;
        expect(identical(location1, location2), isTrue);

        final inAppMessages1 = OneSignal.InAppMessages;
        final inAppMessages2 = OneSignal.InAppMessages;
        expect(identical(inAppMessages1, inAppMessages2), isTrue);

        final liveActivities1 = OneSignal.LiveActivities;
        final liveActivities2 = OneSignal.LiveActivities;
        expect(identical(liveActivities1, liveActivities2), isTrue);
      });
    });
  });

  group('user strings', () {
    test('addTag rejects an empty key', () async {
      await OneSignal.User.addTagWithKey('', 'premium');

      expect(channelController.state.tags, isNull);
    });

    test('addEmail rejects an empty address', () async {
      await OneSignal.User.addEmail('');

      expect(channelController.state.addedEmail, isNull);
    });
  });
}
