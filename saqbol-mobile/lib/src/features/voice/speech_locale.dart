import 'package:speech_to_text/speech_to_text.dart';

import '../../core/strings.dart';

/// The speech recogniser the call screen listens with.
class SpeechLocaleChoice {
  const SpeechLocaleChoice({this.localeId, this.language, this.kazakhUnavailable = false});

  /// Passed to the recogniser; null means the phone's default recogniser.
  final String? localeId;

  /// The language of [localeId]; null with the phone's default recogniser.
  final AppLocale? language;

  /// The interface is Kazakh, but the phone cannot recognise Kazakh speech.
  final bool kazakhUnavailable;

  @override
  bool operator ==(Object other) =>
      other is SpeechLocaleChoice &&
      other.localeId == localeId &&
      other.language == language &&
      other.kazakhUnavailable == kazakhUnavailable;

  @override
  int get hashCode => Object.hash(localeId, language, kazakhUnavailable);

  @override
  String toString() => 'SpeechLocaleChoice($localeId, $language, kazakhUnavailable: $kazakhUnavailable)';
}

/// Region preferred when the phone offers a language in several regions.
const _homeRegion = {AppLocale.kk: 'KZ', AppLocale.ru: 'RU', AppLocale.en: 'US'};

/// Picks the recogniser for the interface language from the locale ids the
/// phone offers, written `kk_KZ`, `kk-KZ` or `kk` in any case. A Kazakh
/// interface falls back to Russian, and a language the phone does not offer
/// to the phone's default recogniser.
SpeechLocaleChoice pickSpeechLocale(AppLocale ui, List<String> availableIds) {
  final kazakh = ui == AppLocale.kk;
  for (final language in kazakh ? const [AppLocale.kk, AppLocale.ru] : [ui]) {
    final id = _offered(language, availableIds);
    if (id != null) {
      return SpeechLocaleChoice(
        localeId: id,
        language: language,
        kazakhUnavailable: kazakh && language != AppLocale.kk,
      );
    }
  }
  return SpeechLocaleChoice(kazakhUnavailable: kazakh);
}

/// What to listen with once the recogniser refused [refused]: Russian in place
/// of Kazakh, otherwise the phone's default recogniser. Null when even that
/// was refused.
SpeechLocaleChoice? speechFallback(SpeechLocaleChoice refused, List<String> availableIds) {
  if (refused.language == AppLocale.kk) {
    final russian = pickSpeechLocale(AppLocale.ru, availableIds);
    return SpeechLocaleChoice(localeId: russian.localeId, language: russian.language, kazakhUnavailable: true);
  }
  if (refused.localeId == null) return null;
  return SpeechLocaleChoice(kazakhUnavailable: refused.kazakhUnavailable);
}

/// The locale ids the phone's recogniser offers, or none when it cannot tell:
/// some Android recognisers fail to list them, and some never answer.
Future<List<String>> readSpeechLocaleIds(
  Future<List<LocaleName>> Function() locales, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  try {
    final names = await locales().timeout(timeout);
    return [for (final name in names) name.localeId];
  } catch (_) {
    return const [];
  }
}

/// The id of [language] among [ids], preferring its home region. A trailing
/// separator, as in `ru_` for a phone language set without a region, is cut.
String? _offered(AppLocale language, List<String> ids) {
  String? match;
  for (final raw in ids) {
    final id = raw.trim().replaceFirst(RegExp(r'[-_]+$'), '');
    final parts = id.split(RegExp('[-_]'));
    if (parts.first.toLowerCase() != language.name) continue;
    if (parts.skip(1).any((part) => part.toUpperCase() == _homeRegion[language])) return id;
    match ??= id;
  }
  return match;
}
