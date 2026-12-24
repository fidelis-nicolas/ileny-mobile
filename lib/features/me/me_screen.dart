import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth/roles.dart';
import '../../core/theme/ileny_theme.dart';
import '../attendance/screens/attendance_screen.dart';
import '../attendance/screens/team_attendance_screen.dart';
import '../auth/state/auth_state.dart';
import '../billing/screens/subscription_screen.dart';
import '../discipline/screens/my_queries_screen.dart';
import '../documents/screens/my_documents_screen.dart';
import '../employees/screens/directory_screen.dart';
import '../employees/screens/profile_screen.dart';
import '../payroll/screens/payroll_cycles_screen.dart';
import '../performance/screens/my_appraisals_screen.dart';
import '../performance/screens/my_goals_screen.dart';
import '../policies/my_policies_screen.dart';
import '../home/data/overview_repository.dart';
import '../recruitment/data/recruitment_repository.dart';
import '../recruitment/screens/internal_jobs_screen.dart';
import '../recruitment/screens/recruitment_screen.dart';
import '../whistleblow/screens/raise_report_screen.dart';

/// The design's Me tab: who you are, then everything that used to sit in the home screen's grid
/// and app bar, as plain rows under headings. Nothing was dropped in the move from six tabs to
/// five: Attendance is here and on Home, and each gate below is the one the grid had.
class MeScreen extends StatefulWidget {
  const MeScreen({super.key});

  @override
  State<MeScreen> createState() => _MeScreenState();
}

