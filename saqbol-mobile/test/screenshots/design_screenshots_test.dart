// Screenshots of every design v2 screen, numbered like the mockups, for the
// pull request and the thesis. Not part of the normal test run:
//
//   flutter test --update-goldens --dart-define=SCREENSHOTS=true test/screenshots
//
// writes test/screenshots/out/*.png (git-ignored). Phone numbers are masked.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/auth/login_screen.dart';
import 'package:saqbol_mobile/src/features/guard/guard_controller.dart';
import 'package:saqbol_mobile/src/features/guard/inbox_message.dart';
import 'package:saqbol_mobile/src/features/home/home_screen.dart';
import 'package:saqbol_mobile/src/features/home/shell_tab.dart';
import 'package:saqbol_mobile/src/features/onboarding/onboarding_screen.dart';
import 'package:saqbol_mobile/src/features/sms/sms_models.dart';
import 'package:saqbol_mobile/src/features/sms/sms_repository.dart';
import 'package:saqbol_mobile/src/features/voice/call_alert_screen.dart';
import 'package:saqbol_mobile/src/features/voice/voice_controller.dart';

import '../support/design_fakes.dart';

const _enabled = bool.fromEnvironment('SCREENSHOTS');

class _Tab extends ShellTabController {
  _Tab(this.tab);

  final ShellTab tab;

  @override
  ShellTab build() => tab;
}

/// Answers every check with [result], whatever the text.
class _Sms implements SmsRepository {
  _Sms(this.result);

  final SmsCheckResult result;

  @override
  Future<SmsCheckResult> check({required String text, String? sourceNumber}) async => result;

  @override
  Future<List<SmsCheckResult>> checkBatch(List<InboxMessage> messages) async => const [];
}

const _scamText = 'Служба безопасности банка. Ваша карта заблокирована, назовите код из смс';
const _safeText = 'Мам, я задержусь, буду в восемь. Купи хлеб, пожалуйста';

const _scam = SmsCheckResult(
  messageId: 'm1',
  verdict: 'scam',
  probability: 0.94,
  category: 'fake_bank',
  triggers: ['Служба безопасности банка.', 'код из смс'],
  advice: '',
  modelVersion: '',
  originalText: _scamText,
);

const _safe = SmsCheckResult(
  messageId: 'm2',
  verdict: 'safe',
  probability: 0.08,
  category: '',
  triggers: [],
  advice: '',
  modelVersion: '',
  originalText: _safeText,
);

const _call = VoiceState(
  active: true,
  listening: true,
  probability: 0.12,
  verdict: 'safe',
  transcript: '— Здравствуйте, это служба поддержки банка. — Слушаю вас. — Мы заметили подозрительный перевод с вашей карты…',
);

const _alert = VoiceState(
  active: true,
  listening: true,
  probability: 0.91,
  verdict: 'scam',
  category: 'fake_police',
  triggers: ['безопасный счёт', 'никому не говорите'],
  alerted: true,
);

const _alertKk = VoiceState(
  active: true,
  listening: true,
  probability: 0.91,
  verdict: 'scam',
  category: 'fake_police',
  triggers: ['қауіпсіз шот', 'ешкімге айтпаңыз'],
  alerted: true,
);

Future<void> _shot(
  WidgetTester tester,
  String file,
  Widget home, {
  TargetPlatform platform = TargetPlatform.iOS,
  Brightness brightness = Brightness.light,
  AppLocale locale = AppLocale.ru,
  VoiceState voice = const VoiceState(),
  GuardState guard = const GuardState(),
  List<Override> overrides = const [],
  double height = 852,
  bool settle = true,
  Future<void> Function(WidgetTester tester)? act,
}) async {
  // iPhone 16: 393 x 852 pt at 2x, with the status bar and home indicator.
  tester.view.physicalSize = Size(393 * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 54 * 2, bottom: 34 * 2);
  tester.view.viewPadding = const FakeViewPadding(top: 54 * 2, bottom: 34 * 2);
  addTearDown(tester.view.reset);
  debugDefaultTargetPlatformOverride = platform;

  await tester.pumpWidget(designApp(
    home,
    brightness: brightness,
    locale: locale,
    voice: voice,
    guard: guard,
    overrides: overrides,
  ));
  // The live call pulses and counts seconds, so it never settles.
  settle ? await tester.pumpAndSettle() : await tester.pump(const Duration(milliseconds: 1300));
  if (act != null) await act(tester);
  await expectLater(find.byType(MaterialApp), matchesGoldenFile('out/$file.png'));
  await tester.pumpWidget(const SizedBox());
  debugDefaultTargetPlatformOverride = null;
}

