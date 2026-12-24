import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/features/dashboard/dashboard_screen.dart';
import 'package:saqbol_mobile/src/features/home/shell_tab.dart';

import 'support/design_fakes.dart';

void main() {
  testWidgets('iPhone: Home says checks run on request, with no protection switch', (tester) async {
    tester.view.physicalSize = const Size(786, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

    await tester.pumpWidget(designApp(const Scaffold(body: DashboardScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Проверка по запросу'), findsOneWidget);
    expect(find.text('На iPhone SMS не проверяются сами. Вставьте сообщение или проверьте звонок.'), findsOneWidget);
    expect(find.text('Защита выключена'), findsNothing);
    expect(find.text('Включить'), findsNothing);

    // The SMS tile opens the check tab.
    final container = ProviderScope.containerOf(tester.element(find.byType(DashboardScreen)));
    await tester.tap(find.text('Проверить\nSMS'));
    expect(container.read(shellTabProvider), ShellTab.check);
    await tester.tap(find.text('Проверить\nзвонок'));
    expect(container.read(shellTabProvider), ShellTab.call);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android: Home shows the protection status and a way to turn it on', (tester) async {
    tester.view.physicalSize = const Size(786, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(designApp(const Scaffold(body: DashboardScreen())));
    await tester.pumpAndSettle();

    expect(find.text('Защита выключена'), findsOneWidget);
    expect(find.text('Включить'), findsOneWidget);
    expect(find.text('Проверка по запросу'), findsNothing);
    // The week in one card and the two latest threats.
    expect(find.text('14'), findsOneWidget);
    expect(find.text('Проверено'), findsOneWidget);
  });
}
