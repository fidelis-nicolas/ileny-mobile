import 'package:intl/intl.dart';

/// Dates and times the way the design writes them (ileny-design/DEVELOPER-GUIDE.md, "Writing"):
/// day before month, the year only when it is not this year, and the 24-hour clock.
///
/// Each takes an ISO string or a [DateTime], returns an em dash for nothing, and echoes a value
/// it cannot parse, so a bad value from the API shows as itself rather than as a crash.

DateTime? _parse(Object? value) {
  if (value == null) return null;
  if (value is DateTime) return value.toLocal();
  final text = value.toString();
  if (text.isEmpty) return null;
  final parsed = DateTime.tryParse(text);
  // A bare date ("2026-12-18") is a calendar day, not a moment: keep it on its own day.
  if (parsed == null) return null;
  return text.length <= 10 ? parsed : parsed.toLocal();
}

String _yearSuffix(DateTime date) => date.year == DateTime.now().year ? '' : ' y';

/// "18 Dec", or "18 Dec 2025" when it is not this year.
String formatDay(Object? value) {
  final date = _parse(value);
  if (date == null) return value == null || '$value'.isEmpty ? '—' : '$value';
  return DateFormat('d MMM${_yearSuffix(date)}').format(date);
}

/// "Friday 18 December", for headings and the home screen.
String formatLongDay(Object? value) {
  final date = _parse(value);
  if (date == null) return value == null || '$value'.isEmpty ? '—' : '$value';
  return DateFormat('EEEE d MMMM${_yearSuffix(date)}').format(date);
}

/// "08:47".
String formatClock(Object? value) {
  final date = _parse(value);
  if (date == null) return value == null || '$value'.isEmpty ? '—' : '$value';
  return DateFormat('HH:mm').format(date);
}

/// "18 Dec, 14:05".
String formatMoment(Object? value) {
  final date = _parse(value);
  if (date == null) return value == null || '$value'.isEmpty ? '—' : '$value';
  return DateFormat('d MMM${_yearSuffix(date)}, HH:mm').format(date);
}
