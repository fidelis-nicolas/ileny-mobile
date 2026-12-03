import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/attachment_button.dart';
import '../../auth/state/auth_state.dart';
import '../data/recruitment_repository.dart';
import 'candidate_hiring_panel.dart';
import 'recruitment_forms.dart';
import 'recruitment_widgets.dart';

class CandidateScreen extends StatelessWidget {
  const CandidateScreen({
    super.key,
    required this.job,
    required this.applicationId,
  });
  final RecruitmentJson job;
  final String applicationId;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    final privacy = context.watch<AuthState>().hasAnyPermission([
      'recruitment:privacy',
    ]);
    return Scaffold(
      appBar: AppBar(title: const Text('Application')),
      body: HiringLoad<(RecruitmentJson, RecruitmentJson)>(
        load: () => (
          repository.application(job.id, applicationId),
          repository.hiring(job.id, applicationId),
        ).wait,
        children: (context, data, refresh) {
          final (detail, hiring) = data;
          final application = detail.object('application');
          final contact = application.object('contact');
          final stage = application.text('stage');
          final answerRows = detail.rows('answers');
          return [
            HiringPanel(
              children: [
                Text(
                  hiringName(contact),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                HiringStatus(stage),
                const SizedBox(height: 8),
                Text(
                  '${hiringLabel(application.text('source'))} · ${hiringDate(application.text('appliedAt'))}',
                ),
                if (contact.text('email').isNotEmpty)
                  SelectableText(contact.text('email')),
                if (contact.text('phone').isNotEmpty)
                  SelectableText(contact.text('phone')),
                const SizedBox(height: 8),
                Text(
                  'Application receipt: ${hiringLabel(application.text('receiptStatus'))}',
                ),
                if (application.text('receiptStatus') == 'FAILED' &&
                    job.enabled('canManage'))
                  HiringAction('Retry receipt', () async {
                    await repository.retryReceipt(job.id, applicationId);
                    refresh();
                  }),
                if (application.enabled('hasCv'))
                  AttachmentButton(
                    label: 'Open PDF CV',
                    download: () => repository.cv(job.id, applicationId),
                  ),
                if (detail.enabled('canMove') &&
                    const [
                      'APPLIED',
                      'REVIEW',
                      'SHORTLISTED',
                      'INTERVIEW',
                    ].contains(stage))
                  HiringAction('Move candidate', () async {
                    if (await _move(context, repository, application) == true) {
                      refresh();
                    }
                  }, primary: true),
              ],
            ),
            if (answerRows.isNotEmpty) ...[
              const SizedBox(height: 12),
              HiringPanel(
                title: 'Screening answers',
                children: [
                  for (final answer in answerRows)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(answer.text('prompt')),
                      subtitle: Text(answer.text('answer')),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _scorecard(context, repository, detail, stage, refresh),
            const SizedBox(height: 12),
            CandidateHiringPanel(
              job: job,
              id: applicationId,
              stage: stage,
              panel: hiring,
              refresh: refresh,
            ),
            const SizedBox(height: 12),
            HiringPanel(
              title: 'Stage history',
              children: [
                for (final event in detail.rows('history').reversed)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history),
                    title: Text(
                      [
                        if (event.text('fromStage').isNotEmpty)
                          hiringLabel(event.text('fromStage')),
                        hiringLabel(event.text('toStage')),
                      ].join(' → '),
                    ),
                    subtitle: Text(
                      [
                        hiringDate(event.text('changedAt')),
                        if (event.text('reason').isNotEmpty)
                          event.text('reason'),
                      ].join('\n'),
                    ),
                  ),
              ],
            ),
            if (privacy) ...[
              const SizedBox(height: 12),
              HiringPanel(
                title: 'Candidate privacy',
                children: [
                  AttachmentButton(
                    label: 'Export application record',
                    download: () => repository.exportApplication(applicationId),
                  ),
                  const SizedBox(height: 8),
                  HiringAction('Delete application', () async {
                    if (!await confirmHiringAction(
                      context,
                      'Delete application?',
                      'The application, CV and hiring history will be removed.',
                      'Delete application',
                    )) {
                      return;
                    }
                    await repository.eraseApplication(applicationId);
                    if (context.mounted) Navigator.of(context).pop(true);
                  }),
                ],
              ),
            ],
          ];
        },
      ),
    );
  }

  Future<bool?> _move(
    BuildContext context,
    RecruitmentRepository repository,
    RecruitmentJson application,
  ) {
    final workflow = [
      'APPLIED',
      if (job.text('stageTemplate') != 'QUICK') 'REVIEW',
      'SHORTLISTED',
      'INTERVIEW',
    ];
    final position = workflow.indexOf(application.text('stage'));
    final options = [
      if (position + 1 < workflow.length) workflow[position + 1],
      if (position > 0) workflow[position - 1],
      'REJECTED',
    ];
    return openHiringForm(
      context,
      HiringFormScreen(
        title: 'Move candidate',
        fields: [
          HiringField(
            'stage',
            'Next stage',
            type: HiringFieldType.choice,
            options: hiringChoices(options),
          ),
          const HiringField(
            'reason',
            'Reason (required for rejection)',
            required: false,
            type: HiringFieldType.longText,
            maxLength: 1000,
          ),
        ],
        values: {'stage': options.first},
        action: 'Save decision',
        onSubmit: (values) => repository.move(
          job.id,
          application,
          values.text('stage'),
          values['reason'] as String?,
        ),
      ),
    );
  }

  Widget _scorecard(
    BuildContext context,
    RecruitmentRepository repository,
    RecruitmentJson detail,
    String stage,
    VoidCallback refresh,
  ) {
    final criteria = job.strings('criteria');
    final scorecards = detail.rows('scorecards');
    final canScore =
        detail.enabled('canScore') &&
        const ['SHORTLISTED', 'INTERVIEW'].contains(stage);
    return HiringPanel(
      title: 'Interview kit and scorecards',
      children: [
        if (scorecards.isEmpty)
          for (final criterion in criteria)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(criterion),
            ),
        if (canScore)
          HiringAction('Submit scorecard', () async {
            if (await openHiringForm(
                  context,
                  HiringFormScreen(
                    title: 'Interview scorecard',
                    action: 'Submit scorecard',
                    info: const Text(
                      'Your independent scorecard is recorded before you can see other reviews.',
                    ),
                    fields: [
                      for (var i = 0; i < criteria.length; i++) ...[
                        HiringField(
                          'rating$i',
                          criteria[i],
                          type: HiringFieldType.choice,
                          options: {
                            for (var score = 1; score <= 5; score++)
                              '$score': '$score / 5',
                          },
                        ),
                        HiringField(
                          'evidence$i',
                          'Evidence for ${criteria[i]}',
                          type: HiringFieldType.longText,
                          maxLength: 1000,
                        ),
                      ],
                    ],
                    onSubmit: (values) =>
                        repository.score(job.id, applicationId, [
                          for (var i = 0; i < criteria.length; i++)
                            {
                              'criterion': criteria[i],
                              'rating': int.parse(values.text('rating$i')),
                              'evidence': values.text('evidence$i'),
                            },
                        ]),
                  ),
                ) ==
                true) {
              refresh();
            }
          }, primary: true),
        for (final scorecard in scorecards)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(scorecard.text('reviewer')),
            subtitle: Text(hiringDate(scorecard.text('submittedAt'))),
            children: [
              for (final score in scorecard.rows('scores'))
                ListTile(
                  title: Text(
                    '${score.text('criterion')} · ${score.number('rating')}/5',
                  ),
                  subtitle: Text(score.text('evidence')),
                ),
            ],
          ),
      ],
    );
  }
}
