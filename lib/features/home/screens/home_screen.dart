import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/roles.dart';
import '../../../core/format/formatters.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../attendance/data/attendance_repository.dart';
import '../../attendance/widgets/today_clock.dart';
import '../../auth/data/auth_models.dart';
import '../../auth/state/auth_state.dart';
import '../../employees/data/employee_models.dart';
import '../../employees/data/employee_repository.dart';
import '../../employees/screens/employee_avatar.dart';
import '../data/overview_repository.dart';
import '../widgets/home_sections.dart';

/// The design's phone Home (ileny-design/screens/Phone-Home.png): a greeting, today's clock-in,
/// then what is worth knowing today. The shortcut grid that used to sit here moved to the Me tab.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Future<_HomeKpis>? _kpiFuture;
  Future<List<UpcomingBirthdayResponse>>? _birthdaysFuture;
  Future<MyWeek>? _weekFuture;
  Future<List<FeedItem>>? _feedFuture;

  void _loadOwn() {
    if (context.read<AuthState>().currentUser?.employeeId == null) return;
    final sections = loadHomeSections(context);
    _weekFuture = sections.week;
    _feedFuture = sections.feed;
  }

  @override
  void initState() {
    super.initState();
    final authState = context.read<AuthState>();
    _loadOwn();
    // Headcount comes from the employee list and the rate from the daily register, and both
    // accept the department-scoped read — so a head of department gets the same two tiles,
    // counting their own team. The panel hides itself on error, which covers someone holding
    // one of the two permissions but not the other.
    if (authState.hasAnyPermission(kDirectoryPermissions)) {
      _kpiFuture = _loadKpis();
    }
    // A separate gate, because `/employees/birthdays` has no department tier and takes the
    // tenant-wide `employee:read` alone. Under the directory gate a head of department would
    // be shown a section whose one request comes back 403. Employees still get their own
    // greeting as a notification.
    if (authState.hasAnyPermission(kBirthdayPermissions)) {
      _birthdaysFuture = context.read<EmployeeRepository>().upcomingBirthdays(days: 30);
    }
  }

  Future<_HomeKpis> _loadKpis() async {
    final employees = context.read<EmployeeRepository>();
    final attendance = context.read<AttendanceRepository>();

    final headcountPage = await employees.list(status: 'ACTIVE', page: 0, size: 1);
    final today = await attendance.daily();
    final present = today
        .where((record) => record.status == 'PRESENT' || record.status == 'LATE')
        .length;
    final headcount = headcountPage.totalElements;
    final rate = headcount == 0 ? 0.0 : (present / headcount) * 100;
    return _HomeKpis(headcount: headcount, attendanceRatePercent: rate);
  }

  final _clockKey = GlobalKey<TodayClockState>();

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthState>();
    final user = authState.currentUser;
    final hasEmployeeRecord = user?.employeeId != null;

    return Scaffold(
      appBar: AppBar(
        title: user == null ? const Text('Home') : _OrgBrandingTitle(user: user),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            if (_kpiFuture != null) _kpiFuture = _loadKpis();
            _loadOwn();
            if (_birthdaysFuture != null) {
              _birthdaysFuture = context.read<EmployeeRepository>().upcomingBirthdays(days: 30);
            }
          });
          await _clockKey.currentState?.reload();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            _Greeting(user: user),
            // Accounts with no staff record (an administrator who is not on the payroll) have
            // nothing to clock, so they go straight to the figures.
            if (hasEmployeeRecord) ...[
              const SizedBox(height: 28),
              Center(child: TodayClock(key: _clockKey)),
              if (_weekFuture != null) ThisWeekSection(future: _weekFuture!),
              if (_feedFuture != null) ForYouSection(future: _feedFuture!),
            ],
            if (_kpiFuture != null) ...[
              const SizedBox(height: 32),
              const SectionHeader('Today across the team'),
              FutureBuilder<_HomeKpis>(
                future: _kpiFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (snapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text("Today's figures aren't available right now.", style: Theme.of(context).textTheme.bodySmall),
                    );
                  }
                  final kpis = snapshot.data!;
                  return Row(
                    children: [
                      Expanded(child: _KpiTile(label: 'Active staff', value: '${kpis.headcount}')),
                      const SizedBox(width: 20),
                      Expanded(
                        child: _KpiTile(label: 'In today', value: '${kpis.attendanceRatePercent.toStringAsFixed(0)}%'),
                      ),
                    ],
                  );
                },
              ),
            ],
            if (_birthdaysFuture != null)
              FutureBuilder<List<UpcomingBirthdayResponse>>(
                future: _birthdaysFuture,
                builder: (context, snapshot) {
                  // No section while loading, on error, or when nobody has a birthday coming up.
                  final birthdays = snapshot.data;
                  if (birthdays == null || birthdays.isEmpty) return const SizedBox.shrink();
                  final shown = birthdays.take(5).toList();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 32),
                      const SectionHeader('Birthdays'),
                      for (final birthday in shown) _BirthdayRow(birthday: birthday),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Greeting block, as the design's phone home: "Good morning, Tunde" in the display serif and
/// the date under it in plain text.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.user});

  final MeResponse? user;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final hour = now.hour;
    final partOfDay = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    // First name only: the full legal name is the wrong register for a greeting.
    final name = _firstName(user);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name == null ? partOfDay : '$partOfDay, $name',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        Text(formatLongDay(now), style: TextStyle(fontSize: 15, color: context.il.inkMuted)),
      ],
    );
  }
}

