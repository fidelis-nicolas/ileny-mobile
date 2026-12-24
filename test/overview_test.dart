import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/home/data/overview_repository.dart';
import 'package:mobile/features/home/widgets/home_sections.dart';
import 'package:mobile/features/leave/data/leave_models.dart';
import 'package:mobile/features/leave/screens/leave_screen.dart';
import 'package:mobile/features/payslips/screens/payslips_screen.dart';

LeaveBalanceResponse _balance(String type, double total, double left) => LeaveBalanceResponse.fromJson({
      'id': type, 'employeeId': 'e', 'leaveTypeId': type, 'leaveTypeName': type, 'year': 2026,
      'totalDays': total, 'usedDays': total - left, 'remainingDays': left,
    });

void main() {
  test('payday reads as the expected take-home', () {
    final payday = FeedItem.fromJson({'kind': 'PAYDAY', 'title': 'Payday is Thursday', 'attention': false, 'amount': 238400});
    expect(feedDetail(payday), '₦238,400 expected');
    final query = FeedItem.fromJson({'kind': 'QUERY_REPLY', 'title': 'HR needs your reply', 'detail': 'Lateness', 'attention': true});
    expect(feedDetail(query), 'Lateness');
  });

  test('upcoming pay parses money given as numbers', () {
    final pay = UpcomingPay.fromJson({
      'month': 12, 'year': 2026, 'payDate': '2026-12-24', 'approved': false,
      'gross': 285000, 'tax': 21300.5, 'pension': 22800, 'lateness': 2500, 'otherDeductions': 0, 'net': 238400,
    });
    expect(pay.net, 238400);
    expect(pay.tax, 21300.5);
    expect(pay.approved, isFalse);
  });

  test('the headline balance is annual leave, else the largest allowance', () {
    expect(headlineBalance([_balance('Sick', 12, 11), _balance('Annual leave', 21, 12)])!.leaveTypeName, 'Annual leave');
    expect(headlineBalance([_balance('Sick', 12, 11), _balance('Study', 15, 3)])!.leaveTypeName, 'Study');
    expect(headlineBalance(const []), isNull);
  });

  test('payslip periods carry the year only when it is not this year', () {
    final year = DateTime.now().year;
    expect(payslipPeriod(11, year), 'November');
    expect(payslipPeriod(11, year - 1), 'November ${year - 1}');
  });
}
