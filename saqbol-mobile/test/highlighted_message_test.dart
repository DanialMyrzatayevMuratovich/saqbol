import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/features/sms/widgets/highlighted_message.dart';
import 'package:saqbol_mobile/src/shared/app_theme.dart';

Widget _app(Widget child, {Brightness brightness = Brightness.light}) => ProviderScope(
      child: MaterialApp(
        theme: buildAppTheme(brightness),
        home: Scaffold(body: Padding(padding: const EdgeInsets.all(20), child: child)),
      ),
    );

void main() {
  test('finds every trigger, ignoring case, and merges overlapping ones', () {
    const text = 'Служба безопасности банка, назовите код из смс. Код из СМС!';
    final ranges = highlightRanges(text, const ['код из смс', 'служба безопасности', 'безопасности банка', '  ']);
    expect(ranges.map((r) => r.textInside(text)).toList(), [
      'Служба безопасности банка',
      'код из смс',
      'Код из СМС',
    ]);
  });

  testWidgets('renders the full text and paints one rounded marker per highlighted phrase', (tester) async {
    const message = 'Служба безопасности банка. Ваша карта заблокирована, назовите код из смс';
    await tester.pumpWidget(_app(const HighlightedMessage(
      text: message,
      triggers: ['код из смс', 'служба безопасности банка'],
    )));

    final richText = tester.widget<RichText>(find.descendant(of: find.byType(HighlightedMessage), matching: find.byType(RichText)));
    expect(richText.text.toPlainText(), message);

    final paint = find.descendant(of: find.byType(HighlightedMessage), matching: find.byType(CustomPaint));
    expect(
      tester.renderObject(paint.first),
      paints
        ..rrect(color: SaqColors.light.marker)
        ..rrect(color: SaqColors.light.marker),
    );
  });

  testWidgets('a phrase that wraps gets a marker on each of its lines', (tester) async {
    tester.view.physicalSize = const Size(640, 1200);
    tester.view.devicePixelRatio = 2; // 320 pt wide
    addTearDown(tester.view.reset);
    const phrase = 'служба безопасности вашего банка просит назвать код';
    await tester.pumpWidget(_app(const HighlightedMessage(text: 'Внимание: $phrase', triggers: [phrase])));

    final paint = find.descendant(of: find.byType(HighlightedMessage), matching: find.byType(CustomPaint));
    expect(
      tester.renderObject(paint.first),
      paints
        ..rrect(color: SaqColors.light.marker)
        ..rrect(color: SaqColors.light.marker),
    );
  });

  testWidgets('no triggers: plain text, nothing painted behind it', (tester) async {
    const message = 'Привет, увидимся завтра';
    await tester.pumpWidget(_app(const HighlightedMessage(text: message, triggers: [])));

    final richText = tester.widget<RichText>(find.descendant(of: find.byType(HighlightedMessage), matching: find.byType(RichText)));
    expect(richText.text.toPlainText(), message);
    final paint = tester.widget<CustomPaint>(find.descendant(of: find.byType(HighlightedMessage), matching: find.byType(CustomPaint)).first);
    expect(paint.painter, isNull);
  });

  testWidgets('the card explains the yellow only when something is highlighted', (tester) async {
    await tester.pumpWidget(_app(const MessageCard(text: 'назовите код из смс', triggers: ['код из смс'], sender: '+7 XXX XXX XX XX')));
    expect(find.text('Жёлтым выделено то, что насторожило'), findsOneWidget);
    expect(find.text('+7 XXX XXX XX XX'), findsOneWidget);

    await tester.pumpWidget(_app(const MessageCard(text: 'Мам, я задержусь', triggers: [])));
    expect(find.text('Жёлтым выделено то, что насторожило'), findsNothing);
  });
}
