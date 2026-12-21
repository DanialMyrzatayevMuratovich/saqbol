import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../core/providers.dart';
import '../../core/strings.dart';
import 'call_socket.dart';
import 'speech_locale.dart';
import 'voice_models.dart';

class VoiceState {
  const VoiceState({
    this.active = false,
    this.listening = false,
    this.probability = 0,
    this.verdict = 'safe',
    this.category = '',
    this.advice = '',
    this.triggers = const [],
    this.alerted = false,
    this.transcript = '',
    this.recogniser,
    this.error,
  });

  final bool active;
  final bool listening;
  final double probability;
  final String verdict;
  final String category;
  final String advice;
  final List<String> triggers;
  final bool alerted;
  final String transcript;

  /// The speech recogniser of this session; null until listening starts.
  final SpeechLocaleChoice? recogniser;
  final String? error;

  VoiceState copyWith({
    bool? active,
    bool? listening,
    double? probability,
    String? verdict,
    String? category,
    String? advice,
    List<String>? triggers,
    bool? alerted,
    String? transcript,
    SpeechLocaleChoice? recogniser,
    String? error,
  }) {
    return VoiceState(
      active: active ?? this.active,
      listening: listening ?? this.listening,
      probability: probability ?? this.probability,
      verdict: verdict ?? this.verdict,
      category: category ?? this.category,
      advice: advice ?? this.advice,
      triggers: triggers ?? this.triggers,
      alerted: alerted ?? this.alerted,
      transcript: transcript ?? this.transcript,
      recogniser: recogniser ?? this.recogniser,
      error: error,
    );
  }
}

class VoiceController extends Notifier<VoiceState> {
  final SpeechToText _speech = SpeechToText();
  CallSocket? _socket;

  /// Set when the user says the caller is not a scammer: no more alerts until
  /// the next session.
  bool _muted = false;

  /// Locale ids the phone's recogniser offered this session. Read once per
  /// session: listening restarts after every phrase, and the read is slow.
  List<String>? _offeredLocales;

  @override
  VoiceState build() {
    ref.onDispose(() {
      _socket?.close();
      _speech.stop();
    });
    return const VoiceState();
  }

  Future<void> start() async {
    final token = await ref.read(tokenStorageProvider).readAccess();
    if (token == null) {
      state = state.copyWith(error: ref.read(stringsProvider).noSession);
      return;
    }

    final config = ref.read(appConfigProvider);
    final socket = ref.read(callSocketProvider)(config.wsBaseUrl);
    _socket = socket;

    socket.connect(
      token: token,
      onAlert: handleAlert,
      onClosed: _handleClosed,
    );

    _muted = false;
    _offeredLocales = null;
    state = const VoiceState(active: true);
    await _startListening();
  }

  Future<void> stop() async {
    await _speech.stop();
    await _socket?.close();
    _socket = null;
    state = state.copyWith(active: false, listening: false);
  }

  void sendManualFragment(String text) {
    if (!state.active || text.trim().isEmpty) return;
    _socket?.sendFragment(text);
    state = state.copyWith(transcript: _appendTranscript(text));
  }

  Future<void> _startListening() async {
    final available = await _speech.initialize(onStatus: _onSpeechStatus, onError: _onSpeechError);
    // The plugin is one shared object that keeps the listeners of its first
    // initialize() only, so a controller created after a logout sets its own.
    _speech
      ..statusListener = _onSpeechStatus
      ..errorListener = _onSpeechError;
    if (!available) {
      state = state.copyWith(listening: false);
      return;
    }

    final offered = _offeredLocales ??= await readSpeechLocaleIds(_speech.locales);
    // The session may have ended while the phone was listing its languages.
    if (!state.active) return;
    final recogniser = state.recogniser ?? pickSpeechLocale(ref.read(localeControllerProvider), offered);
    state = state.copyWith(recogniser: recogniser);

    try {
      await _speech.listen(
        listenOptions: SpeechListenOptions(partialResults: true, localeId: recogniser.localeId),
        onResult: (result) {
          if (result.finalResult && result.recognizedWords.isNotEmpty) {
            _socket?.sendFragment(result.recognizedWords);
            state = state.copyWith(transcript: _appendTranscript(result.recognizedWords));
          }
        },
      );
    } on ListenFailedException {
      // iOS refuses a language it has no recogniser for as soon as listening
      // starts, even one it listed: the phone's own language is always listed.
      final fallback = speechFallback(recogniser, offered);
      if (fallback == null) {
        state = state.copyWith(listening: false);
        return;
      }
      state = state.copyWith(recogniser: fallback);
      return _startListening();
    }
    state = state.copyWith(listening: true);
  }

  void _onSpeechStatus(String status) {
    if (status == 'done' && state.active) {
      _startListening();
    }
  }

  /// Android reports a language its recogniser lacks only after listening has
  /// started; the "done" that follows restarts listening with the fallback.
  /// Only Kazakh falls back here, so errors still arriving for a Kazakh
  /// attempt cannot also move the Russian that replaced it.
  void _onSpeechError(SpeechRecognitionError error) {
    final recogniser = state.recogniser;
    if (!state.active || recogniser == null || recogniser.language != AppLocale.kk) return;
    if (error.errorMsg == 'error_language_not_supported' || error.errorMsg == 'error_language_unavailable') {
      state = state.copyWith(recogniser: speechFallback(recogniser, _offeredLocales ?? const []));
    }
  }

  @visibleForTesting
  void handleAlert(CallAlert alert) {
    final shouldAlert = alert.alert && !_muted;
    final becameAlert = shouldAlert && !state.alerted;
    if (becameAlert) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    }
    state = state.copyWith(
      probability: alert.probability,
      verdict: alert.verdict,
      category: alert.category,
      advice: alert.advice,
      triggers: alert.triggers,
      alerted: state.alerted || shouldAlert,
    );
  }

  /// The user decided the caller is not a scammer: hide the alert, keep listening.
  void dismissAlert() {
    _muted = true;
    state = state.copyWith(alerted: false);
  }

  void _handleClosed() {
    state = state.copyWith(active: false, listening: false);
  }

  String _appendTranscript(String fragment) {
    final current = state.transcript;
    return current.isEmpty ? fragment : '$current $fragment';
  }
}

/// Opens the live-call socket; tests replace it with one that stays quiet.
final callSocketProvider = Provider<CallSocket Function(String wsBaseUrl)>((ref) => CallSocket.new);

final voiceControllerProvider =
    NotifierProvider<VoiceController, VoiceState>(VoiceController.new);
