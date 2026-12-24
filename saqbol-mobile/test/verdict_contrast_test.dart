import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/features/sms/widgets/verdict_card.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';
import 'package:saqbol_mobile/src/shared/verdict_style.dart';

/// WCAG 2 contrast ratio of two opaque colours.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// What the eye gets: [color] painted over [under].
Color _over(Color color, Color under) => Color.alphaBlend(color, under);

String _hex(Color color) => '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';

const _verdicts = ['scam', 'suspicious', 'safe'];

void main() {
  test('the check reproduces the reported 4.195:1 of the old light scam badge', () {
    const oldScam = Color(0xFFC9372A);
    final oldTint = _over(oldScam.withValues(alpha: 0.14), Colors.white);
    expect(_contrast(oldScam, oldTint), closeTo(4.195, 0.005));
  });

  test('both palettes are the design v2 tokens', () {
    expect(SaqColors.light.surfaceBackground, const Color(0xFFFBF8F3));
    expect(SaqColors.light.brand, const Color(0xFF1D5C63));
    expect(SaqColors.dark.surfaceBackground, const Color(0xFF1B1916));
    expect(SaqColors.dark.brand, const Color(0xFF7DBDC4));
    // No navy left in the dark theme: every surface is warm (red ≥ blue).
    for (final surface in [SaqColors.dark.surfaceBackground, SaqColors.dark.surfaceCard, SaqColors.dark.borderCard]) {
      expect((surface.r * 255).round(), greaterThanOrEqualTo((surface.b * 255).round()), reason: _hex(surface));
    }
  });

  for (final brightness in Brightness.values) {
    final c = brightness == Brightness.dark ? SaqColors.dark : SaqColors.light;
    final name = brightness.name;

    test('$name theme: every text pair keeps 4.5:1', () {
      final pairs = <String, (Color, Color)>{
        'text/primary on the page': (c.textPrimary, c.surfaceBackground),
        'text/primary on a card': (c.textPrimary, c.surfaceCard),
        'text/secondary on the page': (c.textSecondary, c.surfaceBackground),
        'text/secondary on a card': (c.textSecondary, c.surfaceCard),
        'text/primary on brand/tint': (c.textPrimary, c.brandTint),
        'text/secondary on brand/tint': (c.textSecondary, c.brandTint),
        'text/on-brand on brand': (c.onBrand, c.brand),
        'text/on-brand on brand/pressed': (c.onBrand, c.brandPressed),
        'brand on the page': (c.brand, c.surfaceBackground),
        'brand on a card': (c.brand, c.surfaceCard),
        'brand on brand/tint (active tab)': (c.brand, c.brandTint),
        'text/on-verdict on scam (call alert)': (c.onVerdict, c.scam),
        'text/primary on scam tint (alert tip)': (c.textPrimary, c.scamTint),
        'text/primary on the marker': (c.textPrimary, c.marker),
        'text/primary on suspicious tint (status)': (c.textPrimary, c.suspiciousTint),
        'text/primary on safe tint (status)': (c.textPrimary, c.safeTint),
      };
      for (final (verdict, color, tint) in [
        ('scam', c.scam, c.scamTint),
        ('suspicious', c.suspicious, c.suspiciousTint),
        ('safe', c.safe, c.safeTint),
      ]) {
        pairs['$verdict on a card'] = (color, c.surfaceCard);
        pairs['$verdict on the page'] = (color, c.surfaceBackground);
        pairs['$verdict on its tint'] = (color, tint);
      }
      for (final MapEntry(key: what, value: (fg, bg)) in pairs.entries) {
        final ratio = _contrast(fg, bg);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: '$what: ${_hex(fg)} on ${_hex(bg)} = ${ratio.toStringAsFixed(2)}:1');
      }
    });

    test('$name theme: field edges and the verdict bar stand out at 3:1 (non-text)', () {
      for (final under in [c.surfaceCard, c.surfaceBackground]) {
        expect(_contrast(c.borderField, under), greaterThanOrEqualTo(3), reason: 'border/field on ${_hex(under)}');
      }
      for (final color in [c.scam, c.suspicious, c.safe]) {
        expect(_contrast(color, c.surfaceCard), greaterThanOrEqualTo(3), reason: '${_hex(color)} bar on its card track');
      }
    });

    testWidgets('$name theme: verdict word and chip on the verdict card keep 4.5:1', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          theme: buildAppTheme(brightness),
          home: Scaffold(
            body: Column(children: [
              for (final verdict in _verdicts) VerdictCard(verdict: verdict, probability: 0.5, category: 'fake_bank'),
            ]),
          ),
        ),
      ));

      final context = tester.element(find.byType(Scaffold));
      for (final verdict in _verdicts) {
        final style = VerdictStyle.of(context, verdict);
        final card = find.byType(VerdictCard).at(_verdicts.indexOf(verdict));
        final word = tester.widget<Text>(find.descendant(of: card, matching: find.text(
          {'scam': 'Мошенничество', 'suspicious': 'Подозрительно', 'safe': 'Безопасно'}[verdict]!,
        )));
        expect(_contrast(word.style!.color!, style.tint), greaterThanOrEqualTo(4.5), reason: '$verdict word');

        final badge = find.descendant(of: card, matching: find.byType(VerdictBadge));
        final fill = (tester.widget<Container>(find.descendant(of: badge, matching: find.byType(Container))).decoration! as BoxDecoration).color!;
        final label = tester.widget<Text>(find.descendant(of: badge, matching: find.byType(Text))).style!.color!;
        expect(_contrast(label, fill), greaterThanOrEqualTo(4.5), reason: '$verdict chip');
      }
    });
  }
}
