import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/paginated_list_view.dart';
import '../data/leave_models.dart';
import '../data/leave_repository.dart';

/// Tier A: tenant-wide pending-approvals queue — there's no manager/team
/// scoping on the backend, so every HR_MANAGER/ORG_ADMIN sees every pending
/// request, not just "their" team's (see [LeaveRepository.requests]).
class LeaveApprovalsScreen extends StatefulWidget {
  const LeaveApprovalsScreen({super.key});

  @override
  State<LeaveApprovalsScreen> createState() => _LeaveApprovalsScreenState();
}

class _LeaveApprovalsScreenState extends State<LeaveApprovalsScreen> {
  final _listKey = GlobalKey<PaginatedListViewState<LeaveRequestResponse>>();
  final _busyIds = <String>{};

  Future<void> _approve(LeaveRequestResponse request) async {
    final decision = await _promptApproval(request);
    if (decision == null || !mounted) return;

    setState(() => _busyIds.add(request.id));
    try {
      final result = await context.read<LeaveRepository>().approve(
        request.id,
        approvedDays: decision.approvedDays,
        comment: decision.comment,
      );
      _listKey.currentState?.refresh();
      if (mounted) {
        _showDone(
          result,
          result.status == 'PENDING'
              ? 'Approval recorded. The request is with the next approver.'
              : decision.approvedDays < request.daysRequested
              ? '${decision.approvedDays} of ${request.daysRequested.toInt()} days approved.'
              : 'Leave request approved.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) _showError(e.message);
    } finally {
      if (mounted) setState(() => _busyIds.remove(request.id));
    }
  }

  Future<_ApprovalDecision?> _promptApproval(
    LeaveRequestResponse request,
  ) async {
    final daysController = TextEditingController(
      text: request.daysRequested.toInt().toString(),
    );
    final commentController = TextEditingController();
    final maxDays = request.daysRequested.toInt();

    final decision = await showDialog<_ApprovalDecision>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final approvedDays = int.tryParse(daysController.text.trim());
          final error =
              approvedDays == null ||
              approvedDays < 1 ||
              approvedDays > maxDays;

          return AlertDialog(
            title: Text('Approve leave for ${request.employeeFullName}?'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${request.daysRequested.toInt()} working days requested '
                    'from ${request.startDate} to ${request.endDate}.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: daysController,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setDialogState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Days to approve',
                      helperText:
                          'Approves the first working days; weekends and holidays are skipped.',
                      errorText: error
                          ? 'Enter a whole number from 1 to $maxDays.'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Comment (optional)',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: error
                    ? null
                    : () => Navigator.of(context).pop(
                        _ApprovalDecision(
                          approvedDays: approvedDays,
                          comment: commentController.text.trim(),
                        ),
                      ),
                child: const Text('Approve'),
              ),
            ],
          );
        },
      ),
    );

    daysController.dispose();
    commentController.dispose();
    return decision;
  }

  Future<void> _reject(LeaveRequestResponse request) async {
    final reason = await _promptReason();
    if (reason == null || reason.isEmpty || !mounted) return;

    setState(() => _busyIds.add(request.id));
    try {
      final result = await context.read<LeaveRepository>().reject(request.id, reason);
      _listKey.currentState?.refresh();
      if (mounted) _showDone(result, 'Leave request rejected.');
    } on ApiException catch (e) {
      if (mounted) _showError(e.message);
    } finally {
      if (mounted) setState(() => _busyIds.remove(request.id));
    }
  }

  Future<String?> _promptReason() {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject request'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Reason for rejection'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  /// The decision is saved; while the organisation's undo window is open the snackbar offers Undo,
  /// which gives approved days back and puts the request back in this queue.
  void _showDone(LeaveRequestResponse result, String message) {
    final repository = context.read<LeaveRepository>();
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 10),
        action: result.canUndo
            ? SnackBarAction(
                label: 'Undo',
                onPressed: () async {
                  try {
                    await repository.undo(result.id);
                    _listKey.currentState?.refresh();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Undone. It is waiting for a decision again.')),
                    );
                  } on ApiException catch (e) {
                    messenger.showSnackBar(SnackBar(content: Text(e.message)));
                  }
                },
              )
            : null,
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<LeaveRepository>();

    return Scaffold(
      appBar: AppBar(title: const Text('Leave approvals')),
      body: PaginatedListView<LeaveRequestResponse>(
        key: _listKey,
        emptyMessage: 'No pending leave requests.',
        fetchPage: (page, size) =>
            repository.requests(status: 'PENDING', page: page, size: size),
        itemBuilder: (context, request) {
          final busy = _busyIds.contains(request.id);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.palette.surfaceAlt,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    request.employeeFullName,
                    style: TextStyle(
                      color: context.palette.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${request.leaveTypeName} · ${formatDayRange(request.startDate, request.endDate)} · '
                    '${formatDays(request.daysRequested)}',
                    style: TextStyle(
                      color: context.palette.textMuted,
                      fontSize: 13,
                    ),
                  ),
                  if (request.reason != null && request.reason!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(request.reason!, style: const TextStyle(fontSize: 13)),
                  ],
                  if (request.coverEmployeeName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Cover: ${request.coverEmployeeName}',
                      style: TextStyle(color: context.palette.textMuted, fontSize: 13),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: busy ? null : () => _reject(request),
                          child: const Text('Reject'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: busy ? null : () => _approve(request),
                          child: busy
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Approve'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ApprovalDecision {
  const _ApprovalDecision({required this.approvedDays, required this.comment});

  final int approvedDays;
  final String comment;
}
