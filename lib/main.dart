import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'core/network/dio_client.dart';
import 'core/push/push_notification_service.dart';
import 'core/router.dart';
import 'core/storage/cookie_jar_provider.dart';
import 'core/storage/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'features/announcements/data/announcement_repository.dart';
import 'features/attendance/data/attendance_repository.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/state/auth_state.dart';
import 'features/billing/data/subscription_repository.dart';
import 'features/discipline/data/discipline_repository.dart';
import 'features/documents/data/document_repository.dart';
import 'features/employees/data/employee_repository.dart';
import 'features/leave/data/leave_repository.dart';
import 'features/notifications/data/notification_repository.dart';
import 'features/payroll/data/payroll_repository.dart';
import 'features/policies/policy_repository.dart';
import 'features/performance/data/performance_repository.dart';
import 'features/recruitment/data/recruitment_repository.dart';
import 'features/home/data/overview_repository.dart';
import 'features/payslips/data/payslip_repository.dart';
import 'features/notifications/state/notifications_state.dart';
import 'features/whistleblow/data/whistleblow_repository.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The fonts ship in assets/fonts. Never download them: a first launch without signal would
  // otherwise show the platform font, and it saves a request to Google on every new install.
  GoogleFonts.config.allowRuntimeFetching = false;
  LicenseRegistry.addLicense(() async* {
    for (final family in ['Fraunces', 'Inter']) {
      final text = await rootBundle.loadString('assets/fonts/OFL-$family.txt');
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });

  // Best-effort: a Firebase misconfiguration must never block app startup —
  // push simply stays off for the session and NotificationsState's polling
  // covers it. Both platforms are configured now, so this failing means
  // something is wrong rather than merely unfinished; it is still caught,
  // because a notification channel is not worth a launch failure.
  // See firebase_options.dart.
  try {
    final options = DefaultFirebaseOptions.currentPlatformOrNull;
    await (options == null
        ? Firebase.initializeApp()
        : Firebase.initializeApp(options: options));
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase.initializeApp failed (push disabled for this session): $e');
  }

  final tokenStorage = TokenStorage();
  final cookieJar = await createPersistedCookieJar();

  late final AuthState authState;
  final dioClient = DioClient(
    tokenStorage: tokenStorage,
    cookieJar: cookieJar,
    onSessionExpired: () => authState.handleSessionExpired(),
  );
  final authRepository = AuthRepository(
    dioClient: dioClient,
    tokenStorage: tokenStorage,
  );
  final employeeRepository = EmployeeRepository(dioClient: dioClient);
  final attendanceRepository = AttendanceRepository(dioClient: dioClient);
  final notificationRepository = NotificationRepository(dioClient: dioClient);
  final announcementRepository = AnnouncementRepository(dioClient: dioClient);
  final leaveRepository = LeaveRepository(dioClient: dioClient);
  final payslipRepository = PayslipRepository(dioClient: dioClient);
  final disciplineRepository = DisciplineRepository(dioClient: dioClient);
  final performanceRepository = PerformanceRepository(dioClient: dioClient);
  final payrollRepository = PayrollRepository(dioClient: dioClient);
  final subscriptionRepository = SubscriptionRepository(dioClient: dioClient);
  final documentRepository = DocumentRepository(dioClient: dioClient);
  final policyRepository = PolicyRepository(dioClient: dioClient);
  final whistleblowRepository = WhistleblowRepository(dioClient: dioClient);
  final recruitmentRepository = RecruitmentRepository(dioClient: dioClient);
  final overviewRepository = OverviewRepository(dioClient: dioClient);
  final notificationsState = NotificationsState(repository: notificationRepository);
  final pushNotificationService = PushNotificationService(
    notificationRepository: notificationRepository,
    notificationsState: notificationsState,
  );

  authState = AuthState(authRepository: authRepository);
  authState.addListener(() {
    if (authState.status == AuthStatus.authenticated) {
      notificationsState.start();
      unawaited(pushNotificationService.start());
    } else if (authState.status == AuthStatus.unauthenticated) {
      unawaited(pushNotificationService.stop());
      notificationsState.stop();
    }
  });

  final router = buildRouter(authState);
  authState.bootstrap();

  runApp(MyApp(
    authState: authState,
    authRepository: authRepository,
    notificationsState: notificationsState,
    employeeRepository: employeeRepository,
    attendanceRepository: attendanceRepository,
    notificationRepository: notificationRepository,
    announcementRepository: announcementRepository,
    leaveRepository: leaveRepository,
    payslipRepository: payslipRepository,
    disciplineRepository: disciplineRepository,
    performanceRepository: performanceRepository,
    payrollRepository: payrollRepository,
    subscriptionRepository: subscriptionRepository,
    documentRepository: documentRepository,
    policyRepository: policyRepository,
    whistleblowRepository: whistleblowRepository,
    recruitmentRepository: recruitmentRepository,
    overviewRepository: overviewRepository,
    tokenStorage: tokenStorage,
    router: router,
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    required this.authState,
    required this.authRepository,
    required this.notificationsState,
    required this.employeeRepository,
    required this.attendanceRepository,
    required this.notificationRepository,
    required this.announcementRepository,
    required this.leaveRepository,
    required this.payslipRepository,
    required this.disciplineRepository,
    required this.performanceRepository,
    required this.payrollRepository,
    required this.subscriptionRepository,
    required this.documentRepository,
    required this.policyRepository,
    required this.whistleblowRepository,
    required this.recruitmentRepository,
    required this.overviewRepository,
    required this.tokenStorage,
    required this.router,
  });

  final AuthState authState;
  final AuthRepository authRepository;
  final NotificationsState notificationsState;
  final EmployeeRepository employeeRepository;
  final AttendanceRepository attendanceRepository;
  final NotificationRepository notificationRepository;
  final AnnouncementRepository announcementRepository;
  final LeaveRepository leaveRepository;
  final PayslipRepository payslipRepository;
  final DisciplineRepository disciplineRepository;
  final PerformanceRepository performanceRepository;
  final PayrollRepository payrollRepository;
  final SubscriptionRepository subscriptionRepository;
  final DocumentRepository documentRepository;
  final PolicyRepository policyRepository;
  final WhistleblowRepository whistleblowRepository;
  final RecruitmentRepository recruitmentRepository;
  final OverviewRepository overviewRepository;
  /// Provided so EmployeeAvatar can hand the bearer token to the image loader —
  /// /files/** is authenticated and CachedNetworkImage does not go through dio.
  final TokenStorage tokenStorage;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authState),
        ChangeNotifierProvider.value(value: notificationsState),
        // Read directly by the forgot/reset password screens — those calls are
        // anonymous and touch no session state, so they don't go via AuthState.
        Provider.value(value: authRepository),
        Provider.value(value: employeeRepository),
        Provider.value(value: attendanceRepository),
        Provider.value(value: notificationRepository),
        Provider.value(value: announcementRepository),
        Provider.value(value: leaveRepository),
        Provider.value(value: payslipRepository),
        Provider.value(value: disciplineRepository),
        Provider.value(value: performanceRepository),
        Provider.value(value: payrollRepository),
        Provider.value(value: subscriptionRepository),
        Provider.value(value: documentRepository),
        Provider.value(value: policyRepository),
        Provider.value(value: whistleblowRepository),
        Provider.value(value: recruitmentRepository),
        Provider.value(value: overviewRepository),
        Provider.value(value: tokenStorage),
      ],
      child: MaterialApp.router(
        title: 'ileny',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        // Follows the device setting. There is no in-app override yet; if one
        // is added later it belongs in a settings store read here.
        themeMode: ThemeMode.system,
        routerConfig: router,
      ),
    );
  }
}
