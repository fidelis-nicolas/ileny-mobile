import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/roles.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/paginated_list_view.dart';
import '../../auth/state/auth_state.dart';
import '../data/attendance_models.dart';
import '../data/attendance_repository.dart';
import '../widgets/lateness_charges.dart';
import '../widgets/today_clock.dart';
import 'request_correction_screen.dart';
import 'team_attendance_screen.dart';
import 'kiosk_screen.dart';

/// Clock in/out + this month's summary + paginated history for the signed-in
/// employee. `EMPLOYEE`-role accounts currently only hold `attendance:create`
/// on the backend (see RoleSeeder), not `attendance:read`, so summary/history
/// calls 403 for them today — that's surfaced as an inline message rather
/// than a crash, and is flagged separately as a backend permission gap to
/// close before this screen is fully usable for plain employees.
class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  AttendanceSummaryResponse? _summary;
  bool _readDenied = false;
  final _historyKey = GlobalKey<PaginatedListViewState<AttendanceResponse>>();
  final _clockKey = GlobalKey<TodayClockState>();
  late Future<AttendanceLocationSchedule?> _locationSchedule;
  late Future<AttendanceRosterWeek?> _roster;

  String get _employeeId => context.read<AuthState>().currentUser!.employeeId!;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Today's record and the clock actions live in [TodayClock]; this loads what is around it.
  Future<void> _load() async {
    final repository = context.read<AttendanceRepository>();
    final locationSchedule = repository.myLocationSchedule().onError<ApiException>((_, _) => null);
    final roster = repository.myRoster().onError<ApiException>((_, _) => null);
    setState(() {
      _locationSchedule = locationSchedule;
      _roster = roster;
    });
    try {
      final rosterWeek = await roster;
      final locations = await locationSchedule;
      final now = DateTime.tryParse(rosterWeek?.today ?? locations?.today ?? '') ?? DateTime.now();
      final summary = await repository.summary(_employeeId, month: now.month, year: now.year);
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _readDenied = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _readDenied = e.statusCode == 403);
    }
  }

  void _afterClock() {
    _historyKey.currentState?.refresh();
    _load();
  }

  /// [date] comes from the tapped history row when there is one; opened from
  /// the app bar the user picks the day themselves.
  Future<void> _requestCorrection({DateTime? date}) async {
    final submitted = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RequestCorrectionScreen(initialDate: date),
      ),
    );
    if (submitted == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Correction request submitted for review.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<AttendanceRepository>();
    final isManager = context.watch<AuthState>().hasAnyPermission(kTeamAttendancePermissions);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_calendar_outlined),
            tooltip: 'Request a correction',
            onPressed: () => _requestCorrection(),
          ),
          if (context.watch<AuthState>().currentUser?.roleNames.any(
                (role) => role == 'SUPER_ADMIN' || role == 'HR_MANAGER') ?? false)
            IconButton(
              icon: const Icon(Icons.qr_code_scanner),
              tooltip: 'Attendance kiosk',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const KioskScreen()),
              ),
            ),
          if (isManager)
            IconButton(
              icon: const Icon(Icons.groups_outlined),
              tooltip: 'Team attendance',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TeamAttendanceScreen()),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([_load(), _clockKey.currentState?.reload() ?? Future.value()]);
          _historyKey.currentState?.refresh();
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TodayClock(key: _clockKey, onChanged: _afterClock),
            const SizedBox(height: 24),
            FutureBuilder<AttendanceRosterWeek?>(
              future: _roster,
              builder: (context, snapshot) {
                final roster = snapshot.data;
                return roster == null ? const SizedBox.shrink() : _RosterCard(roster: roster);
              },
            ),
            FutureBuilder<AttendanceLocationSchedule?>(
              future: _locationSchedule,
              builder: (context, snapshot) {
                final schedule = snapshot.data;
                if (schedule == null || (schedule.primaryBranch == null && schedule.assignments.isEmpty)) {
                  return const SizedBox.shrink();
                }
                return _LocationSchedule(schedule: schedule);
              },
            ),
            if (_readDenied) ...[
              const SizedBox(height: 12),
              Text(
                "Your account doesn't have permission to view attendance "
                'history yet — you can still clock in/out above.',
                style: TextStyle(color: context.palette.textMuted, fontSize: 12),
              ),
            ],
            if (_summary != null) ...[
              const SizedBox(height: 20),
              _SummaryCard(summary: _summary!),
            ],
            const LatenessCharges(),
            const SizedBox(height: 24),
            Text(
              'History',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.palette.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a day to request a correction.',
              style: TextStyle(color: context.palette.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 420,
              child: _readDenied
                  ? Center(
                      child: Text(
                        'History is unavailable for your role right now.',
                        style: TextStyle(color: context.palette.textMuted),
                        textAlign: TextAlign.center,
                      ),
                    )
                  : PaginatedListView<AttendanceResponse>(
                      key: _historyKey,
                      emptyMessage: 'No attendance records yet.',
                      fetchPage: (page, size) =>
                          repository.history(_employeeId, page: page, size: size),
                      itemBuilder: (context, record) => _HistoryTile(
                        record: record,
                        onRequestCorrection: () => _requestCorrection(
                          date: DateTime.tryParse(record.attendanceDate),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RosterCard extends StatelessWidget {
  const _RosterCard({required this.roster});

  final AttendanceRosterWeek roster;

  String _label(AttendanceRosterDay day) {
    final start = day.startsAt;
    final end = day.endsAt;
    final hours = start == null || end == null ? null
        : '${start.substring(11, 16)} to ${end.substring(11, 16)}${start.substring(0, 10) == end.substring(0, 10) ? '' : ' next day'}';
    final status = switch (day.availability) {
      'LEAVE' => 'Approved leave',
      'HOLIDAY' => 'Holiday',
      'REST' => 'Day off',
      _ => null,
    };
    return [?day.name, ?hours, ?status,
      if (day.name == null && status == null) 'Usual hours'].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('EEE, d MMM');
    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My roster', style: Theme.of(context).textTheme.titleSmall),
            for (final day in roster.days)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('${date.format(day.date)} · ${_label(day)}'),
              ),
          ],
        ),
      ),
    );
  }
}

