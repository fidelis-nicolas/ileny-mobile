import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/network/api_exception.dart';
import '../../core/widgets/attachment_button.dart';
import 'policy_repository.dart';

class MyPoliciesScreen extends StatefulWidget {
  const MyPoliciesScreen({super.key});

  @override
  State<MyPoliciesScreen> createState() => _MyPoliciesScreenState();
}

class _MyPoliciesScreenState extends State<MyPoliciesScreen> {
  late Future<PolicyPage> _future;
  final Set<String> _opened = {};
  int _page = 0;
  bool _history = false;
  String? _saving;

  PolicyRepository get _repository => context.read<PolicyRepository>();

  @override
  void initState() {
    super.initState();
    _future = _repository.mine(history: _history, page: _page);
  }

  Future<void> _reload() async {
    final future = _repository.mine(history: _history, page: _page);
    setState(() => _future = future);
    try {
      await future;
    } on ApiException {
      // The future builder displays the request error.
    }
  }

  Future<void> _acknowledge(PolicyVersion version) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Acknowledge document?'),
        content: Text(
          'Confirm you reviewed version ${version.number} of ${version.title}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Acknowledge'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = version.id);
    try {
      await _repository.acknowledge(version.id);
      if (mounted) await _reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
      if (error.statusCode == 409 || error.statusCode == 404) await _reload();
    } finally {
      if (mounted) setState(() => _saving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My policies')),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Show previous versions'),
            value: _history,
            onChanged: (value) {
              _history = value;
              _page = 0;
              _reload();
            },
          ),
          Expanded(
            child: FutureBuilder<PolicyPage>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            snapshot.error is ApiException
                                ? (snapshot.error! as ApiException).message
                                : 'Could not load your policies.',
                          ),
                        ),
                        OutlinedButton(
                          onPressed: _reload,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }
                final data = snapshot.data!;
                return RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                    children: [
                      if (data.versions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text('No documents available in this view.'),
                        ),
                      for (final item in data.versions) _document(item),
                      if (_page > 0 || data.hasNext)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextButton(
                              onPressed: _page > 0
                                  ? () {
                                      _page--;
                                      _reload();
                                    }
                                  : null,
                              child: const Text('Previous'),
                            ),
                            Text('Page ${_page + 1}'),
                            TextButton(
                              onPressed: data.hasNext
                                  ? () {
                                      _page++;
                                      _reload();
                                    }
                                  : null,
                              child: const Text('Next'),
                            ),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _document(PolicyVersion item) {
    final receipt = item.acknowledgedAt;
    return Card(
      key: ValueKey(item.id),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: Theme.of(context).textTheme.titleMedium),
            Text(
              '${item.kindLabel} · Version ${item.number}${item.current ? '' : ' · Previous version'}',
            ),
            if (item.description?.isNotEmpty == true) Text(item.description!),
            if (receipt != null)
              Text(
                'Acknowledged ${DateFormat.yMMMd().format(receipt.toLocal())}',
              )
            else if (item.canAcknowledge)
              const Text('Acknowledgement required'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AttachmentButton(
                  download: () => _repository.download(item),
                  label: 'Open PDF',
                  onOpened: () => setState(() => _opened.add(item.id)),
                ),
                if (item.canAcknowledge)
                  FilledButton(
                    onPressed: _opened.contains(item.id) && _saving == null
                        ? () => _acknowledge(item)
                        : null,
                    child: Text(
                      _saving == item.id ? 'Recording…' : 'Acknowledge',
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
