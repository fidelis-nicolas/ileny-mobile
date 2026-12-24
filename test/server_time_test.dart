import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/attendance/data/attendance_models.dart';

void main() {
  test('keeps the organisation offset apart from the instant', () {
    final time = ServerTime.fromJson({'now': '2027-01-01T00:30:00+01:00', 'timezone': 'Africa/Lagos', 'today': '2027-01-01'});

    expect(time.instant, DateTime.utc(2026, 12, 31, 23, 30));
    expect(time.offset, const Duration(hours: 1));
    expect(time.timezone, 'Africa/Lagos');
  });

  test('reads a negative offset and a UTC instant', () {
    expect(ServerTime.fromJson({'now': '2026-12-18T08:00:00-05:30'}).offset, const Duration(hours: -5, minutes: -30));
    expect(ServerTime.fromJson({'now': '2026-12-18T08:00:00Z'}).offset, Duration.zero);
  });
}
