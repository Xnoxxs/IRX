import 'package:intl/intl.dart';

final _eur = NumberFormat.currency(locale: 'en_IE', symbol: '€', decimalDigits: 2);
final _dateShort = DateFormat('dd/MM/yyyy');
final _dateLong = DateFormat('EEE d MMM yyyy', 'en_GB');
final _dateTime = DateFormat('dd/MM/yyyy HH:mm');

String formatEuro(num value) => _eur.format(value);

/// Dates are shown day-first, as is usual in Catalonia and Spain.
String formatDate(DateTime d) => _dateShort.format(d);
String formatDateLong(DateTime d) => _dateLong.format(d);
String formatDateTime(DateTime d) => _dateTime.format(d.toLocal());

String formatDistance(double? km) => km == null ? '—' : '${km.toStringAsFixed(km < 10 ? 1 : 0)} km';

String pluralUnits(int n) => n == 1 ? '1 unit' : '$n units';

/// Parses a Postgres `date` (YYYY-MM-DD) as a calendar date without time-zone shifts.
DateTime parseDateOnly(String value) {
  final p = value.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

String toDateOnly(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
