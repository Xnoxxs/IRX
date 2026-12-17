/// Client-side mirror of the server rules in `create_availability_request`.
/// The database enforces every rule again; these only give immediate feedback.
library;

/// Discovery normalisation: case, spaces and separators are ignored.
/// It is used to find and confirm the *same* reference, never to infer substitutes.
String normalizeReference(String value) => value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

bool referencesMatch(String typed, String listed) =>
    normalizeReference(typed).isNotEmpty && normalizeReference(typed) == normalizeReference(listed);

const maxPickupDaysAhead = 30;

/// Earliest and latest selectable pickup dates relative to [today] (local date).
(DateTime, DateTime) pickupWindow(DateTime today) {
  final t = DateTime(today.year, today.month, today.day);
  return (t.add(const Duration(days: 1)), t.add(const Duration(days: maxPickupDaysAhead)));
}

String? validateQuantity(String raw, int available) {
  final text = raw.trim();
  if (text.isEmpty) return 'Enter the number of units you need.';
  if (!RegExp(r'^\d+$').hasMatch(text)) return 'Use a whole number, without decimals or signs.';
  final n = int.tryParse(text);
  if (n == null || n < 1) return 'Request at least 1 unit.';
  if (available <= 0) return 'No units are currently available.';
  if (n > available) return 'Only $available ${available == 1 ? 'unit is' : 'units are'} available.';
  return null;
}

String? validatePickupDate(DateTime? date, DateTime today) {
  if (date == null) return 'Choose a preferred pickup date.';
  final (first, last) = pickupWindow(today);
  final d = DateTime(date.year, date.month, date.day);
  if (d.isBefore(first) || d.isAfter(last)) {
    return 'Choose a date from tomorrow up to $maxPickupDaysAhead days ahead.';
  }
  return null;
}

/// Subtotal in euro, computed in integer cents to avoid floating-point drift.
double subtotal(double unitPrice, int quantity) => ((unitPrice * 100).round() * quantity) / 100;
