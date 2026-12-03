import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../data/recruitment_repository.dart';
import 'recruitment_widgets.dart';

class RecruitmentFunnelScreen extends StatefulWidget {
  const RecruitmentFunnelScreen({super.key, this.job});
  final String? job;

  @override
  State<RecruitmentFunnelScreen> createState() =>
      _RecruitmentFunnelScreenState();
}

class _RecruitmentFunnelScreenState extends State<RecruitmentFunnelScreen> {
  int _days = 90;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.job == null ? 'Recruitment funnel' : 'Requisition funnel',
        ),
      ),
      body: HiringLoad<(RecruitmentJson, RecruitmentJson)>(
        key: ValueKey(_days),
        load: () => (
          repository.funnel(_days, job: widget.job),
          widget.job == null
              ? repository.support()
              : Future<RecruitmentJson>.value(const {}),
        ).wait,
        initial: [
          DropdownButtonFormField<int>(
            initialValue: _days,
            decoration: const InputDecoration(labelText: 'Applied within'),
            items: [
              for (final days in [30, 90, 365])
                DropdownMenuItem(value: days, child: Text('$days days')),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _days = value);
            },
          ),
          const SizedBox(height: 14),
        ],
        children: (context, data, _) {
          final (report, support) = data;
          final total = report.number('applications');
          final decisions = report.number('decidedOffers');
          return [
            HiringPanel(
              title: 'Applications and hires',
              children: [
                _number('Applications', '$total'),
                _number('Shortlisted', '${report.number('shortlisted')}'),
                _number('Hired', '${report.number('hired')}'),
                _number(
                  'Offers accepted',
                  decisions == 0
                      ? '—'
                      : '${report.number('accepted')} of $decisions',
                ),
              ],
            ),
            const SizedBox(height: 12),
            HiringPanel(
              title: 'Applications by stage',
              children: [
                if (total == 0) const Text('No applications in this period.'),
                for (final stage in report.rows('stages')) ...[
                  _number(
                    hiringLabel(stage.text('label')),
                    '${stage.number('count')}',
                  ),
                  LinearProgressIndicator(
                    value: total == 0
                        ? 0
                        : (stage.number('count') / total)
                              .clamp(0.0, 1.0)
                              .toDouble(),
                    borderRadius: BorderRadius.circular(8),
                    semanticsLabel: hiringLabel(stage.text('label')),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
            const SizedBox(height: 12),
            HiringPanel(
              title: 'Time in the workflow',
              children: [
                _number(
                  'Median time to first review',
                  _hours(report['medianFirstReviewHours']),
                ),
                _number(
                  'Median age of current stages',
                  _hours(report['medianStageAgeHours']),
                ),
                _number(
                  'Median offer acceptance to enrolment',
                  _hours(report['medianHireHandoffHours']),
                ),
              ],
            ),
            if (report.rows('sources').isNotEmpty) ...[
              const SizedBox(height: 12),
              HiringPanel(
                title: 'Results by source',
                children: [
                  for (final source in report.rows('sources'))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(hiringLabel(source.text('source'))),
                      subtitle: Text(
                        '${source.number('applications')} applied · ${source.number('shortlisted')} shortlisted · ${source.number('hired')} hired',
                      ),
                    ),
                ],
              ),
            ],
            if (support.isNotEmpty) ...[
              const SizedBox(height: 12),
              HiringPanel(
                title: 'Items to review',
                children: [
                  for (final (field, label) in const [
                    ('offersAwaitingApproval', 'Offers awaiting approval'),
                    ('enrolmentsAwaitingHr', 'Enrolments awaiting HR'),
                    ('queuedMessages', 'Queued messages'),
                    ('failedReceipts', 'Failed receipts'),
                    ('failedMessages', 'Failed messages'),
                    ('failedCalendars', 'Failed calendar updates'),
                  ])
                    _number(label, '${support.number(field)}'),
                ],
              ),
            ],
          ];
        },
      ),
    );
  }

  String _hours(Object? value) =>
      value is num ? '${NumberFormat('0.#').format(value)} h' : '—';

  Widget _number(String name, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Expanded(child: Text(name)),
        const SizedBox(width: 10),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
