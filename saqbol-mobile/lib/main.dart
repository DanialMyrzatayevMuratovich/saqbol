import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'src/app.dart';

Future<void> main() async {
  // Month names for «18 декабря» in History, in every interface language.
  await initializeDateFormatting();
  runApp(const ProviderScope(child: SaqBolApp()));
}