class _MeScreenState extends State<MeScreen> {
  Future<RecruitmentAccess>? _recruitment;
  // "For you" also says what is missing from this person's own record (design Phone-Me.png).
  Future<List<FeedItem>>? _feed;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthState>();
    if (auth.currentUser?.employeeId != null) _feed = context.read<OverviewRepository>().feed();
    if (auth.currentUser?.employeeId != null ||
        auth.hasAnyPermission(const ['recruitment:manage', 'recruitment:review', 'recruitment:approve'])) {
      _recruitment = context.read<RecruitmentRepository>().access();
    }
  }

  void _open(Widget screen) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final auth = context.watch<AuthState>();
    final user = auth.currentUser;
    final hasEmployeeRecord = user?.employeeId != null;
    final name = user?.employeeFullName?.trim().isNotEmpty == true ? user!.employeeFullName!.trim() : (user?.email ?? '');
    final role = user == null || user.roleNames.isEmpty ? null : _roleLabel(user.roleNames.first);

    return Scaffold(
      appBar: AppBar(title: const Text('Me')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // Who is signed in, with the arch-shaped initials badge.
          Row(
            children: [
              _ArchInitials(name: name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: Theme.of(context).textTheme.titleLarge, overflow: TextOverflow.ellipsis),
                    if (role != null || user?.tenantName != null)
                      Text(
                        [role, user?.tenantName].whereType<String>().join(' · '),
                        style: TextStyle(fontSize: 14, color: c.inkMuted),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          if (_feed != null)
            FutureBuilder<List<FeedItem>>(
              future: _feed,
              builder: (context, snapshot) {
                final missingKin = (snapshot.data ?? const <FeedItem>[]).any((item) => item.kind == 'NEXT_OF_KIN');
                if (!missingKin) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: IlenyRow(
                    title: 'Next of kin',
                    subtitle: 'Not added yet',
                    status: IlenyStatus.attention,
                    onTap: () => _open(const ProfileScreen()),
                  ),
                );
              },
            ),

          if (hasEmployeeRecord) ...[
            const SectionHeader('My work'),
            IlenyRow(title: 'My attendance', subtitle: 'History, corrections and this month', onTap: () => _open(const AttendanceScreen())),
            IlenyRow(title: 'My appraisals', onTap: () => _open(const MyAppraisalsScreen())),
            IlenyRow(title: 'My goals', onTap: () => _open(const MyGoalsScreen())),
            IlenyRow(title: 'My queries', onTap: () => _open(const MyQueriesScreen())),
            const SizedBox(height: 28),
          ],

          const SectionHeader('Documents'),
          IlenyRow(title: 'My documents', onTap: () => _open(const MyDocumentsScreen())),
          FutureBuilder<List<FeedItem>>(
            future: _feed,
            builder: (context, snapshot) {
              final toAccept = (snapshot.data ?? const <FeedItem>[]).where((item) => item.kind == 'POLICY_TO_ACCEPT').length;
              return IlenyRow(
                title: 'Policies',
                subtitle: toAccept == 0 ? 'Read and acknowledge' : '$toAccept to accept',
                status: toAccept == 0 ? null : IlenyStatus.attention,
                onTap: () => _open(const MyPoliciesScreen()),
              );
            },
          ),
          if (_recruitment != null)
            FutureBuilder<RecruitmentAccess>(
              future: _recruitment,
              builder: (context, snapshot) {
                final access = snapshot.data;
                if (access == null || !access.internalJobs) return const SizedBox.shrink();
                return IlenyRow(title: 'Internal jobs', onTap: () => _open(const InternalJobsScreen()));
              },
            ),
          const SizedBox(height: 28),

          // Only the rows this person's permissions open, each gated as the old grid was.
          _ManageSection(recruitment: _recruitment, open: _open),

          const SectionHeader('Account'),
          IlenyRow(title: 'My profile', subtitle: 'Personal details and password', onTap: () => _open(const ProfileScreen())),
          IlenyRow(
            title: 'Raise a concern',
            subtitle: 'In confidence, to the people who handle reports',
            onTap: () => _open(const RaiseReportScreen()),
          ),
          const SizedBox(height: 28),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.read<AuthState>().logout(),
              style: TextButton.styleFrom(foregroundColor: c.inkSoft, padding: EdgeInsets.zero),
              child: const Text('Sign out', style: TextStyle(fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }

  static String _roleLabel(String role) => switch (role) {
        'SUPER_ADMIN' => 'Super admin',
        'ORG_ADMIN' => 'Organisation admin',
        'HR_MANAGER' => 'HR manager',
        'HOD' => 'Head of department',
        'EMPLOYEE' => 'Employee',
        _ => role[0] + role.substring(1).toLowerCase().replaceAll('_', ' '),
      };
}

class _ManageSection extends StatelessWidget {
  const _ManageSection({required this.recruitment, required this.open});

  final Future<RecruitmentAccess>? recruitment;
  final void Function(Widget) open;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    return FutureBuilder<RecruitmentAccess>(
      future: recruitment,
      builder: (context, snapshot) {
        final access = snapshot.data;
        final rows = <Widget>[
          if (auth.hasAnyPermission(kTeamAttendancePermissions))
            IlenyRow(title: 'Team attendance', onTap: () => open(const TeamAttendanceScreen())),
          if (auth.hasAnyPermission(kDirectoryPermissions))
            IlenyRow(title: 'Directory', onTap: () => open(const DirectoryScreen())),
          if (access?.workspace == true)
            IlenyRow(title: 'Recruitment', onTap: () => open(RecruitmentScreen(access: access!))),
          if (auth.hasAnyPermission(kPayrollPermissions))
            IlenyRow(title: 'Payroll cycles', onTap: () => open(const PayrollCyclesScreen())),
          if (auth.hasAnyPermission(kInvitePermissions))
            IlenyRow(title: 'Subscription', onTap: () => open(const SubscriptionScreen())),
        ];
        if (rows.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(children: [const SectionHeader('Manage'), ...rows]),
        );
      },
    );
  }
}

/// The initials badge in the logo's arch shape (DEVELOPER-GUIDE "Initials"), 48 by 52 here.
class _ArchInitials extends StatelessWidget {
  const _ArchInitials({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final parts = name.split(RegExp(r'[\s@._-]+')).where((p) => p.isNotEmpty).toList();
    final initials = parts.take(2).map((p) => p[0].toUpperCase()).join();
    return Container(
      width: 48,
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.surfaceTint,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(10)),
      ),
      child: Text(initials, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.inkSoft)),
    );
  }
}
