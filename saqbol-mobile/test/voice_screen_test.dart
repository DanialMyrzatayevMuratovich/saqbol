import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/voice/speech_locale.dart';
import 'package:saqbol_mobile/src/features/voice/voice_controller.dart';
import 'package:saqbol_mobile/src/features/voice/voice_screen.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

class _Session extends VoiceController {
  _Session(this.initial);

  final VoiceState initial;

  @override
  VoiceState build() => initial;
}

Future<void> _show(WidgetTester tester, AppLocale ui, VoiceState state) async {
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(ProviderScope(
    overrides: [
      stringsProvider.overrideWithValue(AppStrings(ui)),
      voiceControllerProvider.overrideWith(() => _Session(state)),
    ],
    child: MaterialApp(
      theme: buildAppTheme(Brightness.dark),
      home: const Scaffold(body: VoiceScreen()),
    ),
  ));
  await tester.pump();
}

void main() {
  const kk = AppStrings(AppLocale.kk);
  const ru = AppStrings(AppLocale.ru);

  testWidgets('kazakh in use: the language is named, no fallback note', (tester) async {
    await _show(
      tester,
      AppLocale.kk,
      const VoiceState(
        active: true,
        listening: true,
        recogniser: SpeechLocaleChoice(localeId: 'kk_KZ', language: AppLocale.kk),
      ),
    );

    expect(find.text('Сөйлеу қазақ тілінде танылады (kk_KZ)'), findsOneWidget);
    expect(find.text(kk.kazakhSpeechUnavailable(AppLocale.kk)), findsNothing);
    expect(find.byIcon(Icons.translate_rounded), findsNothing);
  });

  testWidgets('no kazakh on the phone: russian is named and the note says why', (tester) async {
    await _show(
      tester,
      AppLocale.kk,
      const VoiceState(
        active: true,
        listening: true,
        recogniser: SpeechLocaleChoice(localeId: 'ru_RU', language: AppLocale.ru, kazakhUnavailable: true),
      ),
    );

    expect(find.text('Сөйлеу орыс тілінде танылады (ru_RU)'), findsOneWidget);
    expect(find.text(kk.kazakhSpeechUnavailable(AppLocale.ru)), findsOneWidget);
  });

  testWidgets('the phone default recogniser is named without an id', (tester) async {
    await _show(
      tester,
      AppLocale.ru,
      const VoiceState(active: true, recogniser: SpeechLocaleChoice()),
    );

    expect(find.text(ru.speechLanguage(null)), findsOneWidget);
  });

  testWidgets('a finished session shows no recogniser', (tester) async {
    await _show(
      tester,
      AppLocale.kk,
      const VoiceState(recogniser: SpeechLocaleChoice(localeId: 'ru_RU', language: AppLocale.ru, kazakhUnavailable: true)),
    );

    expect(find.textContaining('танылады'), findsNothing);
    expect(find.text(kk.startListening), findsOneWidget);
  });
}
