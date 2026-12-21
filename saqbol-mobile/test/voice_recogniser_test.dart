import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/core/token_storage.dart';
import 'package:saqbol_mobile/src/features/voice/call_socket.dart';
import 'package:saqbol_mobile/src/features/voice/speech_locale.dart';
import 'package:saqbol_mobile/src/features/voice/voice_controller.dart';
import 'package:saqbol_mobile/src/features/voice/voice_models.dart';

const _speechChannel = MethodChannel('plugin.csdcorp.com/speech_to_text');

/// The phone's side of the speech_to_text plugin.
class _Phone {
  /// Locale ids the recogniser lists; null makes the listing fail.
  List<String>? locales = const [];

  /// While set, the listing waits for it, as a slow recogniser does.
  Completer<void>? slowLocales;

  /// Ids the recogniser refuses as soon as listening starts, as iOS does.
  final refused = <String?>{};

  /// The locale id of every listen request, in order.
  final listens = <String?>[];

  Future<Object?> handle(MethodCall call) async {
    switch (call.method) {
      case 'initialize':
        return true;
      case 'locales':
        await slowLocales?.future;
        final ids = locales;
        if (ids == null) throw PlatformException(code: 'no_recogniser');
        return [for (final id in ids) '$id:$id'];
      case 'listen':
        final id = (call.arguments as Map)['localeId'] as String?;
        listens.add(id);
        if (refused.contains(id)) {
          throw PlatformException(code: 'noRecognizerError', message: 'Failed to create speech recognizer');
        }
        return true;
    }
    return null;
  }

  /// A message the plugin sends on its own: a status change or an error.
  Future<void> send(String method, String argument) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      _speechChannel.name,
      _speechChannel.codec.encodeMethodCall(MethodCall(method, argument)),
      (_) {},
    );
    await pumpEventQueue();
  }

  /// What Android sends when an attempt ends: the status first, then the
  /// error it posts to run later.
  Future<void> endAttempt({String? error}) async {
    await send('notifyStatus', 'notListening');
    await send('notifyStatus', 'doneNoResult');
    if (error != null) await send('notifyError', jsonEncode({'errorMsg': error, 'permanent': true}));
  }
}

class _MemoryLocale implements LocaleStorage {
  _MemoryLocale(this.code);

  final String code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> save(String code) async {}
}

class _SignedIn implements TokenStorage {
  @override
  Future<String?> readAccess() async => 'access';

  @override
  Future<String?> readRefresh() async => 'refresh';

  @override
  Future<void> save(String accessToken, String refreshToken) async {}

  @override
  Future<void> clear() async {}
}

/// A call socket that neither connects nor closes.
class _QuietSocket implements CallSocket {
  @override
  void connect({
    required String token,
    required void Function(CallAlert alert) onAlert,
    required void Function() onClosed,
  }) {}

  @override
  void sendFragment(String text) {}

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _Phone phone;

  setUp(() {
    phone = _Phone();
    messenger.setMockMethodCallHandler(_speechChannel, phone.handle);
  });

  tearDown(() => messenger.setMockMethodCallHandler(_speechChannel, null));

  /// A signed-in app with the interface in [language].
  Future<ProviderContainer> signIn(String language) async {
    final container = ProviderContainer(overrides: [
      localeStorageProvider.overrideWithValue(_MemoryLocale(language)),
      tokenStorageProvider.overrideWithValue(_SignedIn()),
      callSocketProvider.overrideWithValue((_) => _QuietSocket()),
    ]);
    addTearDown(container.dispose);
    container.read(localeControllerProvider);
    await pumpEventQueue();
    return container;
  }

  /// Starts a call session with the interface in [language].
  Future<ProviderContainer> startSession(String language) async {
    final container = await signIn(language);
    await container.read(voiceControllerProvider.notifier).start();
    return container;
  }

