import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/format/formatters.dart';
import '../../../core/format/money.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/ileny_theme.dart';
import '../data/attendance_models.dart';
import '../data/attendance_repository.dart';

/// The employee's own lateness charges, with "Ask to waive" while the month's payroll is open.
/// Hidden when there are none, so most people never see it.
class LatenessCharges extends StatefulWidget {
  const LatenessCharges({super.key});

  @override
  State<LatenessCharges> createState() => LatenessChargesState();
}

class LatenessChargesState extends State<LatenessCharges> {
  List<LatenessCharge> _charges = const [];

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    try {
      final charges = await context.read<AttendanceRepository>().myLatenessCharges();
      if (mounted) setState(() => _charges = charges);
    } on ApiException {
      // Not worth a message on the attendance screen: the list just stays hidden.
    }
  }

  static String describe(LatenessCharge charge) {
    if (charge.waived) return 'Waived';
    switch (charge.waiverRequestStatus) {
      case 'PENDING':
        return 'Asked to waive, waiting for a decision';
      case 'DECLINED':
        return charge.declineReason == null ? 'Not waived' : 'Not waived: ${charge.declineReason}';
    }
    return charge.payrollStatus == 'OPEN' ? "Comes off this month's pay" : 'Taken from pay';
  }

  Future<void> _ask(LatenessCharge charge) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ask for this charge to be waived?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${formatDay(charge.date)}, ${formatMoney(charge.amount)}. A manager reads your reason and decides. You can ask once.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'For example: the bus broke down'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.of(context).pop(controller.text.trim()), child: const Text('Send')),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<AttendanceRepository>().askForWaiver(charge.id, reason);
      messenger.showSnackBar(const SnackBar(content: Text("Sent. You'll be told when a manager decides.")));
      await reload();
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_charges.isEmpty) return const SizedBox.shrink();
    final c = context.il;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionHeader('Lateness charges'),
          for (final charge in _charges)
            Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.line))),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${formatDay(charge.date)}, ${charge.rule}', style: TextStyle(fontSize: 15, color: c.ink)),
                        const SizedBox(height: 2),
                        Text(describe(charge), style: TextStyle(fontSize: 14, color: c.inkSoft)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    formatMoney(charge.amount),
                    style: tabular.copyWith(
                      fontSize: 15,
                      color: charge.waived ? c.inkMuted : c.ink,
                      decoration: charge.waived ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (charge.canAsk) ...[
                    const SizedBox(width: 8),
                    TextButton(onPressed: () => _ask(charge), child: const Text('Ask to waive')),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
