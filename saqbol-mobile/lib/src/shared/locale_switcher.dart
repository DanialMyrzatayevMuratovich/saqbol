import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/strings.dart';
import 'saq_widgets.dart';

/// ҚАЗ / РУС / ENG at the top of onboarding and login. Each language is
/// written in itself, so it can be found whatever the interface is set to.
class LocaleSwitcher extends ConsumerWidget {
  const LocaleSwitcher({super.key});

  static const codes = {
    AppLocale.kk: 'ҚАЗ',
    AppLocale.ru: 'РУС',
    AppLocale.en: 'ENG',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SaqSegmented<AppLocale>(
      options: [for (final entry in codes.entries) (entry.key, entry.value)],
      selected: ref.watch(localeControllerProvider),
      onChanged: (locale) => ref.read(localeControllerProvider.notifier).select(locale),
    );
  }
}
