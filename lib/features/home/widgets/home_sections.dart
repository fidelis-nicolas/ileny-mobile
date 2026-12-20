import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/format/money.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../attendance/screens/attendance_screen.dart';
import '../../discipline/screens/my_queries_screen.dart';
import '../../discipline/screens/my_query_detail_screen.dart';
import '../../employees/screens/profile_screen.dart';
import '../../payslips/screens/payslips_screen.dart';
import '../../policies/my_policies_screen.dart';
import '../data/overview_repository.dart';

/// The design's "This week" strip on phone Home: one column per working day, a dot for how the
/// day went and the clock-in under it. Late reads in copper; a day not yet reached is a ring.
class ThisWeekSection extends StatelessWidget {
  const ThisWeekSection({super.key, required this.future});

  final Future<MyWeek> future;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<MyWeek>(
      future: future,
      builder: (context, snapshot) {
        final week = snapshot.data;
        // Quietly absent while loading or on error: the clock above is what matters most.
        if (week == null || week.days.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            SectionHeader(
              'This week',
              trailing: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AttendanceScreen())),
                child: const Text('See month'),
              ),
            ),
            const SizedBox(height: 14),
            Row(children: [for (final day in week.days) Expanded(child: _DayColumn(day: day, isToday: day.date == week.today))]),
          ],
        );
      },
    );
  }
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({required this.day, required this.isToday});

  final WeekDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final late = day.state == 'LATE';
    final under = day.clockIn != null
        ? formatClock(day.clockIn)
        : switch (day.state) {
            'ON_LEAVE' => 'Leave',
            'HOLIDAY' => 'Holiday',
            'ABSENT' => 'Absent',
            _ => '',
          };
    return Semantics(
      label: '${day.label}: ${statusWord(day.state)}${day.clockIn != null ? ' at ${formatClock(day.clockIn)}' : ''}',
      excludeSemantics: true,
      child: Column(
        children: [
          Text(day.label, style: TextStyle(fontSize: 15, color: isToday ? c.ink : c.inkMuted, fontWeight: isToday ? FontWeight.w600 : FontWeight.w400)),
          const SizedBox(height: 10),
          _WeekDot(state: day.state),
          const SizedBox(height: 10),
          Text(under, style: tabular.copyWith(fontSize: 15, color: late ? c.attentionInk : c.ink)),
        ],
      ),
    );
  }
}

class _WeekDot extends StatelessWidget {
  const _WeekDot({required this.state});

  final String state;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final hollow = state == 'NOT_YET' || state == 'ABSENT';
    final colour = switch (state) {
      'LATE' => c.attention,
      'ON_LEAVE' || 'HOLIDAY' => c.away,
      'HALF_DAY' => c.waiting,
      _ => c.ok,
    };
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hollow ? null : colour,
        border: hollow ? Border.all(color: c.absentRing, width: 1.5) : null,
      ),
    );
  }
}

/// "For you": what HR is waiting on from this person, then news such as payday.
class ForYouSection extends StatelessWidget {
  const ForYouSection({super.key, required this.future});

  final Future<List<FeedItem>> future;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<FeedItem>>(
      future: future,
      builder: (context, snapshot) {
        final items = snapshot.data;
        if (items == null || items.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 32),
            const SectionHeader('For you'),
            for (final item in items)
              IlenyRow(
                title: item.title,
                subtitle: feedDetail(item),
                status: item.attention ? IlenyStatus.attention : IlenyStatus.ok,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _destination(item))),
              ),
          ],
        );
      },
    );
  }

  Widget _destination(FeedItem item) => switch (item.kind) {
        'QUERY_REPLY' => item.target == null ? const MyQueriesScreen() : MyQueryDetailScreen(caseId: item.target!),
        'POLICY_TO_ACCEPT' => const MyPoliciesScreen(),
        'NEXT_OF_KIN' => const ProfileScreen(),
        _ => const PayslipsScreen(),
      };
}

/// The second line of a feed row: "₦238,400 expected" for payday, else what the server sent.
String? feedDetail(FeedItem item) {
  if (item.kind == 'PAYDAY' && item.amount != null) return '${formatMoney(item.amount!)} expected';
  return item.detail;
}

/// Loads both Home sections for the signed-in employee.
({Future<MyWeek> week, Future<List<FeedItem>> feed}) loadHomeSections(BuildContext context) {
  final repository = context.read<OverviewRepository>();
  return (week: repository.week(), feed: repository.feed());
}
