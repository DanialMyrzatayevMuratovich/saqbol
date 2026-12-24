import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/auth/login_screen.dart';
import 'package:saqbol_mobile/src/features/dashboard/dashboard_screen.dart';
import 'package:saqbol_mobile/src/features/history/history_screen.dart';
import 'package:saqbol_mobile/src/features/history/history_tile.dart';
import 'package:saqbol_mobile/src/features/home/home_screen.dart';
import 'package:saqbol_mobile/src/features/onboarding/onboarding_screen.dart';
import 'package:saqbol_mobile/src/features/settings/settings_screen.dart';
import 'package:saqbol_mobile/src/features/sms/sms_check_screen.dart';
import 'package:saqbol_mobile/src/features/sms/sms_models.dart';
import 'package:saqbol_mobile/src/features/sms/widgets/verdict_card.dart';
import 'package:saqbol_mobile/src/features/voice/call_alert_screen.dart';
import 'package:saqbol_mobile/src/features/voice/voice_controller.dart';
import 'package:saqbol_mobile/src/features/voice/voice_screen.dart';

import 'support/design_fakes.dart';

const _scam = SmsCheckResult(
  messageId: 'm1',
  verdict: 'scam',
  probability: 0.94,
  category: 'fake_bank',
  triggers: ['Служба безопасности банка', 'код из смс'],
  advice: '',
  modelVersion: 'baseline-tfidf-logreg-v1',
  originalText: 'Служба безопасности банка. Ваша карта заблокирована, назовите код из смс',
);

const _listening = VoiceState(
  active: true,
  listening: true,
  probability: 0.91,
  verdict: 'scam',
  category: 'fake_police',
  triggers: ['безопасный счёт', 'никому не говорите'],
  transcript: '— Здравствуйте, это служба поддержки банка. — Слушаю вас. — Мы заметили подозрительный перевод с вашей карты…',
  alerted: true,
);

/// Every screen, as a 320 pt wide phone with text at 130 % shows it.
final _screens = <String, Widget>{
  'onboarding': const OnboardingScreen(),
  'login': const LoginScreen(),
  'home (shell)': const HomeScreen(),
  'dashboard': const Scaffold(body: DashboardScreen()),
  'sms check': const Scaffold(body: SmsCheckScreen()),
  'result': Scaffold(body: ListView(padding: const EdgeInsets.all(20), children: const [VerdictResult(result: _scam, sender: '+7 XXX XXX XX XX')])),
  'call': const Scaffold(body: VoiceScreen()),
  'call alert': const CallAlertScreen(),
  'history': const Scaffold(body: HistoryScreen()),
  'settings': const Scaffold(body: SettingsScreen()),
};

void main() {
  setUpAll(loadNunito);

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final locale in [AppLocale.ru, AppLocale.kk, AppLocale.en]) {
      for (final brightness in Brightness.values) {
        for (final MapEntry(key: name, value: screen) in _screens.entries) {
          testWidgets('${platform.name} ${locale.name} ${brightness.name}: $name fits 320 pt at 130 % text', (tester) async {
            tester.view.physicalSize = const Size(640, 1136); // 320 x 568 pt
            tester.view.devicePixelRatio = 2;
            tester.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(tester.view.reset);
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            debugDefaultTargetPlatformOverride = platform;

            await tester.pumpWidget(designApp(screen, brightness: brightness, locale: locale, voice: _listening));
            await tester.pump(const Duration(milliseconds: 500));

            // An overflow would have been reported as an exception.
            expect(tester.takeException(), isNull);
            // Nothing is cut with “…” either, except the one-line previews of
            // History rows, which the mockup cuts on purpose.
            final rows = find.byType(HistoryTile, skipOffstage: false).evaluate().map((e) => e.renderObject).toSet();
            bool inRow(RenderObject object) {
              for (RenderObject? node = object; node != null; node = node.parent) {
                if (rows.contains(node)) return true;
              }
              return false;
            }
            final cut = [
              for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>())
                if (paragraph.didExceedMaxLines && !inRow(paragraph)) paragraph.text.toPlainText(),
            ];
            expect(cut, isEmpty, reason: 'cut with an ellipsis');
            // And no line breaks inside a word («Проверит / ь»).
            final letter = RegExp(r'[A-Za-zА-Яа-яЁёӘәҒғҚқҢңӨөҰұҮүҺһІі]');
            final broken = <String>[];
            for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>()) {
              final text = paragraph.text.toPlainText();
              // The same layout as the paragraph, to read where its lines end.
              final painter = TextPainter(
                text: paragraph.text,
                textDirection: paragraph.textDirection,
                textScaler: paragraph.textScaler,
                maxLines: paragraph.maxLines,
                textWidthBasis: paragraph.textWidthBasis,
                strutStyle: paragraph.strutStyle,
              )..layout(maxWidth: paragraph.constraints.maxWidth);
              final lines = painter.computeLineMetrics();
              for (final line in lines.take(lines.length > 1 ? lines.length - 1 : 0)) {
                final end = painter.getPositionForOffset(Offset(line.left + line.width + 1, line.baseline - line.ascent / 2)).offset;
                if (end > 0 && end < text.length && letter.hasMatch(text[end - 1]) && letter.hasMatch(text[end])) {
                  broken.add('${text.substring(0, end)} / ${text.substring(end)}');
                }
              }
              painter.dispose();
            }
            expect(broken, isEmpty, reason: 'a word broken across lines');
            await tester.pumpWidget(const SizedBox());
            debugDefaultTargetPlatformOverride = null;
          });
        }
      }
    }
  }
}
