import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/account/account_repository.dart';
import 'package:saqbol_mobile/src/features/history/history_repository.dart';

/// Records the requests and answers each with [status].
class _Server implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  int status = 204;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    requests.add(options);
    return ResponseBody.fromString(status == 201 ? '{"id":"1"}' : '', status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  // The contract of the backend's account and history handlers (SAQ-107).
  test('consent and deletion requests match the backend', () async {
    final server = _Server();
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = server;
    const messageId = '0f8fad5b-d9cb-469f-a165-70867728950e';

    server.status = 201;
    await AccountRepository(dio).recordConsent(textVersion: AppStrings.consentTextVersion);
    server.status = 204;
    await HistoryRepository(dio).delete(messageId);
    await AccountRepository(dio).deleteAccount();

    expect(server.requests.map((request) => '${request.method} ${request.uri}'), [
      'POST http://test/api/v1/consents',
      'DELETE http://test/api/v1/history/$messageId',
      'DELETE http://test/api/v1/account',
    ]);
    expect(server.requests.first.data, {
      'text_version': AppStrings.consentTextVersion,
      'scope': 'messages_and_calls',
    });
  });

  test('a refused deletion reaches the caller', () async {
    final server = _Server()..status = 500;
    final dio = Dio(BaseOptions(baseUrl: 'http://test/api/v1'))..httpClientAdapter = server;

    await expectLater(AccountRepository(dio).deleteAccount(), throwsA(isA<DioException>()));
    await expectLater(HistoryRepository(dio).delete('x'), throwsA(isA<DioException>()));
  });
}