Future<void> _check(WidgetTester tester, String text, {String sender = ''}) async {
  await tester.enterText(find.byType(TextField).first, text);
  if (sender.isNotEmpty) await tester.enterText(find.byType(TextField).at(1), sender);
  await tester.tap(find.text('Проверить'));
  await tester.pumpAndSettle();
}

Override _tab(ShellTab tab) => shellTabProvider.overrideWith(() => _Tab(tab));

void main() {
  setUpAll(() async {
    await initializeDateFormatting();
    await loadNunito();
    await loadMaterialIcons();
  });

  group('design v2 screenshots', skip: !_enabled, () {
    testWidgets('01 Онбординг', (t) => _shot(t, '01 Онбординг', const OnboardingScreen()));
    testWidgets('02 Вход', (t) => _shot(t, '02 Вход', const LoginScreen()));
    testWidgets('03 Главная', (t) => _shot(t, '03 Главная', const HomeScreen(), overrides: [_tab(ShellTab.home)]));
    testWidgets('04 Проверка SMS', (t) => _shot(t, '04 Проверка SMS', const HomeScreen(), overrides: [_tab(ShellTab.check)], act: (tester) async {
          await tester.enterText(find.byType(TextField).first, _scamText);
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
        }));
    testWidgets('05 Вердикт — мошенничество', (t) => _shot(t, '05 Вердикт — мошенничество', const HomeScreen(),
        overrides: [_tab(ShellTab.check), smsRepositoryProvider.overrideWithValue(_Sms(_scam))],
        act: (tester) => _check(tester, _scamText, sender: '+7 XXX XXX XX XX')));
    testWidgets('06 Вердикт — безопасно', (t) => _shot(t, '06 Вердикт — безопасно', const HomeScreen(),
        overrides: [_tab(ShellTab.check), smsRepositoryProvider.overrideWithValue(_Sms(_safe))],
        act: (tester) => _check(tester, _safeText, sender: '+7 XXX XXX XX XX')));
    testWidgets('07 Звонок — идёт проверка', (t) => _shot(t, '07 Звонок — идёт проверка', const HomeScreen(),
        overrides: [_tab(ShellTab.call)], voice: _call, settle: false));
    testWidgets('08 Звонок — тревога', (t) => _shot(t, '08 Звонок — тревога', const CallAlertScreen(), voice: _alert));
    testWidgets('09 Звонок — тревога (қазақша)', (t) => _shot(t, '09 Звонок — тревога (қазақша)', const CallAlertScreen(),
        voice: _alertKk, locale: AppLocale.kk));
    testWidgets('10 История', (t) => _shot(t, '10 История', const HomeScreen(), overrides: [_tab(ShellTab.history)]));
    testWidgets('11 Настройки', (t) => _shot(t, '11 Настройки', const HomeScreen(), overrides: [_tab(ShellTab.settings)], height: 1130));
    testWidgets('12 Главная — тёмная тема', (t) => _shot(t, '12 Главная — тёмная тема', const HomeScreen(),
        overrides: [_tab(ShellTab.home)], brightness: Brightness.dark));
    testWidgets('13 Вердикт — тёмная тема', (t) => _shot(t, '13 Вердикт — тёмная тема', const HomeScreen(),
        overrides: [_tab(ShellTab.check), smsRepositoryProvider.overrideWithValue(_Sms(_scam))],
        brightness: Brightness.dark, act: (tester) => _check(tester, _scamText, sender: '+7 XXX XXX XX XX')));

    // Android keeps its background protection: the same screens there.
    testWidgets('A03 Главная — Android', (t) => _shot(t, 'A03 Главная — Android', const HomeScreen(),
        platform: TargetPlatform.android, overrides: [_tab(ShellTab.home)], guard: const GuardState(watching: true)));
    testWidgets('A11 Настройки — Android', (t) => _shot(t, 'A11 Настройки — Android', const HomeScreen(),
        platform: TargetPlatform.android, overrides: [_tab(ShellTab.settings)], guard: const GuardState(watching: true), height: 1240));
    testWidgets('K03 Главная — қазақша', (t) => _shot(t, 'K03 Главная — қазақша', const HomeScreen(),
        overrides: [_tab(ShellTab.home)], locale: AppLocale.kk));
  });
}
