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

/// A span of days, written once: "29 – 31 Dec", "28 Sep – 2 Oct", a single day as [formatDay].
String formatDayRange(Object? start, Object? end) {
  final from = _parse(start);
  final to = _parse(end);
  if (from == null) return formatDay(start);
  if (to == null || to == from) return formatDay(from);
  if (from.year != to.year) return '${DateFormat('d MMM y').format(from)} – ${DateFormat('d MMM y').format(to)}';
  if (from.month != to.month) return '${DateFormat('d MMM').format(from)} – ${formatDay(to)}';
  return '${from.day} – ${formatDay(to)}';
}

/// "1 day", "3 days", "1.5 days": no ".0", and never "day(s)".
String formatDays(num days) {
  final whole = days == days.roundToDouble();
  final figure = whole ? days.round().toString() : days.toString();
  return '$figure ${days == 1 ? 'day' : 'days'}';
}

/// "APPROVED" → "Approved", "IN_REVIEW" → "In review": a status is a word, not a code.
String statusWord(String status) {
  final words = status.toLowerCase().replaceAll('_', ' ');
  return words.isEmpty ? words : words[0].toUpperCase() + words.substring(1);
}
