import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/strings.dart';

void main() {
  const ru = AppStrings(AppLocale.ru);
  const kk = AppStrings(AppLocale.kk);
  const en = AppStrings(AppLocale.en);

  test('russian, kazakh and english strings differ', () {
    expect(ru.login, 'Войти');
    expect(kk.login, 'Кіру');
    expect(en.login, 'Log in');
    expect(ru.tabCall, isNot(equals(kk.tabCall)));
    expect(en.tabCall, isNot(equals(ru.tabCall)));
  });

  test('verdicts and categories are labelled in the interface language', () {
    expect(ru.verdictLabel('scam'), 'Мошенничество');
    expect(kk.verdictLabel('scam'), 'Алаяқтық');
    expect(en.verdictLabel('scam'), 'Scam');
    expect(en.verdictLabel('anything else'), 'Safe');

    expect(en.categoryLabel('fake_bank'), 'Fake bank');
    expect(en.categoryLabel('not_a_category'), 'not_a_category');
  });

  test('advice is localised for known categories only', () {
    const fromBackend = 'Совет от сервера';

    expect(en.advice('phishing', fromBackend), startsWith('Do not follow'));
    expect(kk.advice('phishing', fromBackend), isNot(fromBackend));
    expect(en.advice('', fromBackend), contains('looks safe'));
    expect(en.advice('not_a_category', fromBackend), fromBackend);
  });

  test('english interface has no cyrillic left in it', () {
    final cyrillic = RegExp('[А-Яа-яЁёӘәҒғҚқҢңӨөҰұҮүҺһІі]');
    final samples = [
      en.tagline,
      en.register,
      en.requestFailed,
      en.smsHint,
      en.checkFailed,
      en.invalidCredentials,
      en.phoneTaken,
      en.checkLoginInput,
      en.tooManyRequests,
      en.guardPermissionBody,
      en.guardChannelDescription,
      en.scamSmsAlert(''),
      en.scamSmsAlert('+77000000000'),
      en.callScamWarning,
      en.triggers,
      en.transcript,
      en.manualFragment,
      en.historyEmpty,
      en.historyLoadFailed,
      en.feedbackFailed,
      en.cancel,
      en.deleteMessage,
      en.deleteMessageTitle,
      en.deleteMessageBody,
      en.deleteMessageFailed,
      en.deleteAccount,
      en.deleteAccountTitle,
      en.deleteAccountBody,
      en.deleteAccountConfirm,
      en.deleteAccountFailed,
      en.modelVersion('v1'),
      en.onbBody1,
      en.onbFeature1Body,
      en.onbFeature2Body,
      en.onbFeature3Body,
      en.onbBody3,
      en.onbConsent,
      en.protectedBody,
      en.partialBody,
      en.offBody,
      en.manualChecksTitle,
      en.guardAndroidOnlyBody,
      en.checkMessageCtaBody,
      en.noThreats,
      en.checkIntro,
      en.riskLabel(39),
      en.callIntro,
      for (final language in [...AppLocale.values, null]) ...[
        en.speechLanguage(language),
        en.kazakhSpeechUnavailable(language),
      ],
      en.alertTitle,
      en.alertReasons,
      en.notScammer,
      en.unknownSender,
      en.nothingMatches,
      en.profileSubtitle,
      en.scanInboxSubtitle,
      en.privacyBody,
      en.androidOnly,
      for (final verdict in ['scam', 'suspicious', 'safe'])
        en.verdictLabel(verdict),
      for (final category in [
        '',
        'fake_bank',
        'phishing',
        'fake_prize',
        'fake_police',
        'kaspi_scam',
        'other',
      ]) ...[en.categoryLabel(category), en.advice(category, '')],
    ];

    for (final sample in samples) {
      expect(cyrillic.hasMatch(sample), isFalse, reason: sample);
    }
  });

  test('onboarding says kazakh speech recognition on calls depends on the phone', () {
    expect(ru.onbBody1, contains('Казахская речь зависит от телефона'));
    expect(ru.onbBody1, contains('используется русский'));
    expect(kk.onbBody1, contains('Қазақша сөйлеуді тану телефонға байланысты'));
    expect(kk.onbBody1, contains('орыс тілі қолданылады'));
    expect(en.onbBody1, contains('Kazakh speech depends on the phone'));
    expect(en.onbBody1, contains('Russian is used'));
    expect(en.onbBody1, isNot(contains('calls in Kazakh')));
  });

  test('the call screen names the recognition language, and the kazakh fallback says why', () {
    expect(kk.speechLanguage(AppLocale.kk), 'Сөйлеу қазақ тілінде танылады');
    expect(ru.speechLanguage(AppLocale.ru), 'Речь распознаётся на русском');
    expect(en.speechLanguage(AppLocale.en), 'Speech is recognised in English');
    expect(en.speechLanguage(null), "Speech is recognised in the phone's default language");

    expect(kk.kazakhSpeechUnavailable(AppLocale.ru), contains('қазақша сөйлеуді тану жоқ'));
    expect(kk.kazakhSpeechUnavailable(AppLocale.ru), contains('орыс тілінде'));
    expect(ru.kazakhSpeechUnavailable(AppLocale.ru), contains('нет распознавания казахской речи'));
    expect(en.kazakhSpeechUnavailable(null), contains("in the phone's default language"));
  });

  test('privacy texts say the phone speech service may process audio, SaqBol gets text only', () {
    expect(en.onbBody3, contains('may process the audio on its own servers'));
    expect(ru.onbBody3, contains('может обрабатывать звук на своих серверах'));
    expect(kk.onbBody3, contains('өз серверлерінде өңдеуі мүмкін'));
    expect(en.privacyBody, contains('SaqBol receives only the text'));
    expect(ru.privacyBody, contains('SaqBol получает только текст'));
    expect(kk.privacyBody, contains('SaqBol тек мәтінді алады'));
  });

  test('privacy texts say how long data is kept and that it can be deleted in the app', () {
    expect(en.privacyBody, contains('kept for at most 12 months'));
    expect(ru.privacyBody, contains('не дольше 12 месяцев'));
    expect(kk.privacyBody, contains('12 айдан ұзақ сақталмайды'));
    expect(en.privacyBody, contains('delete a message in History'));
    expect(ru.privacyBody, contains('Сообщение можно удалить в истории'));
    expect(kk.privacyBody, contains('Хабарламаны тарихта'));

    // The consent page itself says it too.
    expect(en.onbBody3, contains('kept for at most 12 months'));
    expect(ru.onbBody3, contains('не дольше 12 месяцев'));
    expect(kk.onbBody3, contains('12 айдан ұзақ сақталмайды'));
  });

  test('the account deletion dialog lists what is deleted', () {
    for (final words in [
      (en, ['checked messages', 'call transcripts', 'feedback', 'consent records', 'cannot be undone']),
      (ru, ['проверенные сообщения', 'расшифровки звонков', 'отзывы', 'записи о согласии', 'Отменить это нельзя']),
      (kk, ['тексерілген хабарламалар', 'қоңырау мәтіндері', 'пікірлеріңіз', 'келісім жазбалары', 'қайтару мүмкін емес']),
    ]) {
      for (final word in words.$2) {
        expect(words.$1.deleteAccountBody, contains(word));
      }
    }
  });

  test('the consent text version fits the server field', () {
    // POST /consents accepts text_version up to 32 characters.
    expect(AppStrings.consentTextVersion, isNotEmpty);
    expect(AppStrings.consentTextVersion.length, lessThanOrEqualTo(32));
  });

  test('privacy text separates server storage from what the history shows', () {
    expect(ru.privacyBody, contains('хранится на сервере, но в истории пока не показывается'));
    expect(kk.privacyBody, contains('серверде сақталады, бірақ тарихта әзірге көрсетілмейді'));
    expect(en.privacyBody, contains('stored on the server too, but are not shown in the history yet'));
    // The consent page says the call text is stored as well.
    expect(en.onbBody3, contains('stored there'));
  });

  test('risk is labelled as a risk, not as a confidence in the verdict', () {
    expect(en.riskLabel(39), contains('39%'));
    expect(en.riskLabel(39).toLowerCase(), contains('risk'));
    expect(ru.riskLabel(39), contains('39%'));
    expect(kk.riskLabel(39), contains('39%'));
  });

  test('unknown or missing language code falls back to russian', () {
    expect(localeFromCode('en'), AppLocale.en);
    expect(localeFromCode('kk'), AppLocale.kk);
    expect(localeFromCode(null), AppLocale.ru);
    expect(localeFromCode('de'), AppLocale.ru);
  });
}
