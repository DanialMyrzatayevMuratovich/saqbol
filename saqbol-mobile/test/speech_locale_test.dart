import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/voice/speech_locale.dart';
import 'package:speech_to_text/speech_to_text.dart';

const _kk = AppLocale.kk;
const _ru = AppLocale.ru;
const _en = AppLocale.en;

void main() {
  group('pickSpeechLocale', () {
    test('the kazakh interface listens in kazakh, however the phone writes the id', () {
      for (final id in ['kk_KZ', 'kk-KZ', 'kk', 'KK_kz', 'kk_']) {
        final choice = pickSpeechLocale(_kk, ['en_US', id, 'ru_RU']);
        expect(choice.language, _kk, reason: id);
        expect(choice.kazakhUnavailable, isFalse, reason: id);
      }
      expect(pickSpeechLocale(_kk, ['ru-RU', 'kk-KZ']).localeId, 'kk-KZ');
      // A phone language set without a region is listed as "kk_".
      expect(pickSpeechLocale(_kk, ['kk_']).localeId, 'kk');
    });

    test('without kazakh the kazakh interface listens in russian and says so', () {
      expect(
        pickSpeechLocale(_kk, ['en_US', 'ru_RU']),
        const SpeechLocaleChoice(localeId: 'ru_RU', language: _ru, kazakhUnavailable: true),
      );
      // Another language that merely starts with "kk" is not Kazakh.
      expect(pickSpeechLocale(_kk, ['kkj_CM', 'ru-RU']).localeId, 'ru-RU');
    });

    test('a language the phone does not offer goes to its default recogniser', () {
      expect(pickSpeechLocale(_kk, ['en_US']), const SpeechLocaleChoice(kazakhUnavailable: true));
      expect(pickSpeechLocale(_kk, const []), const SpeechLocaleChoice(kazakhUnavailable: true));
      expect(pickSpeechLocale(_ru, ['kk_KZ', 'en_US']), const SpeechLocaleChoice());
      expect(pickSpeechLocale(_en, ['ru_RU']), const SpeechLocaleChoice());
      expect(pickSpeechLocale(_ru, const []).localeId, isNull);
    });

    test('the russian and english interfaces keep their own language', () {
      expect(pickSpeechLocale(_ru, ['kk_KZ', 'ru_RU']), const SpeechLocaleChoice(localeId: 'ru_RU', language: _ru));
      expect(pickSpeechLocale(_en, ['ru_RU', 'en_US']), const SpeechLocaleChoice(localeId: 'en_US', language: _en));
    });

    test('the home region wins, any region will do', () {
      // Phones in Kazakhstan often list ru_KZ, their own language, first.
      expect(pickSpeechLocale(_ru, ['ru_KZ', 'ru_RU']).localeId, 'ru_RU');
      expect(pickSpeechLocale(_ru, ['ru_KZ']).localeId, 'ru_KZ');
      expect(pickSpeechLocale(_en, ['en_GB', 'en_US', 'en_IN']).localeId, 'en_US');
      expect(pickSpeechLocale(_en, ['en-GB', 'en-IN']).localeId, 'en-GB');
    });
  });

  group('speechFallback', () {
    test('refused kazakh moves to russian, still saying kazakh is missing', () {
      const kazakh = SpeechLocaleChoice(localeId: 'kk-KZ', language: _kk);
      expect(
        speechFallback(kazakh, ['kk-KZ', 'ru-RU']),
        const SpeechLocaleChoice(localeId: 'ru-RU', language: _ru, kazakhUnavailable: true),
      );
      expect(speechFallback(kazakh, ['kk-KZ']), const SpeechLocaleChoice(kazakhUnavailable: true));
    });

    test('any other refused language moves to the default recogniser, and that is the end', () {
      const russian = SpeechLocaleChoice(localeId: 'ru_RU', language: _ru, kazakhUnavailable: true);
      expect(speechFallback(russian, ['ru_RU']), const SpeechLocaleChoice(kazakhUnavailable: true));
      expect(speechFallback(const SpeechLocaleChoice(localeId: 'en_US', language: _en), ['en_US']), const SpeechLocaleChoice());
      expect(speechFallback(const SpeechLocaleChoice(), const []), isNull);
    });
  });

  group('readSpeechLocaleIds', () {
    test('returns the ids the recogniser lists', () async {
      final ids = await readSpeechLocaleIds(() async => [LocaleName('kk_KZ', 'Kazakh'), LocaleName('ru_RU', 'Russian')]);
      expect(ids, ['kk_KZ', 'ru_RU']);
    });

    test('a recogniser that fails or never answers lists nothing', () async {
      expect(await readSpeechLocaleIds(() async => throw StateError('no recogniser')), isEmpty);
      final silent = Completer<List<LocaleName>>();
      expect(await readSpeechLocaleIds(() => silent.future, timeout: const Duration(milliseconds: 10)), isEmpty);
    });
  });
}
