import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../auth/state/auth_state.dart';
import '../data/recruitment_repository.dart';
import 'candidate_screen.dart';
import 'recruitment_forms.dart';
import 'recruitment_funnel_screen.dart';
import 'recruitment_postings_screen.dart';
import 'recruitment_widgets.dart';

class RecruitmentScreen extends StatefulWidget {
  const RecruitmentScreen({super.key, required this.access});
  final RecruitmentAccess access;

  @override
  State<RecruitmentScreen> createState() => _RecruitmentScreenState();
}

class _RecruitmentScreenState extends State<RecruitmentScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recruitment'),
        actions: [
          if (widget.access.manage)
            IconButton(
              tooltip: 'Recruitment funnel',
              icon: const Icon(Icons.bar_chart_rounded),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RecruitmentFunnelScreen(),
                ),
              ),
            ),
        ],
      ),
      body: HiringLoad<List<RecruitmentJson>>(
        key: ValueKey(_page),
        load: () => repository.requisitions(_page),
        children: (context, jobs, refresh) => [
          if (widget.access.manage)
            Align(
              alignment: Alignment.centerRight,
              child: HiringAction('New requisition', () async {
                if (await _editRequisition(context, repository) == true) {
                  refresh();
                }
              }, primary: true),
            ),
          if (jobs.isEmpty)
            const HiringPanel(
              children: [Text('There are no requisitions on this page.')],
            ),
          for (final job in jobs)
            Card(
              child: ListTile(
                title: Text(job.text('title')),
                subtitle: Text(
                  '${hiringLabel(job.text('approvalState'))} · ${job.number('applicationCount')} applications',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          RequisitionScreen(id: job.id, access: widget.access),
                    ),
                  );
                  if (mounted) refresh();
                },
              ),
            ),
          HiringPager(
            page: _page,
            results: jobs.length,
            change: (value) => setState(() => _page = value),
          ),
        ],
      ),
    );
  }
}

class RequisitionScreen extends StatelessWidget {
  const RequisitionScreen({super.key, required this.id, required this.access});
  final String id;
  final RecruitmentAccess access;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    final user = context.watch<AuthState>().currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Requisition')),
      body: HiringLoad<RecruitmentJson>(
        load: () => repository.requisition(id),
        children: (context, job, refresh) {
          final manage = job.enabled('canManage');
          final state = job.text('approvalState');
          final canSeeApplications =
              manage ||
              job
                  .rows('team')
                  .any((member) => member.text('userId') == user?.id);
          return [
            HiringPanel(
              children: [
                Text(
                  job.text('title'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 8),
                HiringStatus(state),
                const SizedBox(height: 10),
                Text(
                  '${hiringLabel(job.text('employmentType'))} · ${job.number('headcount')} vacancies',
                ),
                if (job.text('description').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(job.text('description')),
                ],
                if (job.text('approvalNote').isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Approver’s note\n${job.text('approvalNote')}'),
                ],
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (manage)
                      HiringAction('Edit requisition', () async {
                        if (await _editRequisition(
                              context,
                              repository,
                              job: job,
                            ) ==
                            true) {
                          refresh();
                        }
                      }),
                    if (manage && (state == 'DRAFT' || state == 'RETURNED'))
                      HiringAction('Request approval', () async {
                        await repository.reviewRequisition(
                          id,
                          job.number('version'),
                        );
                        refresh();
                      }, primary: true),
                    if (job.enabled('canApprove') && state == 'PENDING') ...[
                      HiringAction('Approve requisition', () async {
                        await repository.reviewRequisition(
                          id,
                          job.number('version'),
                          approved: true,
                        );
                        refresh();
                      }, primary: true),
                      HiringAction('Return for changes', () async {
                        final note = await readHiringNote(
                          context,
                          'Return requisition',
                          'Reason',
                        );
                        if (note == null) return;
                        await repository.reviewRequisition(
                          id,
                          job.number('version'),
                          approved: false,
                          note: note,
                        );
                        refresh();
                      }),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              child: ListTile(
                leading: const Icon(Icons.campaign_outlined),
                title: const Text('Job postings'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        RecruitmentPostingsScreen(job: job, access: access),
                  ),
                ),
              ),
            ),
            if (canSeeApplications)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Applications'),
                  subtitle: Text(
                    '${job.number('applicationCount')} applicants',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => _ApplicationsScreen(job: job),
                      ),
                    );
                    refresh();
                  },
                ),
              ),
            if (manage)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.bar_chart),
                  title: const Text('Requisition funnel'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RecruitmentFunnelScreen(job: id),
                    ),
                  ),
                ),
              ),
          ];
        },
      ),
    );
  }
}

