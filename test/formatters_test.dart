import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/format/formatters.dart';
import 'package:mobile/core/format/money.dart';

void main() {
  final thisYear = DateTime.now().year;

  group('formatMoney', () {
    test('drops kobo when there are none and keeps them when there are', () {
      expect(formatMoney(238400), '₦238,400');
      expect(formatMoney(1362261.35), '₦1,362,261.35');
    });

    test('writes a deduction with a real minus sign and never a negative zero', () {
      expect(formatMoney(-2500), '\u2212₦2,500');
      expect(formatMoney(-0.0), '₦0');
    });
  });

  group('dates', () {
    test('day before month, the year only when it is not this year', () {
      expect(formatDay('$thisYear-12-18'), '18 Dec');
      expect(formatDay('${thisYear - 1}-09-21'), '21 Sep ${thisYear - 1}');
    });

    test('a bare date stays on its own day', () {
      expect(formatDay('$thisYear-01-01'), '1 Jan');
    });

    test('24-hour times and moments', () {
      expect(formatClock(DateTime(thisYear, 12, 18, 8, 47)), '08:47');
      expect(formatMoment(DateTime(thisYear, 12, 18, 14, 5)), '18 Dec, 14:05');
    });

    test('a dash for nothing, and the value itself when it will not parse', () {
      expect(formatDay(null), '—');
      expect(formatDay('soon'), 'soon');
    });

    test('a span of days is written once', () {
      expect(formatDayRange('$thisYear-12-29', '$thisYear-12-31'), '29 – 31 Dec');
      expect(formatDayRange('$thisYear-09-28', '$thisYear-10-02'), '28 Sep – 2 Oct');
      expect(formatDayRange('$thisYear-12-18', '$thisYear-12-18'), '18 Dec');
      expect(formatDayRange('2025-12-30', '2026-01-02'), '30 Dec 2025 – 2 Jan 2026');
    });

    test('day counts drop ".0" and never say "day(s)"', () {
      expect(formatDays(1), '1 day');
      expect(formatDays(3.0), '3 days');
      expect(formatDays(1.5), '1.5 days');
    });

    test('a status code becomes a word', () {
      expect(statusWord('APPROVED'), 'Approved');
      expect(statusWord('IN_REVIEW'), 'In review');
    });
  });
}
