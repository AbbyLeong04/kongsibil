import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../utils/format.dart';
import '../widgets/bill_widgets.dart';

class BillDetailScreen extends StatelessWidget {
  const BillDetailScreen({super.key, required this.bill});

  final Bill bill;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(formatMonth(bill.monthDate))),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          BillSummaryCard(bill: bill, subtitle: '${bill.tenantName} · ${bill.roomName}'),
          const SizedBox(height: 12),
          BillBreakdown(bill: bill),
        ],
      ),
    );
  }
}