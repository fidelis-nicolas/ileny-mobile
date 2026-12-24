import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/format/money.dart';
import '../../../core/network/page_response.dart';
import '../../../core/theme/ileny_theme.dart';
import '../../home/data/overview_repository.dart';
import '../data/payslip_models.dart';
import '../data/payslip_repository.dart';
import 'payslip_detail_screen.dart';

/// The design's Pay tab (ileny-design/pictures/Phone-Pay.png): this month's expected take-home as
/// one large figure that can be hidden, what made it up, then past payslips as rows.
class PayslipsScreen extends StatefulWidget {
  const PayslipsScreen({super.key});

  @override
  State<PayslipsScreen> createState() => _PayslipsScreenState();
}

class _PayslipsScreenState extends State<PayslipsScreen> {
  late Future<UpcomingPay?> _upcoming;
  late Future<PageResponse<PayslipResponse>> _payslips;
  // Someone may open Pay with a colleague looking over their shoulder.
  bool _hidden = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _upcoming = context.read<OverviewRepository>().upcomingPay();
    _payslips = context.read<PayslipRepository>().me(page: 0, size: 24);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay')),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(_load);
          await Future.wait([_upcoming.catchError((_) => null), _payslips]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            FutureBuilder<UpcomingPay?>(
              future: _upcoming,
              builder: (context, snapshot) {
                final pay = snapshot.data;
                if (pay == null) return const SizedBox.shrink();
                return _UpcomingPayBlock(pay: pay, hidden: _hidden, onToggle: () => setState(() => _hidden = !_hidden));
              },
            ),
            const SizedBox(height: 32),
            const SectionHeader('Payslips'),
            FutureBuilder<PageResponse<PayslipResponse>>(
              future: _payslips,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: CircularProgressIndicator()));
                }
                if (snapshot.hasError) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text("Payslips aren't available right now. Pull down to try again.", style: TextStyle(color: context.il.inkMuted)),
                  );
                }
                final payslips = snapshot.data!.content;
                if (payslips.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text('No payslips yet.', style: TextStyle(color: context.il.inkMuted)),
                  );
                }
                return Column(
                  children: [
                    for (final payslip in payslips)
                      IlenyRow(
                        title: payslipPeriod(payslip.month, payslip.year),
                        subtitle: 'Issued ${formatDay(payslip.generatedAt)}',
                        value: _hidden ? '••••' : formatMoney(payslip.netSalary),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => PayslipDetailScreen(payslip: payslip)),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// "November", or "November 2025" when it is not this year.
String payslipPeriod(int month, int year) =>
    DateFormat(year == DateTime.now().year ? 'MMMM' : 'MMMM yyyy').format(DateTime(year, month));

class _UpcomingPayBlock extends StatelessWidget {
  const _UpcomingPayBlock({required this.pay, required this.hidden, required this.onToggle});

  final UpcomingPay pay;
  final bool hidden;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final c = context.il;
    final payDate = DateTime.tryParse(pay.payDate);
    final when = payDate == null ? formatDay(pay.payDate) : DateFormat('EEEE d').format(payDate);
    final rows = <(String, double)>[
      ('Gross', pay.gross),
      ('PAYE', -pay.tax),
      ('Pension', -pay.pension),
      if (pay.lateness > 0) ('Lateness', -pay.lateness),
      if (pay.otherDeductions > 0) ('Other deductions', -pay.otherDeductions),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          '${DateFormat('MMMM').format(DateTime(pay.year, pay.month))}, ${pay.approved ? 'paid' : 'expected'} $when',
          style: TextStyle(fontSize: 15, color: c.inkSoft),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Semantics(
                label: hidden ? 'Take-home pay hidden' : 'Take-home pay ${formatMoney(pay.net)}',
                excludeSemantics: true,
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hidden ? '₦ ••••••' : formatMoney(pay.net),
                    style: tabular.copyWith(fontSize: 44, fontWeight: FontWeight.w500, color: c.ink, letterSpacing: -1),
                  ),
                ),
              ),
            ),
            TextButton(onPressed: onToggle, child: Text(hidden ? 'Show' : 'Hide')),
          ],
        ),
        if (!pay.approved) ...[
          const SizedBox(height: 4),
          Text('This can change until HR approves payroll.', style: TextStyle(fontSize: 15, color: c.inkSoft)),
        ],
        const SizedBox(height: 16),
        Container(height: 1, color: c.line),
        if (!hidden)
          for (final (label, amount) in rows)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Row(
                children: [
                  Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: c.inkMuted))),
                  Text(formatMoney(amount), style: tabular.copyWith(fontSize: 15, color: c.ink)),
                ],
              ),
            ),
      ],
    );
  }
}
