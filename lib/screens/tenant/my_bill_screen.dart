import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/bill.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/bill_widgets.dart';
import '../../widgets/error_view.dart';

class MyBillScreen extends StatefulWidget {
  const MyBillScreen({super.key});

  @override
  State<MyBillScreen> createState() => _MyBillScreenState();
}

class _MyBillScreenState extends State<MyBillScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bills = context.read<BillProvider>();
      if (!bills.myLoaded) bills.loadMine();
    });
  }

  Future<void> _iHavePaid(Bill bill) async {
    setState(() => _busy = true);
    try {
      await context.read<BillProvider>().setStatus(bill.id, BillStatus.checking);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks! Your house owner will confirm the payment.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user!;
    final bills = context.watch<BillProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('My bill'),
            Text(
              'Hi ${me.name}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
      body: _buildBody(bills),
    );
  }

  Widget _buildBody(BillProvider bills) {
    if (!bills.myLoaded && bills.loadError != null) {
      return ErrorView(
        title: "Couldn't load your bill",
        message: bills.loadError!,
        onRetry: bills.loadMine,
      );
    }
    if (!bills.myLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (bills.myBills.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.receipt_long_outlined, size: 48, color: AppColors.outline),
              const SizedBox(height: 12),
              const Text('No bills yet', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text(
                'Your house owner will send your first bill at the end of the month.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 16),
              OutlinedButton(onPressed: bills.loadMine, child: const Text('Check again')),
            ],
          ),
        ),
      );
    }

    final latest = bills.myBills.first;

    return RefreshIndicator(
      onRefresh: bills.loadMine,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          BillSummaryCard(bill: latest, subtitle: latest.roomName),
          const SizedBox(height: 12),
          BillBreakdown(bill: latest),
          const SizedBox(height: 16),
          switch (latest.status) {
            BillStatus.unpaid => FilledButton.icon(
                onPressed: _busy ? null : () => _iHavePaid(latest),
                icon: const Icon(Icons.check),
                label: const Text('I have paid'),
              ),
            BillStatus.checking => const _InfoBox(
                icon: Icons.hourglass_top_rounded,
                text: 'Waiting for your house owner to confirm the payment.',
              ),
            BillStatus.paid => _InfoBox(
                icon: Icons.verified_outlined,
                text: latest.paidAt == null ? 'Paid' : 'Paid on ${formatDate(latest.paidAt!)}',
              ),
          },
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.navBar, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Icon(icon, color: AppColors.inkMuted),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: AppColors.inkMuted))),
        ],
      ),
    );
  }
}