Future<bool?> _editRequisition(
  BuildContext context,
  RecruitmentRepository repository, {
  RecruitmentJson? job,
}) async {
  final actor = context.read<AuthState>().currentUser?.id;
  final directory = await repository.directory();
  if (!context.mounted) return null;
  const defaultCriteria = [
    'Role experience',
    'Relevant skills',
    'Evidence from the interview',
  ];
  return openHiringForm(
    context,
    HiringFormScreen(
      title: job == null ? 'New requisition' : 'Edit requisition',
      action: 'Save requisition',
      values: {
        'headcount': 1,
        'employmentType': 'FULL_TIME',
        'stageTemplate': 'STANDARD',
        'version': 0,
        'team': <RecruitmentJson>[],
        ...?job,
        'criteria': (job?.strings('criteria') ?? defaultCriteria).join('\n'),
      },
      fields: [
        const HiringField('title', 'Role title', maxLength: 200),
        const HiringField(
          'description',
          'Business reason (optional)',
          type: HiringFieldType.longText,
          required: false,
          maxLength: 4000,
        ),
        HiringField(
          'branchId',
          'Branch',
          type: HiringFieldType.choice,
          options: hiringDirectory(directory.rows('branches')),
        ),
        HiringField(
          'departmentId',
          'Department',
          type: HiringFieldType.choice,
          options: hiringDirectory(directory.rows('departments')),
          required: false,
        ),
        HiringField(
          'positionId',
          'Position',
          type: HiringFieldType.choice,
          options: hiringDirectory(directory.rows('positions')),
          required: false,
        ),
        HiringField(
          'employmentType',
          'Employment type',
          type: HiringFieldType.choice,
          options: hiringChoices([
            'FULL_TIME',
            'PART_TIME',
            'CONTRACT',
            'INTERN',
          ]),
        ),
        const HiringField(
          'headcount',
          'Vacancies',
          type: HiringFieldType.integer,
          minimum: 1,
          maximum: 500,
        ),
        HiringField(
          'approverId',
          'Approver',
          type: HiringFieldType.choice,
          options: hiringDirectory(
            directory.rows('approvers'),
            exclude: job?.text('approverId') == actor ? null : actor,
          ),
        ),
        const HiringField(
          'stageTemplate',
          'Pipeline',
          type: HiringFieldType.choice,
          options: {
            'STANDARD': 'Standard with a review stage',
            'QUICK': 'Quick shortlist',
          },
        ),
        const HiringField(
          'criteria',
          'Scorecard criteria (one per line)',
          type: HiringFieldType.longText,
          maxLength: 1208,
        ),
      ],
      extra: (values) => _HiringTeamEditor(
        options: hiringDirectory(directory.rows('users')),
        existing: values.rows('team'),
        change: (team) => values['team'] = team,
      ),
      onSubmit: (values) {
        final criteria = values
            .text('criteria')
            .split('\n')
            .map((value) => value.trim())
            .where((value) => value.isNotEmpty)
            .toList();
        return repository.saveRequisition({
          for (final key in [
            'title',
            'description',
            'branchId',
            'departmentId',
            'positionId',
            'employmentType',
            'headcount',
            'approverId',
            'stageTemplate',
            'team',
            'version',
          ])
            key: values[key],
          'criteria': criteria,
        }, id: job?.id);
      },
    ),
  );
}

