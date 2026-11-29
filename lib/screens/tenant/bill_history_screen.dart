import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/bill.dart';
import '../../providers/bill_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/bill_widgets.dart';
import '../bill_detail_screen.dart';

class BillHistoryScreen extends StatelessWidget {
  const BillHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bills = context.watch<BillProvider>();
    final year = DateTime.now().year;
    final paidThisYear = bills.myBills
        .where((b) => b.status == BillStatus.paid && b.monthDate.year == year)
        .fold<double>(0, (sum, b) => sum + b.total);

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: bills.myBills.isEmpty
          ? const Center(child: Text('No bills yet.', style: TextStyle(color: AppColors.inkMuted)))
          : RefreshIndicator(
              onRefresh: bills.loadMine,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total paid in $year',
                              style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                          Text(rm(paidThisYear),
                              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final bill in bills.myBills) ...[
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const Icon(Icons.receipt_long_outlined),
                        title: Text(formatMonth(bill.monthDate),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('Due ${formatDate(bill.dueDate)}'),
                        trailing: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(rm(bill.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            StatusTag(bill.status),
                          ],
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => BillDetailScreen(bill: bill)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
    );
  }
}