const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// 14 Sep 2026
String formatDate(DateTime? date, {String empty = 'Select date'}) {
  if (date == null) return empty;
  return '${date.day} ${_months[date.month - 1]} ${date.year}';
}

/// Mon, 14 Sep
String formatShortDate(DateTime date) {
  return '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';
}

/// $1,900 or $264.00
String formatMoney(num amount, {bool cents = false}) {
  final fixed = amount.toStringAsFixed(cents ? 2 : 0);
  final parts = fixed.split('.');
  final whole = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (m) => '${m[1]},',
  );
  return parts.length > 1 ? '\$$whole.${parts[1]}' : '\$$whole';
}

String pluralDays(int days) => '$days day${days == 1 ? '' : 's'}';

/// The date the API expects: 2026-09-14
String apiDate(DateTime date) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${date.year}-${two(date.month)}-${two(date.day)}';
}

DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