class _HiringTeamEditor extends StatefulWidget {
  const _HiringTeamEditor({
    required this.options,
    required this.existing,
    required this.change,
  });
  final Map<String, String> options;
  final List<RecruitmentJson> existing;
  final ValueChanged<List<RecruitmentJson>> change;

  @override
  State<_HiringTeamEditor> createState() => _HiringTeamEditorState();
}

class _HiringTeamEditorState extends State<_HiringTeamEditor> {
  late final _team = {
    for (final member in widget.existing)
      member.text('userId'): member.text('responsibility'),
  };

  void _edit(String user, String responsibility) {
    setState(() {
      if (responsibility.isEmpty) {
        _team.remove(user);
      } else {
        _team[user] = responsibility;
      }
    });
    widget.change([
      for (final entry in _team.entries)
        {'userId': entry.key, 'responsibility': entry.value},
    ]);
  }

  @override
  Widget build(BuildContext context) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text('Hiring team (${_team.length})'),
    children: [
      for (final entry in widget.options.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InputDecorator(
            decoration: InputDecoration(labelText: entry.value),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isDense: true,
                isExpanded: true,
                value: _team[entry.key] ?? '',
                items: const [
                  DropdownMenuItem(value: '', child: Text('Unassigned')),
                  DropdownMenuItem(
                    value: 'HIRING_MANAGER',
                    child: Text('Hiring manager'),
                  ),
                  DropdownMenuItem(
                    value: 'INTERVIEWER',
                    child: Text('Interviewer'),
                  ),
                ],
                onChanged: _team.length < 20 || _team.containsKey(entry.key)
                    ? (value) => _edit(entry.key, value ?? '')
                    : null,
              ),
            ),
          ),
        ),
    ],
  );
}

class _ApplicationsScreen extends StatefulWidget {
  const _ApplicationsScreen({required this.job});
  final RecruitmentJson job;

  @override
  State<_ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<_ApplicationsScreen> {
  String _stage = '';
  String _source = '';
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    final job = widget.job;
    final stages = recruitmentStages
        .where(
          (stage) => stage != 'REVIEW' || job.text('stageTemplate') != 'QUICK',
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Applications')),
      body: HiringLoad<List<RecruitmentJson>>(
        key: ValueKey('$_page:$_stage:$_source'),
        load: () => repository.applications(
          job.id,
          _page,
          stage: _stage.isEmpty ? null : _stage,
          source: _source.isEmpty ? null : _source,
        ),
        initial: [
          Text(
            job.text('title'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _stage,
                  decoration: const InputDecoration(labelText: 'Stage'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('All stages'),
                    ),
                    ...hiringOptions(stages),
                  ],
                  onChanged: (value) => setState(() {
                    _stage = value ?? '';
                    _page = 0;
                  }),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _source,
                  decoration: const InputDecoration(labelText: 'Source'),
                  items: [
                    const DropdownMenuItem(
                      value: '',
                      child: Text('All sources'),
                    ),
                    ...hiringOptions(recruitmentSources),
                  ],
                  onChanged: (value) => setState(() {
                    _source = value ?? '';
                    _page = 0;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        children: (context, applications, refresh) => [
          if (applications.isEmpty)
            const HiringPanel(
              children: [Text('There are no applications for these filters.')],
            ),
          for (final application in applications)
            Card(
              child: ListTile(
                title: Text(hiringName(application.object('contact'))),
                subtitle: Text(
                  '${hiringLabel(application.text('stage'))} · ${hiringLabel(application.text('source'))}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CandidateScreen(
                        job: job,
                        applicationId: application.id,
                      ),
                    ),
                  );
                  if (mounted) refresh();
                },
              ),
            ),
          HiringPager(
            page: _page,
            results: applications.length,
            change: (value) => setState(() => _page = value),
          ),
        ],
      ),
    );
  }
}
