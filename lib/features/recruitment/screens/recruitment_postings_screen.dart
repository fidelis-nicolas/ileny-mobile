import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/recruitment_repository.dart';
import 'recruitment_forms.dart';
import 'recruitment_widgets.dart';

class RecruitmentPostingsScreen extends StatelessWidget {
  const RecruitmentPostingsScreen({
    super.key,
    required this.job,
    required this.access,
  });
  final RecruitmentJson job;
  final RecruitmentAccess access;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    final manage = job.enabled('canManage');
    return Scaffold(
      appBar: AppBar(title: const Text('Job postings')),
      body: HiringLoad<List<RecruitmentJson>>(
        load: () => repository.postings(job.id),
        children: (context, postings, refresh) => [
          Text(
            job.text('title'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (manage)
            Align(
              alignment: Alignment.centerRight,
              child: HiringAction('New posting', () async {
                if (await _edit(context, repository) == true) refresh();
              }, primary: true),
            ),
          if (postings.isEmpty)
            const HiringPanel(
              children: [
                Text('No postings have been created for this requisition.'),
              ],
            ),
          for (final posting in postings)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: HiringPanel(
                title: posting.text('title'),
                children: [
                  HiringStatus(posting.text('status')),
                  const SizedBox(height: 8),
                  Text(
                    '${hiringLabel(posting.text('visibility'))} · ${posting.text('city')}, ${posting.text('region')}',
                  ),
                  Text('Closes ${hiringDate(posting.text('closeAt'))}'),
                  if (posting.text('publishAt').isNotEmpty)
                    Text('Opens ${hiringDate(posting.text('publishAt'))}'),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: const Text('Preview posting'),
                    children: [
                      Text(posting.text('description')),
                      for (final question in posting.rows('questions'))
                        ListTile(
                          title: Text(question.text('prompt')),
                          subtitle: Text(
                            question.enabled('required')
                                ? 'Required'
                                : 'Optional',
                          ),
                        ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (posting.text('visibility') == 'PUBLIC' &&
                          posting.text('status') == 'LIVE')
                        HiringAction('View live job', () async {
                          if (!await launchUrl(
                            access.postingUrl(posting),
                            mode: LaunchMode.externalApplication,
                          )) {
                            throw StateError('Could not open the job posting.');
                          }
                        }),
                      if (posting.text('visibility') == 'PUBLIC' &&
                          [
                            'LIVE',
                            'SCHEDULED',
                          ].contains(posting.text('status')))
                        HiringAction(
                          'Copy tracked link',
                          () => _copyLink(context, posting),
                        ),
                      if (manage && posting.text('status') == 'DRAFT') ...[
                        HiringAction('Edit draft', () async {
                          if (await _edit(
                                context,
                                repository,
                                posting: posting,
                              ) ==
                              true) {
                            refresh();
                          }
                        }),
                        if (job.text('approvalState') == 'APPROVED') ...[
                          HiringAction('Publish now', () async {
                            if (!await confirmHiringAction(
                              context,
                              'Publish posting?',
                              'Applications will open immediately.',
                              'Publish',
                            )) {
                              return;
                            }
                            await repository.setPostingStatus(job.id, posting);
                            refresh();
                          }, primary: true),
                          HiringAction('Schedule', () async {
                            final when = await pickHiringDate(context);
                            if (when == null) return;
                            await repository.setPostingStatus(
                              job.id,
                              posting,
                              publishAt: when,
                            );
                            refresh();
                          }),
                        ],
                      ],
                      if (manage &&
                          [
                            'LIVE',
                            'SCHEDULED',
                            'PAUSED',
                          ].contains(posting.text('status')))
                        HiringAction('Close posting', () async {
                          if (!await confirmHiringAction(
                            context,
                            'Close posting?',
                            'The posting will stop accepting new applications.',
                            'Close posting',
                          )) {
                            return;
                          }
                          await repository.setPostingStatus(
                            job.id,
                            posting,
                            close: true,
                          );
                          refresh();
                        }),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _copyLink(BuildContext context, RecruitmentJson posting) async {
    final source = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Track applications from')),
            for (final source in recruitmentSources.where(
              (source) => source != 'INTERNAL',
            ))
              ListTile(
                title: Text(hiringLabel(source)),
                onTap: () => Navigator.pop(context, source),
              ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;
    final url = access.postingUrl(
      posting,
      source: source == 'DIRECT' ? null : source.toLowerCase(),
    );
    await Clipboard.setData(ClipboardData(text: url.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Application link copied.')));
    }
  }

  Future<bool?> _edit(
    BuildContext context,
    RecruitmentRepository repository, {
    RecruitmentJson? posting,
  }) => openHiringForm(
    context,
    HiringFormScreen(
      title: posting == null ? 'New job posting' : 'Edit job posting',
      action: 'Save draft',
      values: {
        'title': job.text('title'),
        'visibility': 'PUBLIC',
        'country': 'NG',
        'cvPolicy': access.cvEnabled ? 'OPTIONAL' : 'NONE',
        'questions': <RecruitmentJson>[],
        'version': 0,
        ...?posting,
      },
      fields: [
        const HiringField('title', 'Posting title', maxLength: 200),
        const HiringField(
          'description',
          'Job description',
          type: HiringFieldType.longText,
          maxLength: 12000,
        ),
        const HiringField('city', 'City', maxLength: 100),
        const HiringField('region', 'State or region', maxLength: 100),
        const HiringField(
          'country',
          'Country code (for example, NG)',
          maxLength: 2,
        ),
        const HiringField(
          'visibility',
          'Audience',
          type: HiringFieldType.choice,
          options: {
            'PUBLIC': 'Public careers site',
            'INTERNAL': 'Employees only',
          },
        ),
        HiringField(
          'cvPolicy',
          'CV upload',
          type: HiringFieldType.choice,
          options: {
            'NONE': 'Off',
            if (access.cvEnabled || posting?.text('cvPolicy') == 'OPTIONAL')
              'OPTIONAL': 'Optional PDF',
            if (access.cvEnabled || posting?.text('cvPolicy') == 'REQUIRED')
              'REQUIRED': 'Required PDF',
          },
        ),
        const HiringField(
          'closeAt',
          'Closing date and time',
          type: HiringFieldType.time,
        ),
      ],
      extra: (values) => _QuestionEditor(
        questions: values.rows('questions'),
        change: (questions) => values['questions'] = questions,
      ),
      onSubmit: (values) => repository.savePosting(job.id, {
        for (final key in [
          'title',
          'description',
          'city',
          'region',
          'visibility',
          'cvPolicy',
          'closeAt',
          'version',
        ])
          key: values[key],
        'country': values.text('country').toUpperCase(),
        'questions': [
          for (final question in values.rows('questions'))
            {
              'prompt': question.text('prompt').trim(),
              'required': question.enabled('required'),
            },
        ],
      }, id: posting?.id),
    ),
  );
}

class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({required this.questions, required this.change});
  final List<RecruitmentJson> questions;
  final ValueChanged<List<RecruitmentJson>> change;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

class _QuestionEditorState extends State<_QuestionEditor> {
  late final _questions = widget.questions.map(RecruitmentJson.of).toList();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Screening questions',
        style: Theme.of(context).textTheme.titleMedium,
      ),
      for (final question in _questions)
        Padding(
          key: ObjectKey(question),
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              TextFormField(
                initialValue: question.text('prompt'),
                decoration: const InputDecoration(labelText: 'Question'),
                maxLength: 180,
                validator: hiringRequired,
                onChanged: (value) {
                  question['prompt'] = value;
                  widget.change(_questions);
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: CheckboxListTile(
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text('Required'),
                      contentPadding: EdgeInsets.zero,
                      value: question.enabled('required'),
                      onChanged: (value) {
                        setState(() => question['required'] = value ?? false);
                        widget.change(_questions);
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove question',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      setState(() => _questions.remove(question));
                      widget.change(_questions);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      TextButton.icon(
        onPressed: _questions.length < 12
            ? () {
                setState(
                  () => _questions.add({'prompt': '', 'required': false}),
                );
                widget.change(_questions);
              }
            : null,
        icon: const Icon(Icons.add),
        label: const Text('Add question'),
      ),
    ],
  );
}
