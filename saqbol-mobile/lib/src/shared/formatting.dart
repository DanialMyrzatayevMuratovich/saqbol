import 'package:intl/intl.dart';

import '../core/strings.dart';

DateTime _midnight(DateTime time) => DateTime(time.year, time.month, time.day);

/// «Сегодня», «Вчера» or «18 декабря» (with the year if it is not this year).
String dayLabel(DateTime day, AppStrings strings, {DateTime? now}) {
  final today = _midnight(now ?? DateTime.now());
  final date = _midnight(day);
  if (date == today) return strings.today;
  if (date == today.subtract(const Duration(days: 1))) return strings.yesterday;
  final pattern = date.year == today.year ? 'd MMMM' : 'd MMMM y';
  try {
    return DateFormat(pattern, strings.locale.name).format(date);
  } catch (_) {
    // Month names not loaded (initializeDateFormatting not called): digits.
    return DateFormat('dd.MM.yyyy').format(date);
  }
}

/// Time of a check in a list: «10:42» today, else «вчера» or «18.12».
String shortTime(DateTime time, AppStrings strings, {DateTime? now}) {
  final local = time.toLocal();
  final today = _midnight(now ?? DateTime.now());
  final date = _midnight(local);
  if (date == today) return DateFormat('HH:mm').format(local);
  if (date == today.subtract(const Duration(days: 1))) return strings.yesterday.toLowerCase();
  return DateFormat('dd.MM').format(local);
}
