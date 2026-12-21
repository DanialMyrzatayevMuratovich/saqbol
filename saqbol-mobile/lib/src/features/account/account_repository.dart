import 'package:dio/dio.dart';

/// What the app asks consent for: message text and call transcripts are sent
/// to SaqBol for checking and kept in the history.
const consentScope = 'messages_and_calls';

/// The user's account on the server: proof of consent (NFR-13) and deleting
/// the account with all its data (NFR-12).
class AccountRepository {
  AccountRepository(this._dio);

  final Dio _dio;

  /// Records that the user agreed to [textVersion] of the consent text. The
  /// server keeps the time of the request as part of the proof.
  Future<void> recordConsent({required String textVersion}) async {
    await _dio.post('/consents', data: {
      'text_version': textVersion,
      'scope': consentScope,
    });
  }

  /// Deletes the account with its messages, call transcripts, feedback and
  /// consent records. The refresh token stops working with it.
  Future<void> deleteAccount() async {
    await _dio.delete('/account');
  }
}