  test('the kazakh interface listens in kazakh when the phone offers it', () async {
    phone.locales = ['ru_RU', 'kk_KZ', 'en_US'];
    final container = await startSession('kk');

    expect(phone.listens, ['kk_KZ']);
    final state = container.read(voiceControllerProvider);
    expect(state.recogniser, const SpeechLocaleChoice(localeId: 'kk_KZ', language: AppLocale.kk));
    expect(state.listening, isTrue);
  });

  test('without kazakh the kazakh interface listens in russian and says so', () async {
    phone.locales = ['ru_RU', 'en_US'];
    final container = await startSession('kk');

    expect(phone.listens, ['ru_RU']);
    expect(container.read(voiceControllerProvider).recogniser?.kazakhUnavailable, isTrue);
  });

  test('a phone that cannot list its languages listens with its default recogniser', () async {
    phone.locales = null;
    final container = await startSession('ru');

    expect(phone.listens, [null]);
    final state = container.read(voiceControllerProvider);
    expect(state.recogniser, const SpeechLocaleChoice());
    expect(state.listening, isTrue);
  });

  test('kazakh refused when listening starts, as on iOS, falls back to russian', () async {
    phone.locales = ['kk-KZ', 'ru-RU'];
    phone.refused.add('kk-KZ');
    final container = await startSession('kk');

    expect(phone.listens, ['kk-KZ', 'ru-RU']);
    final state = container.read(voiceControllerProvider);
    expect(state.recogniser, const SpeechLocaleChoice(localeId: 'ru-RU', language: AppLocale.ru, kazakhUnavailable: true));
    expect(state.listening, isTrue);
  });

  test('a recogniser that refuses everything leaves the session without listening', () async {
    phone.locales = ['ru_RU'];
    phone.refused.addAll(['ru_RU', null]);
    final container = await startSession('ru');

    expect(phone.listens, ['ru_RU', null]);
    expect(container.read(voiceControllerProvider).listening, isFalse);
  });

  test('kazakh refused after listening starts, as on Android, is replaced on the next restart', () async {
    phone.locales = ['kk_KZ', 'ru_RU'];
    final container = await startSession('kk');
    expect(phone.listens, ['kk_KZ']);

    await phone.endAttempt(error: 'error_language_not_supported');
    // The restart from that attempt's "done" may still ask for Kazakh; its
    // own error arrives late and must not move Russian on as well.
    await phone.endAttempt(error: 'error_language_not_supported');
    await phone.endAttempt();

    expect(phone.listens.last, 'ru_RU');
    expect(
      container.read(voiceControllerProvider).recogniser,
      const SpeechLocaleChoice(localeId: 'ru_RU', language: AppLocale.ru, kazakhUnavailable: true),
    );
  });

  test('stopping while the phone lists its languages starts no listening', () async {
    phone.locales = ['ru_RU'];
    final slow = phone.slowLocales = Completer<void>();
    final container = await signIn('ru');
    final controller = container.read(voiceControllerProvider.notifier);

    final starting = controller.start();
    await pumpEventQueue();
    await controller.stop();
    slow.complete();
    await starting;

    expect(phone.listens, isEmpty);
    expect(container.read(voiceControllerProvider).listening, isFalse);
  });

  test('the phone languages are read once a session, not on every restart', () async {
    var reads = 0;
    phone.locales = ['ru_RU'];
    messenger.setMockMethodCallHandler(_speechChannel, (call) {
      if (call.method == 'locales') reads++;
      return phone.handle(call);
    });
    await startSession('ru');

    await phone.endAttempt();
    await phone.endAttempt();

    expect(phone.listens, ['ru_RU', 'ru_RU', 'ru_RU']);
    expect(reads, 1);
  });

  test('after a logout the next session restarts listening with its own settings', () async {
    phone.locales = ['ru_RU', 'kk_KZ'];
    final first = await startSession('ru');
    first.dispose();

    await startSession('kk');
    await phone.endAttempt();

    // The restart belongs to the new Kazakh session, not to the closed one.
    expect(phone.listens, ['ru_RU', 'kk_KZ', 'kk_KZ']);
  });
}
