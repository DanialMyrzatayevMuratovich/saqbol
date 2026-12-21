import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/preferences_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/core/token_storage.dart';
import 'package:saqbol_mobile/src/features/account/account_repository.dart';
import 'package:saqbol_mobile/src/features/account/consent_recorder.dart';
import 'package:saqbol_mobile/src/features/auth/auth_controller.dart';
import 'package:saqbol_mobile/src/features/auth/auth_repository.dart';
import 'package:saqbol_mobile/src/features/onboarding/onboarding_controller.dart';

/// An access token of [account], shaped like the backend's (the `uid` claim).
String _token(String account) {
  final claims = base64Url.encode(utf8.encode(jsonEncode({'uid': account, 'knd': 'access'})));
  return 'header.${claims.replaceAll('=', '')}.signature';
}

class _Consent implements ConsentStorage {
  String? agreed;
  String? recordedValue;

  @override
  Future<String?> agreedVersion() async => agreed;

  @override
  Future<void> agree(String version) async => agreed = version;

  @override
  Future<String?> recorded() async => recordedValue;

  @override
  Future<void> markRecorded(String accountAndVersion) async => recordedValue = accountAndVersion;

  @override
  Future<void> clear() async => agreed = recordedValue = null;
}

class _Tokens implements TokenStorage {
  String? access;

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => access == null ? null : 'refresh';

  @override
  Future<void> save(String accessToken, String refreshToken) async => access = accessToken;

  @override
  Future<void> clear() async => access = null;
}

/// The server's consent endpoint: records the versions it receives, or fails
/// while [down] is set.
class _Server implements AccountRepository {
  final versions = <String>[];
  bool down = false;
  Completer<void>? slow;

  @override
  Future<void> recordConsent({required String textVersion}) async {
    await slow?.future;
    if (down) {
      throw DioException(requestOptions: RequestOptions(path: '/consents'), type: DioExceptionType.connectionError);
    }
    versions.add(textVersion);
  }

  @override
  Future<void> deleteAccount() async {}
}

/// Logs in as the phone number's account, like the backend.
class _Auth implements AuthRepository {
  _Auth(this.tokens);

  final _Tokens tokens;
  bool wrongPassword = false;

  @override
  Future<void> login({required String phone, required String password}) async {
    if (wrongPassword) {
      final options = RequestOptions(path: '/auth/login');
      throw DioException(requestOptions: options, response: Response(requestOptions: options, statusCode: 401));
    }
    tokens.access = _token('account-$phone');
  }

  @override
  Future<void> register({required String phone, required String password, String? name}) =>
      login(phone: phone, password: password);

  @override
  Future<void> logout() => tokens.clear();

  @override
  Future<bool> hasSession() async => tokens.access != null;
}

class _NoLocale implements LocaleStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String code) async {}
}

void main() {
  late _Consent consent;
  late _Tokens tokens;
  late _Server server;
  late ConsentRecorder recorder;

  setUp(() {
    consent = _Consent();
    tokens = _Tokens();
    server = _Server();
    recorder = ConsentRecorder(consent, tokens, server);
  });

  group('ConsentRecorder', () {
    test('sends nothing before the user agreed, or without a session', () async {
      tokens.access = _token('user-1');
      await recorder.record();
      expect(server.versions, isEmpty);

      tokens.access = null;
      consent.agreed = '2026-12-22';
      await recorder.record();
      expect(server.versions, isEmpty);
    });

    test('sends a version once per account', () async {
      consent.agreed = '2026-12-22';
      tokens.access = _token('user-1');

      await recorder.record();
      await recorder.record();
      expect(server.versions, ['2026-12-22']);

      // Another account on this phone gets its own record.
      tokens.access = _token('user-2');
      await recorder.record();
      expect(server.versions, ['2026-12-22', '2026-12-22']);

      // A newer consent text agreed to is sent again.
      consent.agreed = '2027-03-01';
      await recorder.record();
      await recorder.record();
      expect(server.versions, ['2026-12-22', '2026-12-22', '2027-03-01']);
    });

    test('a failure does not reach the app and is retried next time', () async {
      consent.agreed = '2026-12-22';
      tokens.access = _token('user-1');
      server.down = true;

      await expectLater(recorder.record(), completes);
      expect(server.versions, isEmpty);
      expect(consent.recordedValue, isNull);

      server.down = false;
      await recorder.record();
      await recorder.record();
      expect(server.versions, ['2026-12-22']);
    });

    test('calls made while one runs share its request', () async {
      consent.agreed = '2026-12-22';
      tokens.access = _token('user-1');
      final slow = server.slow = Completer<void>();

      final first = recorder.record();
      final second = recorder.record();
      slow.complete();
      await Future.wait([first, second]);

      expect(server.versions, ['2026-12-22']);
    });

    test('a token it cannot read still records only once', () async {
      consent.agreed = '2026-12-22';
      tokens.access = 'not-a-jwt';

      await recorder.record();
      await recorder.record();
      expect(server.versions, ['2026-12-22']);
    });
  });

  group('in the app', () {
    late _Auth auth;

    setUp(() => auth = _Auth(tokens));

    ProviderContainer app() {
      final container = ProviderContainer(overrides: [
        consentStorageProvider.overrideWithValue(consent),
        tokenStorageProvider.overrideWithValue(tokens),
        accountRepositoryProvider.overrideWithValue(server),
        authRepositoryProvider.overrideWithValue(auth),
        localeStorageProvider.overrideWithValue(_NoLocale()),
      ]);
      addTearDown(container.dispose);
      return container;
    }

    test('the onboarding stores the version agreed to; an older one asks again', () async {
      final container = app();
      expect(await container.read(onboardingControllerProvider.future), isFalse);

      await container.read(onboardingControllerProvider.notifier).finish();
      expect(consent.agreed, AppStrings.consentTextVersion);
      expect(container.read(onboardingControllerProvider).value, isTrue);
      // Not logged in yet: nothing is sent.
      await pumpEventQueue();
      expect(server.versions, isEmpty);

      consent.agreed = '2020-01-01';
      container.invalidate(onboardingControllerProvider);
      expect(await container.read(onboardingControllerProvider.future), isFalse);
    });

    test('logging in sends the consent given before it, a failed login sends nothing', () async {
      consent.agreed = AppStrings.consentTextVersion;
      final container = app();
      final controller = container.read(authControllerProvider.notifier);
      await pumpEventQueue();

      auth.wrongPassword = true;
      await controller.login('+77000000001', 'wrong');
      await pumpEventQueue();
      expect(server.versions, isEmpty);

      auth.wrongPassword = false;
      await controller.login('+77000000001', 'secret123');
      await pumpEventQueue();
      expect(server.versions, [AppStrings.consentTextVersion]);
    });

    test('a start with a saved session sends a consent that failed before', () async {
      consent.agreed = AppStrings.consentTextVersion;
      tokens.access = _token('user-1');
      final container = app();

      container.read(authControllerProvider);
      await pumpEventQueue();

      expect(container.read(authControllerProvider).status, AuthStatus.authenticated);
      expect(server.versions, [AppStrings.consentTextVersion]);
    });

    test('agreeing to a newer text while logged in sends it at once', () async {
      consent.agreed = '2020-01-01';
      tokens.access = _token('user-1');
      final container = app();

      await container.read(onboardingControllerProvider.notifier).finish();
      await pumpEventQueue();

      expect(server.versions, [AppStrings.consentTextVersion]);
    });
  });
}
