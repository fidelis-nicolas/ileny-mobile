import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/auth/roles.dart';
import '../../../core/format/formatters.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/paginated_list_view.dart';
import '../../auth/state/auth_state.dart';
import '../data/leave_models.dart';
import '../data/leave_repository.dart';
import 'leave_approvals_screen.dart';
import 'request_leave_screen.dart';

/// Self-service leave: this year's balances, a "Request leave" action, and
/// paginated history of the signed-in employee's own requests (plan.txt
/// Phase 2). Approvals are Phase 4 Tier A, out of scope here.
class LeaveScreen extends StatefulWidget {
  const LeaveScreen({super.key});

  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen> {
  List<LeaveBalanceResponse> _balances = const [];
  List<LeaveTypeResponse> _leaveTypes = const [];
  bool _loadingBalances = true;
  String? _balancesError;
  final _historyKey = GlobalKey<PaginatedListViewState<LeaveRequestResponse>>();

  String get _employeeId => context.read<AuthState>().currentUser!.employeeId!;

  @override
  void initState() {
    super.initState();
    _loadBalances();
  }

  Future<void> _loadBalances() async {
    setState(() {
      _loadingBalances = true;
      _balancesError = null;
    });
    final repository = context.read<LeaveRepository>();
    try {
      final results = await Future.wait([
        repository.balance(_employeeId, year: DateTime.now().year),
        repository.types(),
      ]);
      setState(() {
        _balances = results[0] as List<LeaveBalanceResponse>;
        _leaveTypes = results[1] as List<LeaveTypeResponse>;
      });
    } on ApiException catch (e) {
      setState(() => _balancesError = e.message);
    } finally {
      if (mounted) setState(() => _loadingBalances = false);
    }
  }

  Future<void> _openRequestForm() async {
    if (_leaveTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No leave types available yet.')),
      );
      return;
    }
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RequestLeaveScreen(leaveTypes: _leaveTypes),
      ),
    );
    if (created == true) {
      _loadBalances();
      _historyKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final repository = context.read<LeaveRepository>();
    final isManager = context.watch<AuthState>().hasAnyPermission(
      kTeamLeavePermissions,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leave'),
        actions: [
          if (isManager)
            IconButton(
              icon: const Icon(Icons.fact_check_outlined),
              tooltip: 'Leave approvals',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LeaveApprovalsScreen()),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _loadBalances();
          _historyKey.currentState?.refresh();
        },
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // The design leads with one big figure (annual leave, or the largest allowance), then
            // "Ask for leave" as the one main button, then the other balances as thin bars.
            if (_loadingBalances)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_balancesError != null)
              Text(_balancesError!, style: TextStyle(color: context.il.attentionInk))
            else if (_balances.isEmpty)
              Text('No leave balances set up yet.', style: TextStyle(color: context.il.inkMuted))
            else
              _HeadlineBalance(balance: headlineBalance(_balances)!),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(onPressed: _openRequestForm, child: const Text('Ask for leave')),
            ),
            const SizedBox(height: 8),
            if (!_loadingBalances && _balancesError == null)
              for (final b in _balances.where((b) => b != headlineBalance(_balances)))
                BalanceBar(label: b.leaveTypeName, left: b.remainingDays.round(), total: b.totalDays.round()),
            const SizedBox(height: 32),
            const SectionHeader('Your requests'),
            const SizedBox(height: 8),
            SizedBox(
              height: 420,
              child: PaginatedListView<LeaveRequestResponse>(
                key: _historyKey,
                emptyMessage: 'No leave requests yet.',
                fetchPage: (page, size) => repository.requests(
                  employeeId: _employeeId,
                  page: page,
                  size: size,
                ),
                itemBuilder: (context, request) =>
                    _RequestTile(request: request),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The allowance people mean by "how much leave have I got": annual leave if there is a type by
/// that name, otherwise the largest allowance.
LeaveBalanceResponse? headlineBalance(List<LeaveBalanceResponse> balances) {
  if (balances.isEmpty) return null;
  for (final b in balances) {
    if (b.leaveTypeName.toLowerCase().contains('annual')) return b;
  }
  return ([...balances]..sort((a, b) => b.totalDays.compareTo(a.totalDays))).first;
}

/// "12 days of annual leave left", the figure in the design's large tabular digits.
class _HeadlineBalance extends StatelessWidget {
  const _HeadlineBalance({required this.balance});

  final LeaveBalanceResponse balance;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final left = balance.remainingDays;
    final figure = left == left.roundToDouble() ? left.round().toString() : left.toString();
    return Semantics(
      label: '${formatDays(left)} of ${balance.leaveTypeName.toLowerCase()} left',
      excludeSemantics: true,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          Text(figure, style: tabular.copyWith(fontSize: 64, height: 1, fontWeight: FontWeight.w500, color: c.ink, letterSpacing: -2)),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${left == 1 ? 'day' : 'days'} of ${balance.leaveTypeName.toLowerCase()} left',
              style: TextStyle(fontSize: 16, color: c.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestTile extends StatelessWidget {
  const _RequestTile({required this.request});

  final LeaveRequestResponse request;

  IlenyStatus get _status => switch (request.status) {
        'APPROVED' => IlenyStatus.ok,
        'REJECTED' => IlenyStatus.attention,
        _ => IlenyStatus.waiting,
      };

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(
        '${request.leaveTypeName} · ${formatDayRange(request.startDate, request.endDate)}',
        style: Theme.of(context).textTheme.titleSmall,
      ),
      subtitle: Text(
        '${formatDays(request.daysRequested)} asked for'
        '${request.approvedDays != null && request.approvedDays != request.daysRequested ? ' · ${formatDays(request.approvedDays!)} approved' : ''}'
        '${request.approvedEndDate != null && request.approvedEndDate != request.endDate ? ' until ${formatDay(request.approvedEndDate)}' : ''}'
        '${request.reason != null && request.reason!.isNotEmpty ? ' · ${request.reason}' : ''}',
      ),
      trailing: StatusLabel(statusWord(request.status), status: _status),
    );
  }
}
