import 'package:decimal/decimal.dart';

/// How the app shows money, liters, dates and times. Every format is the
/// same in Burmese and English: Western digits, English month names and
/// `AM`/`PM`, so amounts and times read the same on every screen.

/// Reads a decimal string from the API (`"3500.00"`) exactly, never through
/// binary floating point.
Decimal parseDecimal(String value) => Decimal.parse(value);

/// Reads a decimal string the API may leave out (or send as `null`), as
/// [parseDecimal] does; `null` when it did.
Decimal? parseOptionalDecimal(Object? value) =>
    value == null ? null : parseDecimal(value as String);

/// Money in kyats: `1,250,000 Ks`, with decimals only when they aren't `.00`.
String formatMoney(Decimal amount) {
  final [whole, cents] = amount.toStringAsFixed(2).split('.');
  return '${_grouped(whole)}${cents == '00' ? '' : '.$cents'} Ks';
}

/// Money that may be missing: [formatMoney], or a dash when there is none.
/// A missing figure is shown as missing, never worked out.
String formatOptionalMoney(Decimal? amount) =>
    amount == null ? '–' : formatMoney(amount);

/// Liters: `1,250.5 L`, to the API's three places with trailing zeros dropped.
String formatLiters(Decimal liters) {
  final [whole, fraction] = liters.toStringAsFixed(3).split('.');
  final shown = fraction.replaceFirst(RegExp(r'0+$'), '');
  return '${_grouped(whole)}${shown.isEmpty ? '' : '.$shown'} L';
}

/// Asia/Yangon is UTC+06:30 all year (no daylight saving).
const yangonOffset = Duration(hours: 6, minutes: 30);

/// Reads an ISO 8601 datetime from the API, whatever offset it carries.
DateTime parseApiDateTime(String value) => DateTime.parse(value).toUtc();

/// The date in Yangon: `22 Nov 2026`.
String formatDate(DateTime instant) => formatDay(_inYangon(instant));

/// A calendar date, taken as it is (no time zone): `22 Nov 2026`.
String formatDay(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// A calendar date as the API's date filters take it: `2026-11-22`.
String apiDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// An instant as the API takes it, in Yangon time with its offset:
/// `2026-11-22T10:00:00+06:30`.
String apiDateTime(DateTime instant) {
  final t = _inYangon(instant);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${apiDate(t)}T${two(t.hour)}:${two(t.minute)}:${two(t.second)}'
      '+06:30';
}

/// The time in Yangon, 12-hour with English `AM`/`PM`: `2:30 PM`.
String formatTime(DateTime instant) {
  final local = _inYangon(instant);
  final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
}

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// [instant] as Yangon wall-clock time, carried in a UTC [DateTime] so the
/// phone's own time zone never enters into it.
DateTime _inYangon(DateTime instant) => instant.toUtc().add(yangonOffset);

/// Inserts thousands separators into a string of Western digits.
String _grouped(String whole) {
  final sign = whole.startsWith('-') ? '-' : '';
  final digits = whole.substring(sign.length);
  final out = StringBuffer(sign);
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}
