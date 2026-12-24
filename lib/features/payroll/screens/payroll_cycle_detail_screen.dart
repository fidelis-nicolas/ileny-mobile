import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/state/auth_state.dart';
import '../data/payroll_models.dart';
import '../data/payroll_repository.dart';

/// Single review-and-approve step — no cycle creation, component config, or
/// batch transfer trigger on mobile (plan.txt Tier B). `approve` moves a
/// cycle from OPEN to CLOSED (= approved); locking/payslip email is a
/// separate, web-only step.
class PayrollCycleDetailScreen extends StatefulWidget {
  const PayrollCycleDetailScreen({super.key, required this.cycle});

  final PayrollCycleResponse cycle;

  @override
  State<PayrollCycleDetailScreen> createState() =>
      _PayrollCycleDetailScreenState();
}

class _PayrollCycleDetailScreenState extends State<PayrollCycleDetailScreen> {
  late PayrollCycleResponse _cycle;
  Future<List<PayrollRunResponse>>? _previewFuture;
  bool _approving = false;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cycle = widget.cycle;
    _previewFuture = context.read<PayrollRepository>().preview(_cycle.id);
  }

  Future<void> _refresh() async {
    if (_refreshing || _approving) return;
    final repository = context.read<PayrollRepository>();
    setState(() {
      _refreshing = true;
      _error = null;
    });
    try {
      final updated = await repository.cycle(_cycle.id);
      if (!mounted) return;
      setState(() {
        _cycle = updated;
        _previewFuture = repository.preview(updated.id);
      });
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _approve() async {
    final reviewedCycle = _cycle;
    final exclusions = reviewedCycle.employeesWithoutPay;
    final confirmLabel = exclusions.isEmpty
        ? 'Approve'
        : 'Approve with exclusions';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          exclusions.isEmpty ? 'Approve payroll?' : 'Approve with exclusions?',
        ),
        scrollable: true,
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Approve ${reviewedCycle.employeeCount} payroll entries totalling '
              '${reviewedCycle.totalNet.toStringAsFixed(2)} in net pay.',
            ),
            if (exclusions.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Employees excluded from this payroll'),
              for (final employee in exclusions)
                Text('${employee.name} · ${employee.number}'),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _approving = true;
      _error = null;
    });
    try {
      final updated = await context.read<PayrollRepository>().approve(
        reviewedCycle.id,
        excludedEmployeeIds: exclusions.map((employee) => employee.id).toList(),
        calculationRevision: reviewedCycle.calculationRevision,
      );
      if (mounted) setState(() => _cycle = updated);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _approving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final period = DateFormat(
      'MMMM yyyy',
    ).format(DateTime(_cycle.year, _cycle.month));
    final isOpen = _cycle.status == 'OPEN';
    final canApprove = context.watch<AuthState>().permissions.contains(
      'payroll:approve',
    );
    final exclusions = _cycle.employeesWithoutPay;

    return Scaffold(
      appBar: AppBar(
        title: Text(period),
        actions: [
          IconButton(
            onPressed: _refreshing || _approving ? null : _refresh,
            tooltip: 'Refresh payroll',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _AmountRow(label: 'Gross', value: _cycle.totalGross),
          const Divider(height: 24),
          _AmountRow(label: 'Deductions', value: -_cycle.totalDeductions),
          const Divider(height: 24),
          _AmountRow(label: 'Net', value: _cycle.totalNet, emphasize: true),
          const Divider(height: 24),
          _AmountRow(
            label: 'Employer contributions',
            value: _cycle.totalEmployerContributions,
          ),
          const Divider(height: 24),
          _AmountRow(label: 'Employer cost', value: _cycle.totalEmployerCost),
          const SizedBox(height: 12),
          Text(
            '${_cycle.employeeCount} employee(s) · ${_cycle.status}',
            style: TextStyle(color: context.palette.textMuted, fontSize: 13),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: context.palette.danger, fontSize: 13),
            ),
          ],
          if (exclusions.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              isOpen
                  ? 'Employees outside this payroll'
                  : 'Employees excluded from this payroll',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (isOpen)
              const Text(
                'Set their salaries and recalculate on the web to include them.',
              ),
            for (final employee in exclusions)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(employee.name),
                subtitle: Text(employee.number),
              ),
          ],
          if (isOpen && _cycle.oneOffItemsPending) ...[
            const SizedBox(height: 16),
            const Text(
              'One-off items changed. Recalculate on the web before approving this payroll.',
            ),
          ],
          if (isOpen &&
              (_cycle.statutoryPending || _cycle.statutoryReviewRequired)) ...[
            const SizedBox(height: 16),
            Text(
              _cycle.statutoryPending
                  ? 'Statutory settings or amounts changed. Recalculate on the web before approving.'
                  : 'Complete the required PAYE and pension reviews on the web before approving.',
            ),
          ],
          if (isOpen && canApprove) ...[
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed:
                  _approving ||
                      _refreshing ||
                      _cycle.employeeCount == 0 ||
                      _cycle.oneOffItemsPending ||
                      _cycle.statutoryPending ||
                      _cycle.statutoryReviewRequired
                  ? null
                  : _approve,
              child: _approving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      exclusions.isEmpty
                          ? 'Approve payroll'
                          : 'Approve with exclusions',
                    ),
            ),
          ],
          const SizedBox(height: 24),
          Text(
            'Employees',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: context.palette.primary,
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<PayrollRunResponse>>(
            future: _previewFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.hasError) {
                final message = snapshot.error is ApiException
                    ? (snapshot.error as ApiException).message
                    : 'Could not load the preview.';
                return Text(
                  message,
                  style: TextStyle(color: context.palette.danger),
                );
              }
              final runs = snapshot.data!;
              if (runs.isEmpty) {
                return Text(
                  'No employees in this cycle.',
                  style: TextStyle(color: context.palette.textMuted),
                );
              }
              return Column(
                children: [
                  for (final run in runs) _EmployeePayrollTile(run: run),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EmployeePayrollTile extends StatelessWidget {
  const _EmployeePayrollTile({required this.run});

  final PayrollRunResponse run;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      run.employeeFullName,
      style: TextStyle(
        color: context.palette.primary,
        fontWeight: FontWeight.w600,
      ),
    );
    final details = [
      run.employeeNumber,
      run.departmentName,
    ].where((part) => part != null && part.isNotEmpty).join(' · ');
    final hasOneOffItems =
        run.oneOffEarnings.isNotEmpty || run.oneOffDeductions.isNotEmpty;
    final hasEmployerContributions = run.employerContributionLines.isNotEmpty;
    if (!hasEmployerContributions &&
        !hasOneOffItems &&
        run.statutoryAmounts.isEmpty) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        title: title,
        subtitle: Text(details),
        trailing: Text(run.netSalary.toStringAsFixed(2)),
      );
    }

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      title: title,
      subtitle: Text('$details\nNet pay ${run.netSalary.toStringAsFixed(2)}'),
      children: [
        if (run.statutoryAmounts.isNotEmpty) ...[
          const _PayrollSectionLabel('Statutory payroll'),
          for (final amount in run.statutoryAmounts)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(amount.schemeLabel),
              subtitle: Text(
                [
                  amount.statusLabel,
                  if (amount.ruleVersion case final version?) 'Rule $version',
                  ?amount.exemptionBasis,
                  ?amount.missingReason,
                ].join(' · '),
              ),
              trailing: Text(amount.employeeAmount?.toStringAsFixed(2) ?? '—'),
            ),
        ],
        if (hasOneOffItems) ...[
          _PayrollSectionLabel('One-off pay items'),
          for (final line in run.oneOffEarnings)
            _AmountRow(label: line.label, value: line.amount),
          for (final line in run.oneOffDeductions)
            _AmountRow(label: line.label, value: -line.amount),
        ],
        if (hasEmployerContributions) ...[
          for (final line in run.employerContributionLines)
            _AmountRow(label: line.name, value: line.amount),
          const Divider(),
          _AmountRow(
            label: 'Employer contributions',
            value: run.employerContributions,
          ),
          _AmountRow(label: 'Employer cost', value: run.employerCost),
        ],
      ],
    );
  }
}

class _PayrollSectionLabel extends StatelessWidget {
  const _PayrollSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Text(label, style: Theme.of(context).textTheme.titleSmall),
  );
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final double value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            label,
            style: TextStyle(
              color: emphasize
                  ? context.palette.primary
                  : context.palette.textMuted,
              fontSize: emphasize ? 16 : 14,
              fontWeight: emphasize ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value.toStringAsFixed(2),
          style: TextStyle(
            color: context.palette.primary,
            fontSize: emphasize ? 18 : 15,
            fontWeight: emphasize ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
