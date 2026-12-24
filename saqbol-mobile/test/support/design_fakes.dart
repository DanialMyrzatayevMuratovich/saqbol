import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:saqbol_mobile/src/core/credentials_storage.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/preferences_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/auth/auth_controller.dart';
import 'package:saqbol_mobile/src/features/guard/guard_controller.dart';
import 'package:saqbol_mobile/src/features/history/history_models.dart';
import 'package:saqbol_mobile/src/features/history/history_repository.dart';
import 'package:saqbol_mobile/src/features/voice/voice_controller.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

/// Loads the bundled Nunito, so text in tests is as wide as in the app.
Future<void> loadNunito() async {
  final bytes = File('assets/fonts/Nunito-VariableFont_wght.ttf').readAsBytesSync();
  await (FontLoader('Nunito')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

/// Loads the Material icon font from the Flutter SDK, for screenshots.
Future<void> loadMaterialIcons() async {
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final file = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (!file.existsSync()) return;
  final bytes = file.readAsBytesSync();
  await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

final _now = DateTime.now();

HistoryItem demoItem(String id, String verdict, String text, Duration age, {String sender = '+7 XXX XXX XX XX'}) =>
    HistoryItem(
      id: id,
      channel: 'sms',
      text: text,
      sourceNumber: sender,
      probability: switch (verdict) { 'scam' => 0.94, 'suspicious' => 0.61, _ => 0.08 },
      verdict: verdict,
      category: verdict == 'scam' ? 'fake_bank' : '',
      createdAt: _now.subtract(age),
    );

/// The history of the mockups: two today, two yesterday, two two days ago.
final demoHistory = [
  demoItem('1', 'scam', 'Служба безопасности банка. Ваша карта заблокирована, назовите код из смс', const Duration(minutes: 5)),
  demoItem('2', 'scam', 'Поздравляем! Вы выиграли 50 000 ₸. Перейдите по ссылке', const Duration(minutes: 90), sender: ''),
  demoItem('3', 'suspicious', 'Ваша посылка ждёт на складе. Уточните адрес по ссылке', const Duration(days: 1)),
  demoItem('4', 'safe', 'Мам, я задержусь, буду в восемь. Купи хлеб, пожалуйста', const Duration(days: 1, minutes: 40)),
  demoItem('5', 'safe', 'Ваш код для входа: 4821. Никому не сообщайте', const Duration(days: 6)),
  demoItem('6', 'scam', 'Сотрудник полиции: на ваше имя оформлен кредит', const Duration(days: 6, minutes: 20)),
];

class FakeHistory implements HistoryRepository {
  FakeHistory({List<HistoryItem>? items}) : items = items ?? demoHistory;

  final List<HistoryItem> items;

  @override
  Future<List<HistoryItem>> list({String? channel, int limit = 50}) async => items;

  @override
  Future<HistorySummary> summary({int days = 7}) async => HistorySummary(
        checked: 14,
        scam: 2,
        suspicious: 1,
        threats: items.where((item) => item.verdict != 'safe').take(2).toList(),
      );
}

class FakeGuard extends GuardController {
  FakeGuard([this.initial = const GuardState()]);

  final GuardState initial;
  int callGuardRequests = 0;

  @override
  GuardState build() => initial;

  @override
  Future<void> restore() async {}

  @override
  Future<void> refreshPermission() async {}

  @override
  Future<void> refreshCallGuard() async {}

  @override
  Future<void> enableCallGuard() async => callGuardRequests++;
}

class FakeVoice extends VoiceController {
  FakeVoice(this.initial);

  final VoiceState initial;

  @override
  VoiceState build() => initial;
}

class FakeAuth extends AuthController {
  @override
  AuthState build() => const AuthState(status: AuthStatus.unauthenticated);
}

class MemoryTheme implements ThemeStorage {
  MemoryTheme([this.name]);

  String? name;

  @override
  Future<String?> read() async => name;

  @override
  Future<void> save(String mode) async => name = mode;
}

class MemoryLocale implements LocaleStorage {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> save(String code) async {}
}

class MemoryCredentials implements CredentialsStorage {
  @override
  Future<SavedCredentials?> read() async => null;

  @override
  Future<void> save(String phone, String password) async {}

  @override
  Future<void> clear() async {}
}

/// A screen in the SaqBol theme with fakes for everything that would reach
/// the network, the platform or secure storage.
Widget designApp(
  Widget home, {
  Brightness brightness = Brightness.light,
  AppLocale locale = AppLocale.ru,
  GuardState guard = const GuardState(),
  VoiceState voice = const VoiceState(),
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [
      historyRepositoryProvider.overrideWithValue(FakeHistory()),
      guardControllerProvider.overrideWith(() => FakeGuard(guard)),
      voiceControllerProvider.overrideWith(() => FakeVoice(voice)),
      authControllerProvider.overrideWith(FakeAuth.new),
      themeStorageProvider.overrideWithValue(MemoryTheme(brightness.name)),
      localeStorageProvider.overrideWithValue(MemoryLocale()),
      credentialsStorageProvider.overrideWithValue(MemoryCredentials()),
      stringsProvider.overrideWithValue(AppStrings(locale)),
      ...overrides,
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(brightness),
      home: home,
    ),
  );
}
