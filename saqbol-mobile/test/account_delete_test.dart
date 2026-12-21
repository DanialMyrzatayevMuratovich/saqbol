import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/app.dart';
import 'package:saqbol_mobile/src/core/credentials_storage.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/preferences_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/core/token_storage.dart';
import 'package:saqbol_mobile/src/features/account/account_repository.dart';
import 'package:saqbol_mobile/src/features/auth/auth_controller.dart';
import 'package:saqbol_mobile/src/features/auth/auth_repository.dart';
import 'package:saqbol_mobile/src/features/guard/guard_controller.dart';
import 'package:saqbol_mobile/src/features/history/history_models.dart';
import 'package:saqbol_mobile/src/features/history/history_repository.dart';
import 'package:saqbol_mobile/src/features/home/home_screen.dart';
import 'package:saqbol_mobile/src/features/onboarding/onboarding_screen.dart';

class _SignedIn extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.authenticated);
}

/// The server's account endpoint: deleting answers with [status] (204 = done).
class _Account implements AccountRepository {
  int deletions = 0;
  int status = 204;

  @override
  Future<void> recordConsent({required String textVersion}) async {}

  @override
  Future<void> deleteAccount() async {
    deletions++;
    if (status != 204) {
      final options = RequestOptions(path: '/account');
      throw DioException(requestOptions: options, response: Response(requestOptions: options, statusCode: status));
    }
  }
}

class _Tokens implements TokenStorage {
  String? access = 'access';

  @override
  Future<String?> readAccess() async => access;

  @override
  Future<String?> readRefresh() async => access;

  @override
  Future<void> save(String accessToken, String refreshToken) async => access = accessToken;

  @override
  Future<void> clear() async => access = null;
}

class _Auth implements AuthRepository {
  _Auth(this.tokens);

  final _Tokens tokens;

  @override
  Future<void> login({required String phone, required String password}) async {}

  @override
  Future<void> register({required String phone, required String password, String? name}) async {}

  @override
  Future<void> logout() => tokens.clear();

  @override
  Future<bool> hasSession() async => tokens.access != null;
}

class _Credentials implements CredentialsStorage {
  SavedCredentials? saved = const SavedCredentials('+77000000001', 'secret123');

  @override
  Future<SavedCredentials?> read() async => saved;

  @override
  Future<void> save(String phone, String password) async => saved = SavedCredentials(phone, password);

  @override
  Future<void> clear() async => saved = null;
}

class _Consent implements ConsentStorage {
  String? agreed = AppStrings.consentTextVersion;
  String? recordedValue = 'user-1|${AppStrings.consentTextVersion}';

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

class _NoHistory extends HistoryRepository {
  _NoHistory() : super(Dio());

  @override
  Future<List<HistoryItem>> list({String? channel, int limit = 50}) async => const [];

  @override
  Future<HistorySummary> summary({int days = 7}) async =>
      const HistorySummary(checked: 0, scam: 0, suspicious: 0, threats: []);
}

class _NoLocale implements LocaleStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String code) async {}
}

class _NoTheme implements ThemeStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String mode) async {}
}

void main() {
  const ru = AppStrings(AppLocale.ru);
  late _Account account;
  late _Tokens tokens;
  late _Credentials credentials;
  late _Consent consent;

  Future<void> openSettings(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    account = _Account();
    tokens = _Tokens();
    credentials = _Credentials();
    consent = _Consent();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(_SignedIn.new),
        accountRepositoryProvider.overrideWithValue(account),
        authRepositoryProvider.overrideWithValue(_Auth(tokens)),
        tokenStorageProvider.overrideWithValue(tokens),
        credentialsStorageProvider.overrideWithValue(credentials),
        consentStorageProvider.overrideWithValue(consent),
        historyRepositoryProvider.overrideWithValue(_NoHistory()),
        localeStorageProvider.overrideWithValue(_NoLocale()),
        themeStorageProvider.overrideWithValue(_NoTheme()),
        // Keeps the SMS and call plugins out of the test.
        guardSupportedProvider.overrideWithValue(false),
      ],
      child: const SaqBolApp(),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text(ru.tabSettings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(ru.deleteAccount));
    await tester.pumpAndSettle();
  }

  testWidgets('the dialog says what is deleted, and cancelling keeps the account', (tester) async {
    await openSettings(tester);

    expect(find.text(ru.deleteAccountTitle), findsOneWidget);
    expect(find.text(ru.deleteAccountBody), findsOneWidget);
    await tester.tap(find.text(ru.cancel));
    await tester.pumpAndSettle();

    expect(account.deletions, 0);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tokens.access, isNotNull);
  });

  testWidgets('a deleted account leaves nothing on the phone and returns to the consent', (tester) async {
    await openSettings(tester);

    await tester.tap(find.text(ru.deleteAccountConfirm));
    await tester.pumpAndSettle();

    expect(account.deletions, 1);
    expect(tokens.access, isNull);
    expect(credentials.saved, isNull);
    expect(consent.agreed, isNull);
    expect(consent.recordedValue, isNull);
    // The next account agrees to the consent text again before logging in.
    expect(find.byType(HomeScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });

  testWidgets('when the server cannot delete it, the user stays logged in and is told', (tester) async {
    await openSettings(tester);
    account.status = 500;

    await tester.tap(find.text(ru.deleteAccountConfirm));
    await tester.pumpAndSettle();

    expect(account.deletions, 1);
    expect(find.text(ru.deleteAccountFailed), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(tokens.access, isNotNull);
    expect(credentials.saved, isNotNull);
    expect(consent.agreed, AppStrings.consentTextVersion);
  });

  testWidgets('an account the server no longer has is cleared from the phone too', (tester) async {
    await openSettings(tester);
    account.status = 404;

    await tester.tap(find.text(ru.deleteAccountConfirm));
    await tester.pumpAndSettle();

    expect(tokens.access, isNull);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text(ru.deleteAccountFailed), findsNothing);
  });
}
