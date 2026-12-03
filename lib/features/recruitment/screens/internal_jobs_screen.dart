import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../data/recruitment_repository.dart';
import 'recruitment_widgets.dart';

class InternalJobsScreen extends StatefulWidget {
  const InternalJobsScreen({super.key});

  @override
  State<InternalJobsScreen> createState() => _InternalJobsScreenState();
}

class _InternalJobsScreenState extends State<InternalJobsScreen> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text('Internal jobs')),
      body: HiringLoad<List<RecruitmentJson>>(
        key: ValueKey(_page),
        load: () => repository.internalJobs(_page),
        children: (context, jobs, _) => [
          if (jobs.isEmpty)
            const HiringPanel(
              children: [Text('There are no open internal jobs on this page.')],
            ),
          for (final job in jobs)
            Card(
              child: ListTile(
                leading: const Icon(Icons.work_outline),
                title: Text(job.text('title')),
                subtitle: Text(
                  '${job.text('city')}, ${job.text('region')} · ${hiringLabel(job.text('employmentType'))}',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => InternalJobScreen(slug: job.text('slug')),
                  ),
                ),
              ),
            ),
          if (_page > 0 || jobs.length == RecruitmentRepository.pageSize)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: _page == 0 ? null : () => setState(() => _page--),
                  child: const Text('Previous'),
                ),
                Text('Page ${_page + 1}'),
                TextButton(
                  onPressed: jobs.length < RecruitmentRepository.pageSize
                      ? null
                      : () => setState(() => _page++),
                  child: const Text('Next'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class InternalJobScreen extends StatelessWidget {
  const InternalJobScreen({super.key, required this.slug});
  final String slug;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<RecruitmentRepository>();
    return Scaffold(
      appBar: AppBar(title: const Text('Internal job')),
      body: HiringLoad<RecruitmentJson>(
        load: () => repository.internalJob(slug),
        children: (context, job, _) => [
          Text(
            job.text('title'),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text(
            '${job.text('employer')} · ${job.text('city')}, ${job.text('region')}',
          ),
          Text('Closes ${hiringDate(job.text('closeAt'))}'),
          const SizedBox(height: 20),
          HiringPanel(
            title: 'About the role',
            children: [Text(job.text('description'))],
          ),
          const SizedBox(height: 16),
          _InternalApplication(
            key: ValueKey(
              '${job.text('privacyVersion')}:${job.number('version')}',
            ),
            job: job,
          ),
        ],
      ),
    );
  }
}

class _InternalApplication extends StatefulWidget {
  const _InternalApplication({super.key, required this.job});
  final RecruitmentJson job;

  @override
  State<_InternalApplication> createState() => _InternalApplicationState();
}

class _InternalApplicationState extends State<_InternalApplication> {
  final _form = GlobalKey<FormState>();
  final _answers = <String, String>{};
  String _requestId = const Uuid().v4();
  XFile? _cv;
  bool _accepted = false;
  bool _sent = false;
  String? _problem;

  Future<void> _chooseCv() async {
    final picked = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
          uniformTypeIdentifiers: ['com.adobe.pdf'],
        ),
      ],
    );
    if (picked == null || !mounted) return;
    final size = await picked.length();
    if (!mounted) return;
    setState(() {
      if (size <= 0 || size > 5 * 1024 * 1024) {
        _problem = 'Choose a PDF up to 5 MB.';
      } else {
        _cv = picked;
        _problem = null;
        _requestId = const Uuid().v4();
      }
    });
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final job = widget.job;
    if (!_accepted || job.text('cvPolicy') == 'REQUIRED' && _cv == null) {
      setState(
        () => _problem = !_accepted
            ? 'Acknowledge the applicant privacy notice.'
            : 'Attach your PDF CV.',
      );
      return;
    }
    setState(() => _problem = null);
    final repository = context.read<RecruitmentRepository>();
    await repository.applyInternal(
      job,
      [
        for (final entry in _answers.entries)
          {'questionId': entry.key, 'answer': entry.value},
      ],
      _requestId,
      _cv,
    );
    if (mounted) {
      setState(() {
        _sent = true;
        _cv = null;
        _answers.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final enabled = job.enabled('cvEnabled');
    final requiresCv = job.text('cvPolicy') == 'REQUIRED';
    if (_sent) {
      return const HiringPanel(
        title: 'Application received',
        children: [
          Text(
            'Check your email for the private link to track your application.',
          ),
        ],
      );
    }

    return Form(
      key: _form,
      child: HiringPanel(
        title: 'Apply for this job',
        children: [
          const Text(
            'Your application uses the contact details on your Ileny account.',
          ),
          const SizedBox(height: 14),
          for (final question in job.rows('questions'))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                decoration: InputDecoration(
                  labelText: question.text('prompt'),
                  alignLabelWithHint: true,
                ),
                maxLength: 2000,
                minLines: 2,
                maxLines: 4,
                validator: question.enabled('required') ? hiringRequired : null,
                onChanged: (value) {
                  _answers[question.id] = value.trim();
                  _requestId = const Uuid().v4();
                },
              ),
            ),
          if (enabled)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                HiringAction(
                  _cv == null ? 'Choose PDF CV' : 'Replace PDF CV',
                  _chooseCv,
                ),
                if (_cv != null)
                  TextButton(
                    onPressed: () => setState(() {
                      _cv = null;
                      _requestId = const Uuid().v4();
                    }),
                    child: const Text('Remove PDF'),
                  ),
              ],
            ),
          if (_cv != null) Text(_cv!.name),
          if (enabled && _cv == null)
            Text(
              requiresCv
                  ? 'A PDF CV is required. Maximum 5 MB.'
                  : 'Optional PDF, up to 5 MB.',
            ),
          if (!enabled && requiresCv)
            const Text(
              'CV uploads are temporarily unavailable. Please try again later.',
            ),
          const SizedBox(height: 8),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('Applicant privacy notice'),
            children: [Text(job.text('privacyNotice'))],
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('I have read the applicant privacy notice.'),
            value: _accepted,
            onChanged: (value) => setState(() {
              _accepted = value ?? false;
              _problem = null;
            }),
          ),
          if (_problem != null)
            Text(
              _problem!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (enabled || !requiresCv)
            HiringAction('Submit application', _submit, primary: true),
        ],
      ),
    );
  }
}
