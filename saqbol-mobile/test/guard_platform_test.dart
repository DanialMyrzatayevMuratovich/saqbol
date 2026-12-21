import 'package:another_telephony/telephony.dart' show MessageHandler;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/preferences_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/dashboard/dashboard_screen.dart';
import 'package:saqbol_mobile/src/features/guard/guard_controller.dart';
import 'package:saqbol_mobile/src/features/guard/inbox_message.dart';
import 'package:saqbol_mobile/src/features/guard/sms_reader.dart';
import 'package:saqbol_mobile/src/features/history/history_models.dart';
import 'package:saqbol_mobile/src/features/history/history_repository.dart';
import 'package:saqbol_mobile/src/features/onboarding/onboarding_screen.dart';
import 'package:saqbol_mobile/src/features/settings/settings_screen.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

/// Records every use of the phone's SMS.
class _Sms extends SmsReader {
  _Sms() : super(telephony: null);

  final calls = <String>[];

  @override
  Future<bool> requestPermissions() async {
    calls.add('requestPermissions');
    return true;
  }

  @override
  Future<bool> hasPermission() async {
    calls.add('hasPermission');
    return true;
  }

  @override
  Future<List<InboxMessage>> readInbox({int limit = 200}) async {
    calls.add('readInbox');
    return const [];
  }

  @override
  void listen({
    required void Function(InboxMessage message) onMessage,
    required MessageHandler onBackgroundMessage,
  }) {
    calls.add('listen');
  }
}

/// The user turned automatic SMS checks on in an earlier run.
class _WasOn implements GuardPrefs {
  @override
  Future<bool> isSmsGuardOn() async => true;

  @override
  Future<void> setSmsGuardOn() async {}
}

class _NoHistory extends HistoryRepository {
  _NoHistory() : super(Dio());

  @override
  Future<HistorySummary> summary({int days = 7}) async =>
      const HistorySummary(checked: 0, scam: 0, suspicious: 0, threats: []);
}

class _MemoryLocale implements LocaleStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String code) async {}
}

class _MemoryTheme implements ThemeStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String mode) async {}
}

/// An iPhone, as far as SMS and call screening go.
final _iPhone = guardSupportedProvider.overrideWithValue(false);

Future<void> _show(WidgetTester tester, Widget screen, {required bool android}) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      guardSupportedProvider.overrideWithValue(android),
      historyRepositoryProvider.overrideWithValue(_NoHistory()),
      localeStorageProvider.overrideWithValue(_MemoryLocale()),
      themeStorageProvider.overrideWithValue(_MemoryTheme()),
      stringsProvider.overrideWithValue(const AppStrings(AppLocale.en)),
    ],
    child: MaterialApp(theme: buildAppTheme(Brightness.light), home: Scaffold(body: screen)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  const en = AppStrings(AppLocale.en);

  group('the guard controller', () {
    test('off Android it touches no SMS, even when the guard was on before', () async {
      final sms = _Sms();
      final container = ProviderContainer(overrides: [
        _iPhone,
        smsReaderProvider.overrideWithValue(sms),
        guardPrefsProvider.overrideWithValue(_WasOn()),
      ]);
      addTearDown(container.dispose);
      final guard = container.read(guardControllerProvider.notifier);

      await guard.restore();
      await guard.startWatching();
      await guard.scanInbox();
      await guard.requestPermission();
      await guard.refreshPermission();

      expect(sms.calls, isEmpty);
      final state = container.read(guardControllerProvider);
      expect(state.status, GuardStatus.idle);
      expect(state.watching, isFalse);
    });

    test('on Android the same restore starts watching again', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const notifications = MethodChannel('dexterous.com/flutter/local_notifications');
      messenger.setMockMethodCallHandler(notifications, (call) async => true);
      addTearDown(() => messenger.setMockMethodCallHandler(notifications, null));

      final sms = _Sms();
      final container = ProviderContainer(overrides: [
        guardSupportedProvider.overrideWithValue(true),
        smsReaderProvider.overrideWithValue(sms),
        guardPrefsProvider.overrideWithValue(_WasOn()),
      ]);
      addTearDown(container.dispose);

      await container.read(guardControllerProvider.notifier).restore();

      expect(sms.calls, contains('listen'));
      expect(container.read(guardControllerProvider).watching, isTrue);
    });
  });

  testWidgets('Home on an iPhone explains the checks instead of offering to turn them on', (tester) async {
    await _show(tester, const DashboardScreen(), android: false);

    expect(find.text(en.manualChecksTitle), findsOneWidget);
    expect(find.text(en.guardAndroidOnlyBody), findsOneWidget);
    expect(find.text(en.offTitle), findsNothing);
    expect(find.widgetWithText(FilledButton, en.turnOn), findsNothing);
  });

  testWidgets('Home on Android still offers to turn protection on', (tester) async {
    await _show(tester, const DashboardScreen(), android: true);

    expect(find.text(en.offTitle), findsOneWidget);
    expect(find.widgetWithText(FilledButton, en.turnOn), findsOneWidget);
    expect(find.text(en.guardAndroidOnlyBody), findsNothing);
  });

  testWidgets('Settings on an iPhone say why SMS and call checks are missing', (tester) async {
    await _show(tester, const SettingsScreen(), android: false);

    expect(find.text(en.guardAndroidOnlyBody), findsOneWidget);
    expect(find.text(en.androidOnly), findsNWidgets(2));
    expect(find.widgetWithText(FilledButton, en.turnOn), findsNothing);
    expect(find.text(en.guardScanButton), findsNothing);
  });

  testWidgets('onboarding on an iPhone marks background protection as Android only', (tester) async {
    await _show(tester, const OnboardingScreen(), android: false);
    await tester.tap(find.text(en.onbNext));
    await tester.pumpAndSettle();

    expect(find.text(en.onbFeature2Title), findsOneWidget);
    expect(find.text(en.androidOnly), findsOneWidget);
  });
}
