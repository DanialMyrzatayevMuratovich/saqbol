import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/strings.dart';
import '../account/consent_recorder.dart';

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthState {
  const AuthState({
    this.status = AuthStatus.unknown,
    this.submitting = false,
    this.error,
  });

  final AuthStatus status;
  final bool submitting;
  final String? error;

  AuthState copyWith({AuthStatus? status, bool? submitting, String? error}) {
    return AuthState(
      status: status ?? this.status,
      submitting: submitting ?? this.submitting,
      error: error,
    );
  }
}

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    _restore();
    return const AuthState();
  }

  Future<void> _restore() async {
    final hasSession = await ref.read(authRepositoryProvider).hasSession();
    state = state.copyWith(
      status: hasSession ? AuthStatus.authenticated : AuthStatus.unauthenticated,
    );
    // A consent record that failed last time is sent again on every start.
    if (hasSession) unawaited(ref.read(consentRecorderProvider).record());
  }

  Future<void> login(String phone, String password) async {
    await _run(() => ref.read(authRepositoryProvider).login(phone: phone, password: password));
  }

  Future<void> register(String phone, String password, String name) async {
    await _run(() => ref.read(authRepositoryProvider).register(phone: phone, password: password, name: name));
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = state.copyWith(status: AuthStatus.unauthenticated);
  }

  /// Deletes the account and all its data on the server (NFR-12), then what
  /// this phone keeps for it: the tokens, the remembered login and the
  /// consent, so the next account agrees again before anything is sent.
  /// Throws when the server could not delete it; the user stays logged in.
  Future<void> deleteAccount() async {
    try {
      await ref.read(accountRepositoryProvider).deleteAccount();
    } on DioException catch (error) {
      // Already gone, e.g. deleted from another phone: finish the job here.
      if (error.response?.statusCode != 404) rethrow;
    }
    try {
      await ref.read(authRepositoryProvider).logout();
      await ref.read(credentialsStorageProvider).clear();
      await ref.read(consentStorageProvider).clear();
    } finally {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  /// The server no longer accepts this session; the tokens are already cleared.
  void sessionExpired() {
    if (state.status == AuthStatus.authenticated) {
      state = state.copyWith(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    state = state.copyWith(submitting: true, error: null);
    try {
      await action();
      state = state.copyWith(status: AuthStatus.authenticated, submitting: false);
    } on DioException catch (error) {
      state = state.copyWith(submitting: false, error: _messageFrom(error));
      return;
    }
    // The consent was given before login; the server learns of it now.
    unawaited(ref.read(consentRecorderProvider).record());
  }

  /// The server answers in English; the user gets the reason in their language.
  String _messageFrom(DioException error) {
    final strings = ref.read(stringsProvider);
    return switch (error.response?.statusCode) {
      401 => strings.invalidCredentials,
      409 => strings.phoneTaken,
      400 => strings.checkLoginInput,
      429 => strings.tooManyRequests,
      _ => strings.requestFailed,
    };
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
