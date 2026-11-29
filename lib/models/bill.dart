enum BillStatus { unpaid, checking, paid }

class BillItem {
  final String category; // room / shared / utility
  final String label;
  final double amount;

  const BillItem({required this.category, required this.label, required this.amount});

  factory BillItem.fromJson(Map<String, dynamic> json) {
    return BillItem(
      category: json['category'] as String,
      label: json['label'] as String,
      amount: (json['amount'] as num).toDouble(),
    );
  }
}

class Bill {
  final int id;
  final String month; // 例如 2026-11
  final DateTime dueDate;
  final double total;
  final BillStatus status;
  final DateTime? paidAt;
  final String tenantName;
  final String tenantPhone;
  final String roomName;
  final List<BillItem> items;

  const Bill({
    required this.id,
    required this.month,
    required this.dueDate,
    required this.total,
    required this.status,
    this.paidAt,
    required this.tenantName,
    required this.tenantPhone,
    required this.roomName,
    required this.items,
  });

  /// "2026-11" → 2026 年 11 月 1 日，方便格式化成 "November 2026"
  DateTime get monthDate => DateTime.parse('$month-01');

  factory Bill.fromJson(Map<String, dynamic> json) {
    final tenant = json['tenant'] as Map<String, dynamic>;

    return Bill(
      id: json['id'] as int,
      month: json['month'] as String,
      dueDate: DateTime.parse(json['due_date'] as String),
      total: (json['total'] as num).toDouble(),
      status: BillStatus.values.byName(json['status'] as String),
      paidAt: json['paid_at'] == null ? null : DateTime.parse(json['paid_at'] as String).toLocal(),
      tenantName: tenant['name'] as String,
      tenantPhone: (tenant['phone'] as String?) ?? '',
      roomName: json['room_name'] as String,
      items: (json['items'] as List)
          .map((i) => BillItem.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// 预览：还没存进数据库，只有名字和总额
class BillPreview {
  final String tenantName;
  final String roomName;
  final double total;

  const BillPreview({required this.tenantName, required this.roomName, required this.total});

  factory BillPreview.fromJson(Map<String, dynamic> json) {
    return BillPreview(
      tenantName: json['tenant_name'] as String,
      roomName: json['room_name'] as String,
      total: (json['total'] as num).toDouble(),
    );
  }
}