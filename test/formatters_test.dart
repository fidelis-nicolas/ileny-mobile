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
  });
}
