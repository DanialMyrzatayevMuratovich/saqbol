import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/features/history/history_models.dart';
import 'package:saqbol_mobile/src/features/history/history_providers.dart';
import 'package:saqbol_mobile/src/features/history/history_repository.dart';
import 'package:saqbol_mobile/src/features/history/history_screen.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

HistoryItem _item(String id) => HistoryItem(
      id: id,
      channel: 'sms',
      text: 'text of $id',
      sourceNumber: '+77000000000',
      probability: 0.9,
      verdict: 'scam',
      category: 'fake_bank',
      createdAt: DateTime.now(),
    );

/// Two checked messages; deleting answers with [deleteStatus] (204 = done).
class _Server extends HistoryRepository {
  _Server() : super(Dio());

  final deleted = <String>[];
  int deleteStatus = 204;
  int summaries = 0;

  @override
  Future<List<HistoryItem>> list({String? channel, int limit = 50}) async => [_item('first'), _item('second')];

  @override
  Future<HistorySummary> summary({int days = 7}) async {
    summaries++;
    return const HistorySummary(checked: 2, scam: 2, suspicious: 0, threats: []);
  }

  @override
  Future<void> delete(String id) async {
    deleted.add(id);
    if (deleteStatus != 204) {
      final options = RequestOptions(path: '/history/$id');
      throw DioException(requestOptions: options, response: Response(requestOptions: options, statusCode: deleteStatus));
    }
  }
}

void main() {
  const en = AppStrings(AppLocale.en);
  late _Server server;

  Future<ProviderContainer> showHistory(WidgetTester tester) async {
    server = _Server();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        historyRepositoryProvider.overrideWithValue(server),
        stringsProvider.overrideWithValue(en),
      ],
      child: MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: const Scaffold(body: HistoryScreen()),
      ),
    ));
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(HistoryScreen)));
  }

  /// Opens the message, taps Delete in its sheet and answers the dialog.
  Future<void> deleteFirst(WidgetTester tester, {required bool confirm}) async {
    await tester.tap(find.text('text of first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(en.deleteMessage));
    await tester.pumpAndSettle();

    expect(find.text(en.deleteMessageTitle), findsOneWidget);
    expect(find.text(en.deleteMessageBody), findsOneWidget);
    await tester.tap(find.text(confirm ? en.deleteMessage : en.cancel));
    await tester.pumpAndSettle();
  }

  testWidgets('a confirmed deletion removes the message on the server and from the list', (tester) async {
    final container = await showHistory(tester);
    await container.read(historySummaryProvider.future);
    expect(server.summaries, 1);

    await deleteFirst(tester, confirm: true);

    expect(server.deleted, ['first']);
    expect(find.text('text of first'), findsNothing);
    expect(find.text('text of second'), findsOneWidget);
    expect(find.text(en.deleteMessageFailed), findsNothing);
    // Home's totals are counted again.
    await container.read(historySummaryProvider.future);
    expect(server.summaries, 2);
  });

  testWidgets('cancelling deletes nothing', (tester) async {
    await showHistory(tester);

    await deleteFirst(tester, confirm: false);

    expect(server.deleted, isEmpty);
    expect(find.text('text of first'), findsOneWidget);
  });

  testWidgets('a failed deletion keeps the message and says so', (tester) async {
    await showHistory(tester);
    server.deleteStatus = 500;

    await deleteFirst(tester, confirm: true);

    expect(server.deleted, ['first']);
    expect(find.text('text of first'), findsOneWidget);
    expect(find.text(en.deleteMessageFailed), findsOneWidget);
  });

  testWidgets('a message the server no longer has leaves the list without an error', (tester) async {
    await showHistory(tester);
    server.deleteStatus = 404;

    await deleteFirst(tester, confirm: true);

    expect(find.text('text of first'), findsNothing);
    expect(find.text(en.deleteMessageFailed), findsNothing);
  });
}
