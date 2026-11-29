import 'package:flutter/material.dart';

import '../models/bill.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';

/// Paid / Unpaid / Checking 标签：颜色加文字，色盲也看得懂
class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});

  final BillStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, background, foreground) = switch (status) {
      BillStatus.unpaid => ('Unpaid', AppColors.errorContainer, AppColors.onErrorContainer),
      BillStatus.checking => ('Checking', AppColors.warningContainer, AppColors.onWarningContainer),
      BillStatus.paid => ('Paid', AppColors.primaryContainer, AppColors.onPrimaryContainer),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: foreground)),
    );
  }
}

/// 绿色大卡片：月份、金额、到期日、状态
class BillSummaryCard extends StatelessWidget {
  const BillSummaryCard({super.key, required this.bill, this.subtitle});

  final Bill bill;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    const light = TextStyle(color: Color(0xFFCCFBF1), fontSize: 13);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(formatMonth(bill.monthDate), style: light),
          if (subtitle != null) Text(subtitle!, style: light),
          const SizedBox(height: 4),
          Text(
            rm(bill.total),
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800),
          ),
          Text('Due ${formatDate(bill.dueDate)}', style: light),
          const SizedBox(height: 10),
          StatusTag(bill.status),
        ],
      ),
    );
  }
}

/// 账单明细：按房间 / 共用空间 / 水电网分组
class BillBreakdown extends StatelessWidget {
  const BillBreakdown({super.key, required this.bill});

  final Bill bill;

  static const _groups = [
    ('room', 'ROOM'),
    ('shared', 'SHARED SPACES'),
    ('utility', 'UTILITIES'),
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final group in _groups)
              if (bill.items.any((i) => i.category == group.$1)) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 10, bottom: 2),
                  child: Text(
                    group.$2,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
                for (final item in bill.items.where((i) => i.category == group.$1))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(child: Text(item.label)),
                        Text(rm(item.amount)),
                      ],
                    ),
                  ),
              ],
            const Divider(height: 22, thickness: 1.5, color: AppColors.ink),
            Row(
              children: [
                const Expanded(
                  child: Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                Text(rm(bill.total), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}