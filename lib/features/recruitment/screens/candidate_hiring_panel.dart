import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/attachment_button.dart';
import '../../employees/data/employee_repository.dart';
import '../../employees/screens/employee_detail_screen.dart';
import '../data/recruitment_repository.dart';
import 'recruitment_forms.dart';
import 'recruitment_widgets.dart';

class CandidateHiringPanel extends StatelessWidget {
  const CandidateHiringPanel({
    super.key,
    required this.job,
    required this.id,
    required this.stage,
    required this.panel,
    required this.refresh,
  });
  final RecruitmentJson job;
  final String id;
  final String stage;
  final RecruitmentJson panel;
  final VoidCallback refresh;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    final canSchedule = panel.enabled('canSchedule');
    final canManage = panel.enabled('canManageOffer');
    final canApprove = panel.enabled('canApproveOffer');
    final interviews = panel.rows('interviews');
    final offers = panel.rows('offers');
    final current = offers.isEmpty ? null : offers.first;
    final status = current?.text('status') ?? '';
    final hasActiveOffer =
        current != null &&
        !['WITHDRAWN', 'DECLINED', 'EXPIRED'].contains(status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (canSchedule || interviews.isNotEmpty) ...[
          HiringPanel(
            title: 'Interviews',
            children: [
              if (interviews.isEmpty)
                const Text('No interview times have been offered.'),
              for (final interview in interviews)
                _interview(context, repository, interview, canSchedule),
              if (canSchedule)
                HiringAction('Offer interview time', () async {
                  if (await _interviewForm(context, repository) == true) {
                    refresh();
                  }
                }, primary: true),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (canManage || canApprove) ...[
          HiringPanel(
            title: 'Offers',
            children: [
              if (current == null)
                Text(
                  stage == 'INTERVIEW'
                      ? 'No offer has been drafted.'
                      : 'Move the candidate to Interview to draft an offer.',
                ),
              if (current != null) _OfferSummary(offer: current),
              if (canManage &&
                  !canApprove &&
                  !hasActiveOffer &&
                  (stage == 'INTERVIEW' ||
                      stage == 'OFFER' && status == 'EXPIRED'))
                HiringAction('Draft offer', () async {
                  if (await _offerForm(context, repository) == true) refresh();
                }, primary: true),
              if (current != null)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (canManage &&
                        !canApprove &&
                        ['DRAFT', 'RETURNED'].contains(status)) ...[
                      HiringAction('Edit offer', () async {
                        if (await _offerForm(
                              context,
                              repository,
                              offer: current,
                            ) ==
                            true) {
                          refresh();
                        }
                      }),
                      HiringAction('Request offer approval', () async {
                        await repository.offerAction(
                          job.id,
                          id,
                          current,
                          'submit',
                        );
                        refresh();
                      }, primary: true),
                    ],
                    if (canApprove && status == 'PENDING') ...[
                      HiringAction('Approve and send', () async {
                        if (!await confirmHiringAction(
                          context,
                          'Approve and send the offer?',
                          'The candidate will receive this version through their private application link.',
                          'Approve and send',
                        )) {
                          return;
                        }
                        await repository.offerAction(
                          job.id,
                          id,
                          current,
                          'review',
                          approved: true,
                        );
                        refresh();
                      }, primary: true),
                      HiringAction('Return offer', () async {
                        final note = await readHiringNote(
                          context,
                          'Return offer',
                          'Reason',
                        );
                        if (note == null) return;
                        await repository.offerAction(
                          job.id,
                          id,
                          current,
                          'review',
                          approved: false,
                          note: note,
                        );
                        refresh();
                      }),
                    ],
                    if (canManage &&
                        [
                          'DRAFT',
                          'RETURNED',
                          'PENDING',
                          'SENT',
                          'EXPIRED',
                        ].contains(status))
                      HiringAction('Withdraw offer', () async {
                        if (!await confirmHiringAction(
                          context,
                          'Withdraw the offer?',
                          'The candidate will no longer be able to respond to this offer.',
                          'Withdraw',
                        )) {
                          return;
                        }
                        await repository.offerAction(
                          job.id,
                          id,
                          current,
                          'withdraw',
                        );
                        refresh();
                      }),
                  ],
                ),
              if (offers.length > 1)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text('Previous offers'),
                  children: [
                    for (final offer in offers.skip(1))
                      _OfferSummary(offer: offer),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        if (panel.enabled('canConvert') &&
            (status == 'ACCEPTED' || panel.text('employeeId').isNotEmpty)) ...[
          _enrolment(context, repository),
          const SizedBox(height: 12),
        ],
        if (canManage)
          HiringPanel(
            title: 'Delivery support',
            children: [
              HiringAction('Retry failed notifications', () async {
                await repository.retryDelivery(job.id, id);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Failed messages and calendar updates were queued for retry.',
                      ),
                    ),
                  );
                }
                refresh();
              }),
            ],
          ),
      ],
    );
  }

  Widget _interview(
    BuildContext context,
    RecruitmentRepository repository,
    RecruitmentJson interview,
    bool canSchedule,
  ) {
    final status = interview.text('state');
    final starts = DateTime.tryParse(interview.text('startsAt'));
    final canCancel =
        canSchedule &&
        ['OPEN', 'BOOKED'].contains(status) &&
        (starts?.isAfter(DateTime.now()) ?? false);
    final calendarStatus = interview.text('calendarStatus');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(hiringDate(interview.text('startsAt'))),
          subtitle: Text(
            [
              interview.text('host'),
              interview.text('location'),
              if (calendarStatus.isNotEmpty && calendarStatus != 'ILENY')
                'Google Calendar ${hiringLabel(calendarStatus).toLowerCase()}',
            ].join('\n'),
          ),
          trailing: HiringStatus(status == 'OPEN' ? 'OFFERED' : status),
        ),
        if (status == 'BOOKED')
          AttachmentButton(
            label: 'Open calendar file',
            download: () => repository.calendar(job.id, id, interview.id),
          ),
        if (canCancel)
          HiringAction(
            status == 'BOOKED' ? 'Cancel interview' : 'Remove time option',
            () async {
              if (!await confirmHiringAction(
                context,
                'Remove this interview time?',
                'The candidate will no longer be able to use this time.',
                'Remove time',
              )) {
                return;
              }
              await repository.cancelInterview(job.id, id, interview.id);
              refresh();
            },
          ),
        const Divider(),
      ],
    );
  }

  Future<bool?> _interviewForm(
    BuildContext context,
    RecruitmentRepository repository,
  ) => openHiringForm(
    context,
    HiringFormScreen(
      title: 'Offer interview time',
      action: 'Send interview option',
      fields: [
        HiringField(
          'hostId',
          'Interviewer',
          type: HiringFieldType.choice,
          options: hiringDirectory(panel.rows('hosts')),
        ),
        const HiringField(
          'startsAt',
          'Starts (local time)',
          type: HiringFieldType.time,
        ),
        const HiringField(
          'endsAt',
          'Ends (local time)',
          type: HiringFieldType.time,
        ),
        const HiringField('location', 'Venue or video link', maxLength: 500),
      ],
      onSubmit: (values) => repository.addInterview(job.id, id, values),
    ),
  );

  Future<bool?> _offerForm(
    BuildContext context,
    RecruitmentRepository repository, {
    RecruitmentJson? offer,
  }) => openHiringForm(
    context,
    HiringFormScreen(
      title: offer == null ? 'Draft offer' : 'Edit offer',
      action: 'Save offer draft',
      values: {
        'currency': 'NGN',
        'payPeriod': 'MONTHLY',
        'version': 0,
        ...?offer,
      },
      fields: [
        const HiringField('currency', 'Currency', maxLength: 3),
        const HiringField(
          'amount',
          'Compensation amount',
          type: HiringFieldType.decimal,
          minimum: 0.01,
        ),
        HiringField(
          'payPeriod',
          'Pay period',
          type: HiringFieldType.choice,
          options: hiringChoices(['MONTHLY', 'ANNUAL', 'HOURLY']),
        ),
        const HiringField(
          'startDate',
          'Start date',
          type: HiringFieldType.date,
        ),
        const HiringField(
          'expiresAt',
          'Response deadline',
          type: HiringFieldType.time,
        ),
        const HiringField(
          'terms',
          'Offer terms',
          type: HiringFieldType.longText,
          maxLength: 8000,
        ),
      ],
      onSubmit: (values) => repository.saveOffer(job.id, id, {
        for (final key in [
          'amount',
          'payPeriod',
          'startDate',
          'expiresAt',
          'terms',
          'version',
        ])
          key: values[key],
        'currency': values.text('currency').toUpperCase(),
      }, offer: offer?.id),
    ),
  );

  Widget _enrolment(BuildContext context, RecruitmentRepository repository) {
    final employeeId = panel.text('employeeId');
    return HiringPanel(
      title: 'Employee enrolment',
      children: [
        if (employeeId.isNotEmpty) ...[
          const Text('Employee record created.'),
          HiringAction('View employee record', () async {
            final employee = await context.read<EmployeeRepository>().getById(
              employeeId,
            );
            if (context.mounted) {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => EmployeeDetailScreen(employee: employee),
                ),
              );
            }
          }),
        ] else if (!panel.enabled('enrolmentSubmitted'))
          const Text('Waiting for the candidate to submit their details.')
        else
          HiringAction('Review enrolment details', () async {
            final enrolment = await repository.enrolment(job.id, id);
            if (!context.mounted) return;
            final details = enrolment.object('details');
            if (details.isEmpty) {
              refresh();
              return;
            }
            if (await openHiringForm(
                  context,
                  HiringFormScreen(
                    title: 'Confirm hire',
                    action: 'Create employee record',
                    fields: const [
                      HiringField(
                        'probationDays',
                        'Probation days (optional)',
                        type: HiringFieldType.integer,
                        required: false,
                        minimum: 1,
                        maximum: 365,
                      ),
                    ],
                    info: HiringPanel(
                      title: 'Candidate details',
                      children: [
                        for (final (label, value) in [
                          ('Middle name', details.text('middleName')),
                          (
                            'Date of birth',
                            hiringDate(
                              details.text('dateOfBirth'),
                              time: false,
                            ),
                          ),
                          ('Gender', hiringLabel(details.text('gender'))),
                          (
                            'Marital status',
                            hiringLabel(details.text('maritalStatus')),
                          ),
                          ('Phone', details.text('phone')),
                          (
                            'Residential address',
                            [
                              details.text('address'),
                              details.text('city'),
                            ].where((v) => v.isNotEmpty).join(', '),
                          ),
                          (
                            'Origin',
                            [
                              details.text('localGovernment'),
                              details.text('state'),
                              details.text('country'),
                            ].join(', '),
                          ),
                        ])
                          if (value.isNotEmpty)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(label),
                              subtitle: Text(value),
                            ),
                      ],
                    ),
                    onSubmit: (values) => repository.hire(
                      job.id,
                      id,
                      enrolment.number('version'),
                      values['probationDays'] as int?,
                    ),
                  ),
                ) ==
                true) {
              refresh();
            }
          }, primary: true),
      ],
    );
  }
}

class _OfferSummary extends StatelessWidget {
  const _OfferSummary({required this.offer});
  final RecruitmentJson offer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Offer ${offer.number('sequence')}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            HiringStatus(offer.text('status')),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${NumberFormat.simpleCurrency(name: offer.text('currency')).format(offer['amount'])} · ${hiringLabel(offer.text('payPeriod'))}',
        ),
        Text('Starts ${hiringDate(offer.text('startDate'), time: false)}'),
        Text('Respond by ${hiringDate(offer.text('expiresAt'))}'),
        const SizedBox(height: 8),
        Text(offer.text('terms')),
        if (offer.text('reviewNote').isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('Approver’s note · ${offer.text('reviewNote')}'),
        ],
      ],
    ),
  );
}