/// The name to greet someone by, best available first.
///
/// Not every account has an employee record behind it — an administrator set up
/// to run the organisation need not be on its payroll — so the full name can be
/// missing. It used to fall through to the raw email address, which greeted such
/// a user as "admin@ileny.app": correct, and plainly not a name. The local part
/// is a better guess, since a work address is usually built from one, and it is
/// split on the separators that commonly join a first and last name so
/// "jonas.weber" greets Jonas rather than the whole handle.
String? _firstName(MeResponse? user) {
  final fullName = user?.employeeFullName?.trim();
  if (fullName != null && fullName.isNotEmpty) {
    return fullName.split(RegExp(r'\s+')).first;
  }

  final email = user?.email;
  if (email == null || !email.contains('@')) return null;
  final local = email.split('@').first.split(RegExp(r'[._-]')).first;
  if (local.isEmpty) return null;

  return local[0].toUpperCase() + local.substring(1);
}

/// One upcoming birthday. No age and no year — the backend does not send the
/// year of birth, which is deliberate.
class _BirthdayRow extends StatelessWidget {
  const _BirthdayRow({required this.birthday});

  final UpcomingBirthdayResponse birthday;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final isToday = birthday.daysUntil == 0;

    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
      child: Row(
        children: [
          EmployeeAvatar(photoUrl: birthday.photoUrl, initials: _initials(birthday.fullName), radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(birthday.fullName, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: c.ink)),
                if (birthday.departmentName != null)
                  Text(birthday.departmentName!, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: c.inkMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatDay(birthday.nextBirthday), style: tabular.copyWith(fontSize: 15, color: c.ink)),
              Text(
                switch (birthday.daysUntil) {
                  0 => 'Today',
                  1 => 'Tomorrow',
                  final days => 'In $days days',
                },
                style: TextStyle(fontSize: 13, color: isToday ? c.attentionInk : c.inkMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    final first = words.isNotEmpty && words[0].isNotEmpty ? words[0][0] : '';
    final second = words.length > 1 && words[1].isNotEmpty ? words[1][0] : '';
    return '$first$second'.toUpperCase();
  }
}

/// Organisation branding shown in the Home AppBar — logo (falls back to
/// initials, same as [EmployeeAvatar]) alongside the tenant name.
class _OrgBrandingTitle extends StatelessWidget {
  const _OrgBrandingTitle({required this.user});

  final MeResponse user;

  @override
  Widget build(BuildContext context) {
    final name = user.tenantName;
    if (name == null || name.isEmpty) return const Text('Home');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        EmployeeAvatar(photoUrl: user.tenantLogoUrl, initials: _initials(name), radius: 14),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ],
    );
  }

  String _initials(String name) {
    final words = name.trim().split(RegExp(r'\s+'));
    final first = words.isNotEmpty && words[0].isNotEmpty ? words[0][0] : '';
    final second = words.length > 1 && words[1].isNotEmpty ? words[1][0] : '';
    return '$first$second'.toUpperCase();
  }
}

class _HomeKpis {
  const _HomeKpis({required this.headcount, required this.attendanceRatePercent});

  final int headcount;
  final double attendanceRatePercent;
}

/// A single figure with its label, as the design's figures: a line above, the label in muted
/// text, then the number in the display serif with tabular digits.
class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: c.inkMuted)),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