class _LocationSchedule extends StatelessWidget {
  const _LocationSchedule({required this.schedule});

  final AttendanceLocationSchedule schedule;

  @override
  Widget build(BuildContext context) {
    final dates = DateFormat.yMMMd();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Clock-in locations', style: Theme.of(context).textTheme.titleSmall),
          if (schedule.primaryBranch case final branch?) Text('$branch (primary)'),
          for (final assignment in schedule.assignments)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(assignment.startsOn == assignment.endsOn
                  ? '${assignment.branch} · ${dates.format(assignment.startsOn)}'
                  : '${assignment.branch} · ${dates.format(assignment.startsOn)} to ${dates.format(assignment.endsOn)}'),
            ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final AttendanceSummaryResponse summary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: _StatTile(label: 'Present', value: '${summary.daysPresent}')),
        const SizedBox(width: 10),
        Expanded(child: _StatTile(label: 'Late', value: '${summary.daysLate}')),
        const SizedBox(width: 10),
        Expanded(child: _StatTile(label: 'Absent', value: '${summary.daysAbsent}')),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border.all(color: context.palette.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: context.palette.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: context.palette.textMuted, fontSize: 12)),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.record, required this.onRequestCorrection});

  final AttendanceResponse record;
  final VoidCallback onRequestCorrection;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onRequestCorrection,
      title: Text(
        record.attendanceDate,
        style: TextStyle(color: context.palette.primary, fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        record.workHours != null
            ? '${record.workHours!.toStringAsFixed(1)}h worked'
            : 'In progress',
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(record.status, style: TextStyle(color: context.palette.textMuted, fontSize: 12)),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right, size: 18, color: context.palette.textMuted),
        ],
      ),
    );
  }
}
