import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/features/voice/voice_screen.dart';
import 'package:saqbol_mobile/src/features/sms/widgets/verdict_card.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

import 'support/design_fakes.dart';

Color _ring(WidgetTester tester) {
  final ring = tester.widget<Container>(find.byKey(const ValueKey('risk-ring')));
  return ((ring.decoration! as BoxDecoration).border! as Border).top.color;
}

void main() {
  testWidgets('the call scale names the three zones and shows the risk in the verdict colour', (tester) async {
    await tester.pumpWidget(designApp(const Scaffold(body: RiskScale(probability: 0.12, verdict: 'safe'))));

    expect(find.text('Спокойно'), findsOneWidget);
    expect(find.text('Подозрительно'), findsOneWidget);
    expect(find.text('Опасно'), findsOneWidget);
    expect(find.text('Риск мошенничества: 12%'), findsOneWidget);
    expect(_ring(tester), SaqColors.light.safe);

    await tester.pumpWidget(designApp(const Scaffold(body: RiskScale(probability: 0.91, verdict: 'scam'))));
    expect(find.text('Риск мошенничества: 91%'), findsOneWidget);
    expect(_ring(tester), SaqColors.light.scam);
  });

  testWidgets('the verdict bar is filled to the risk, never thinner than a dot', (tester) async {
    Future<double> fill(double value) async {
      await tester.pumpWidget(designApp(Scaffold(
        body: Center(child: SizedBox(width: 300, child: RiskBar(value: value, color: Colors.red))),
      )));
      final inner = find.descendant(of: find.byType(RiskBar), matching: find.byType(Container)).last;
      return tester.getSize(inner).width;
    }

    expect(await fill(0.94), closeTo(282, 0.5));
    expect(await fill(0.5), closeTo(150, 0.5));
    expect(await fill(0.0), 8);
    expect(await fill(1.7), 300);
  });
}
