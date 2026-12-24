import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saqbol_mobile/src/core/locale_storage.dart';
import 'package:saqbol_mobile/src/core/providers.dart';
import 'package:saqbol_mobile/src/core/strings.dart';
import 'package:saqbol_mobile/src/shared/locale_switcher.dart';

class _MemoryLocaleStorage implements LocaleStorage {
  _MemoryLocaleStorage([this.code]);

  String? code;

  @override
  Future<String?> read() async => code;

  @override
  Future<void> save(String value) async => code = value;
}

Widget _app(_MemoryLocaleStorage storage) {
  return ProviderScope(
    overrides: [localeStorageProvider.overrideWithValue(storage)],
    child: MaterialApp(
      home: Scaffold(
        appBar: AppBar(actions: const [LocaleSwitcher()]),
        body: Consumer(
          builder: (context, ref, _) => Text(ref.watch(stringsProvider).login),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('offers three languages and switches the interface', (tester) async {
    final storage = _MemoryLocaleStorage();
    await tester.pumpWidget(_app(storage));
    await tester.pumpAndSettle();

    expect(find.text('Войти'), findsOneWidget);
    for (final code in ['ҚАЗ', 'РУС', 'ENG']) {
      expect(find.text(code), findsOneWidget);
    }
    expect(_selected(tester), 'РУС');

    await tester.tap(find.text('ENG'));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(_selected(tester), 'ENG');
    expect(storage.code, 'en');

    await tester.tap(find.text('ҚАЗ'));
    await tester.pumpAndSettle();

    expect(find.text('Кіру'), findsOneWidget);
    expect(storage.code, 'kk');
  });

  testWidgets('starts in the language chosen last time', (tester) async {
    await tester.pumpWidget(_app(_MemoryLocaleStorage('en')));
    await tester.pumpAndSettle();

    expect(find.text('Log in'), findsOneWidget);
    expect(_selected(tester), 'ENG');
  });
}

/// The segment marked as selected for screen readers.
String _selected(WidgetTester tester) {
  final selected = find.descendant(
    of: find.byType(LocaleSwitcher),
    matching: find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.selected ?? false)),
  );
  return tester.widget<Text>(find.descendant(of: selected, matching: find.byType(Text))).data!;
}
