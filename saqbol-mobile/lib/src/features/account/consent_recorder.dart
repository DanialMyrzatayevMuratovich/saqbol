import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferences_storage.dart';
import '../../core/providers.dart';
import '../../core/token_storage.dart';
import 'account_repository.dart';

/// Sends the user's agreement to the consent text to the server (NFR-13),
/// once per account and text version. It runs after every login and app
/// start, so a record that failed is sent again on the next start. It never
/// blocks the app and sends nothing before the user agreed.
class ConsentRecorder {
  ConsentRecorder(this._consent, this._tokens, this._account);

  final ConsentStorage _consent;
  final TokenStorage _tokens;
  final AccountRepository _account;

  Future<void>? _running;

  /// Records the consent unless the server already has it. Calls made while
  /// one is running share its request.
  Future<void> record() => _running ??= _record().whenComplete(() => _running = null);

  Future<void> _record() async {
    try {
      final agreed = await _consent.agreedVersion();
      if (agreed == null) return;
      final token = await _tokens.readAccess();
      if (token == null) return;

      final recorded = '${_accountOf(token)}|$agreed';
      if (await _consent.recorded() == recorded) return;
      await _account.recordConsent(textVersion: agreed);
      await _consent.markRecorded(recorded);
    } catch (_) {
      // Offline or a server error: the app goes on, the next start tries again.
    }
  }
}

/// The account an access token belongs to: its `uid` claim, or '' when the
/// token cannot be read.
String _accountOf(String accessToken) {
  try {
    final payload = base64Url.normalize(accessToken.split('.')[1]);
    final claims = jsonDecode(utf8.decode(base64Url.decode(payload))) as Map<String, dynamic>;
    return claims['uid'] as String? ?? '';
  } catch (_) {
    return '';
  }
}

final consentRecorderProvider = Provider<ConsentRecorder>((ref) {
  return ConsentRecorder(
    ref.watch(consentStorageProvider),
    ref.watch(tokenStorageProvider),
    ref.watch(accountRepositoryProvider),
  );
});
