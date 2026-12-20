import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/attendance/data/attendance_models.dart';
import 'package:mobile/features/attendance/widgets/lateness_charges.dart';
import 'package:mobile/features/leave/data/leave_models.dart';

LatenessCharge charge({bool waived = false, String? asked, String? declined, String payroll = 'OPEN'}) =>
    LatenessCharge.fromJson({
      'id': 'c1',
      'date': '2026-12-17',
      'rule': 'Late arrival',
      'amount': 2500,
      'payrollStatus': payroll,
      'waived': waived,
      'waiverRequestStatus': asked,
      'declineReason': declined,
      'canAsk': asked == null && !waived && payroll == 'OPEN',
    });

void main() {
  test('a lateness charge says where it stands', () {
    expect(LatenessChargesState.describe(charge()), "Comes off this month's pay");
    expect(charge().canAsk, isTrue);
    expect(LatenessChargesState.describe(charge(asked: 'PENDING')), 'Asked to waive, waiting for a decision');
    expect(LatenessChargesState.describe(charge(asked: 'DECLINED', declined: 'Third time')), 'Not waived: Third time');
    expect(LatenessChargesState.describe(charge(waived: true, asked: 'APPROVED')), 'Waived');
    expect(LatenessChargesState.describe(charge(payroll: 'CLOSED')), 'Taken from pay');
  });

  test('the location check reads distances as whole metres', () {
    final check = LocationCheck.fromJson({'state': 'OUTSIDE', 'branchName': 'Ikeja', 'distanceMeters': 2140.6, 'radiusMeters': 150});
    expect(check.state, 'OUTSIDE');
    expect(check.distanceMeters, 2141);
    expect(LocationCheck.fromJson({}).state, 'NOT_SET');
  });

  test('a decision can be undone only until undoUntil', () {
    Map<String, dynamic> request(String? undoUntil) => {
          'id': 'r1', 'employeeId': 'e1', 'leaveTypeId': 't1', 'startDate': '2026-12-28', 'endDate': '2026-12-30',
          'daysRequested': 3, 'status': 'APPROVED', 'coverEmployeeName': 'Bola Ade', 'undoUntil': undoUntil,
        };
    final open = LeaveRequestResponse.fromJson(request(DateTime.now().add(const Duration(hours: 5)).toIso8601String()));
    expect(open.canUndo, isTrue);
    expect(open.coverEmployeeName, 'Bola Ade');
    expect(LeaveRequestResponse.fromJson(request(DateTime.now().subtract(const Duration(minutes: 1)).toIso8601String())).canUndo, isFalse);
    expect(LeaveRequestResponse.fromJson(request(null)).canUndo, isFalse);
  });
}
