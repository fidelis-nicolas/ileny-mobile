import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/dio_client.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/features/auth/data/auth_models.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';
import 'package:mobile/features/auth/state/auth_state.dart';
import 'package:mobile/features/payroll/data/payroll_models.dart';
import 'package:mobile/features/payroll/data/payroll_repository.dart';
import 'package:mobile/features/payroll/screens/payroll_cycle_detail_screen.dart';
import 'package:provider/provider.dart';

void main() {
  const cycleJson = {
    'id': 'cycle',
    'month': 11,
    'year': 2026,
    'startDate': '2026-11-01',
    'endDate': '2026-11-30',
    'status': 'OPEN',
    'employeeCount': 1,
    'totalGross': 150000,
    'totalDeductions': 5000,
    'totalNet': 145000,
  };

  test('older payroll responses use gross pay as employer cost', () {
    final cycle = PayrollCycleResponse.fromJson(cycleJson);
    expect(cycle.totalEmployerContributions, 0);
    expect(cycle.totalEmployerCost, 150000);
    expect(cycle.statutoryPending, isFalse);
  });

  test('distinguishes zero PAYE from a missing pension amount', () {
    final paye = PayrollStatutoryAmount.fromJson({
      'scheme': 'PAYE',
      'status': 'REVIEWED',
      'employeeAmount': 0,
    });
    final pension = PayrollStatutoryAmount.fromJson({
      'scheme': 'PENSION',
      'status': 'MISSING',
      'employeeAmount': null,
      'legacyRetained': true,
    });
    final cycle = PayrollCycleResponse.fromJson({
      ...cycleJson,
      'statutory': {'pending': false, 'approvalBlocked': true},
    });
    expect(paye.employeeAmount, 0);
    expect(paye.statusLabel, 'Reviewed');
    expect(pension.employeeAmount, isNull);
    expect(pension.statusLabel, contains('Recurring items still apply'));
    expect(cycle.statutoryReviewRequired, isTrue);
  });

  testWidgets(
    'reviews calculated items and blocks approval while changes are pending',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final tokens = TokenStorage();
      final client = DioClient(
        tokenStorage: tokens,
        cookieJar: CookieJar(),
        onSessionExpired: () {},
      );
      client.dio.interceptors
        ..clear()
        ..add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              expect(request.path, '/payroll/cycles/cycle/preview');
              handler.resolve(
                Response<List<dynamic>>(
                  requestOptions: request,
                  data: [
                    {
                      'id': 'run',
                      'employeeId': 'employee',
                      'employeeFullName': 'Ada Obi',
                      'employeeNumber': 'E-001',
                      'grossSalary': 150000,
                      'deductions': 5000,
                      'netSalary': 145000,
                      'status': 'DRAFT',
                      'employerContributions': 15000,
                      'employerCost': 165000,
                      'employerContributionLines': [
                        {'name': 'Company pension', 'amount': 15000},
                      ],
                      'earnings': [
                        {'name': 'Basic salary', 'amount': 147500},
                        {
                          'name': 'Service award',
                          'amount': 2500,
                          'oneOffType': 'BONUS',
                        },
                      ],
                      'deductionLines': [
                        {
                          'name': 'Advance instalment',
                          'amount': 5000,
                          'oneOffType': 'SALARY_ADVANCE_RECOVERY',
                        },
                      ],
                    },
                  ],
                ),
              );
            },
          ),
        );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(
              create: (_) =>
                  AuthState(
                      authRepository: AuthRepository(
                        dioClient: client,
                        tokenStorage: tokens,
                      ),
                    )
                    ..currentUser = MeResponse(
                      id: 'user',
                      tenantId: 'tenant',
                      email: 'finance@example.test',
                      roleNames: const [],
                      permissions: const ['payroll:approve'],
                    ),
            ),
            Provider(create: (_) => PayrollRepository(dioClient: client)),
          ],
          child: MaterialApp(
            home: PayrollCycleDetailScreen(
              cycle: PayrollCycleResponse.fromJson({
                ...cycleJson,
                'totalEmployerContributions': 15000,
                'totalEmployerCost': 165000,
                'oneOffItemsPending': true,
                'calculationRevision': 1,
              }),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Employer cost'), findsOneWidget);
      expect(find.text('165000.00'), findsOneWidget);
      expect(find.textContaining('Net pay 145000.00'), findsOneWidget);
      expect(find.text('Company pension'), findsNothing);
      expect(find.textContaining('Recalculate on the web'), findsOneWidget);
      final approve = find.widgetWithText(ElevatedButton, 'Approve payroll');
      expect(tester.widget<ElevatedButton>(approve).onPressed, isNull);

      await tester.scrollUntilVisible(find.text('Ada Obi'), 150);
      await tester.ensureVisible(find.text('Ada Obi'));
      await tester.tap(find.text('Ada Obi'));
      await tester.pumpAndSettle();
      expect(find.text('Company pension'), findsOneWidget);
      expect(find.text('Bonus · Service award'), findsOneWidget);
      expect(
        find.text('Salary advance recovery · Advance instalment'),
        findsOneWidget,
      );
      expect(find.text('-5000.00'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
