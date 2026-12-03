import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/network/api_exception.dart';
import '../data/recruitment_repository.dart';

const recruitmentStages = [
  'APPLIED',
  'REVIEW',
  'SHORTLISTED',
  'INTERVIEW',
  'OFFER',
  'HIRED',
  'REJECTED',
  'WITHDRAWN',
];
const recruitmentSources = [
  'DIRECT',
  'REFERRAL',
  'WHATSAPP',
  'LINKEDIN',
  'EMAIL',
  'INTERNAL',
];

String hiringLabel(String value) => switch (value) {
  'PENDING' => 'Awaiting approval',
  'REVIEW' => 'In review',
  'LIVE' => 'Live',
  'PAUSED' => 'Paused',
  'LINKEDIN' => 'LinkedIn',
  'WHATSAPP' => 'WhatsApp',
  '' => '',
  _ =>
    value
        .toLowerCase()
        .replaceAll('_', ' ')
        .replaceFirst(value[0].toLowerCase(), value[0]),
};

String hiringDate(String value, {bool time = true}) {
  final date = DateTime.tryParse(value)?.toLocal();
  if (date == null) return '—';
  return (time ? DateFormat.yMMMd().add_jm() : DateFormat.yMMMd()).format(date);
}

String hiringError(Object error) => error is ApiException
    ? error.message
    : 'This request could not be completed. Try again.';

Future<bool> confirmHiringAction(
  BuildContext context,
  String title,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<DateTime?> pickHiringDate(
  BuildContext context, {
  DateTime? current,
  bool time = true,
}) async {
  final now = DateTime.now();
  final min = DateUtils.dateOnly(now);
  final max = DateTime(now.year + 2);
  final initial =
      current != null && !current.isBefore(min) && !current.isAfter(max)
      ? current
      : now;
  final day = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: min,
    lastDate: max,
  );
  if (day == null || !context.mounted || !time) return day;
  final clock = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (clock == null) return null;
  return DateTime(day.year, day.month, day.day, clock.hour, clock.minute);
}

class HiringPanel extends StatelessWidget {
  const HiringPanel({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
          ],
          ...children,
        ],
      ),
    ),
  );
}

class HiringStatus extends StatelessWidget {
  const HiringStatus(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final positive = [
      'LIVE',
      'APPROVED',
      'SHORTLISTED',
      'HIRED',
      'ACCEPTED',
      'BOOKED',
    ].contains(status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: positive
            ? colors.primaryContainer
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          hiringLabel(status),
          style: TextStyle(
            color: positive
                ? colors.onPrimaryContainer
                : colors.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class HiringLoad<T> extends StatefulWidget {
  const HiringLoad({
    super.key,
    required this.load,
    required this.children,
    this.initial = const [],
  });
  final Future<T> Function() load;
  final List<Widget> Function(
    BuildContext context,
    T data,
    VoidCallback refresh,
  )
  children;
  final List<Widget> initial;

  @override
  State<HiringLoad<T>> createState() => _HiringLoadState<T>();
}

class _HiringLoadState<T> extends State<HiringLoad<T>> {
  late Future<T> _future = widget.load();

  Future<void> refresh() async {
    if (!mounted) return;
    final next = widget.load();
    setState(() {
      _future = next;
    });
    // FutureBuilder owns the error state. This future only drives pull-to-refresh.
    try {
      await next;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) => RefreshIndicator(
      onRefresh: refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          ...widget.initial,
          if (snapshot.connectionState == ConnectionState.waiting)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: CircularProgressIndicator(semanticsLabel: 'Loading'),
              ),
            )
          else if (snapshot.hasError)
            HiringPanel(
              children: [
                Text(hiringError(snapshot.error!)),
                TextButton(onPressed: refresh, child: const Text('Retry')),
              ],
            )
          else
            ...widget.children(context, snapshot.requireData, refresh),
        ],
      ),
    ),
  );
}

class HiringAction extends StatefulWidget {
  const HiringAction(this.label, this.run, {super.key, this.primary = false});
  final String label;
  final Future<void> Function() run;
  final bool primary;

  @override
  State<HiringAction> createState() => _HiringActionState();
}

class _HiringActionState extends State<HiringAction> {
  bool _busy = false;

  Future<void> _perform() async {
    setState(() => _busy = true);
    try {
      await widget.run();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(hiringError(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = Text(_busy ? 'Working…' : widget.label);
    return widget.primary
        ? FilledButton(onPressed: _busy ? null : _perform, child: label)
        : OutlinedButton(onPressed: _busy ? null : _perform, child: label);
  }
}

List<DropdownMenuItem<String>> hiringOptions(List<String> values) => [
  for (final value in values)
    DropdownMenuItem(value: value, child: Text(hiringLabel(value))),
];

String? hiringRequired(String? value) =>
    value == null || value.trim().isEmpty ? 'Enter a value.' : null;

String hiringName(RecruitmentJson contact) => [
  contact.text('firstName'),
  contact.text('lastName'),
].where((part) => part.isNotEmpty).join(' ');

class HiringPager extends StatelessWidget {
  const HiringPager({
    super.key,
    required this.page,
    required this.results,
    required this.change,
  });
  final int page;
  final int results;
  final ValueChanged<int> change;

  @override
  Widget build(BuildContext context) {
    if (page == 0 && results < RecruitmentRepository.pageSize) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton(
          onPressed: page == 0 ? null : () => change(page - 1),
          child: const Text('Previous'),
        ),
        Text('Page ${page + 1}'),
        TextButton(
          onPressed: results < RecruitmentRepository.pageSize
              ? null
              : () => change(page + 1),
          child: const Text('Next'),
        ),
      ],
    );
  }
}
