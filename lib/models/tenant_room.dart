import 'bill.dart';
/// 住户列表的一行：一间房，可能有住户，也可能是空房
class TenantRoom {
  final int roomId;
  final String roomName;
  final double rent;
  final int? tenancyId;
  final DateTime? moveIn;
  final int? tenantId;
  final String? tenantName;
  final String? tenantPhone;
  final String? inviteCode; // 空房：等待中的邀请码
  final BillStatus? latestBillStatus;

  const TenantRoom({
    required this.roomId,
    required this.roomName,
    required this.rent,
    this.tenancyId,
    this.moveIn,
    this.tenantId,
    this.tenantName,
    this.tenantPhone,
    this.inviteCode,
    this.latestBillStatus,
  });


  bool get isVacant => tenancyId == null;

  factory TenantRoom.fromJson(Map<String, dynamic> json) {
    final tenancy = json['tenancy'] as Map<String, dynamic>?;
    final tenant = tenancy?['tenant'] as Map<String, dynamic>?;
    final bill = json['latest_bill'] as Map<String, dynamic>?;

    return TenantRoom(
      roomId: json['room_id'] as int,
      roomName: json['room_name'] as String,
      rent: (json['rent'] as num).toDouble(),
      tenancyId: tenancy?['id'] as int?,
      moveIn: tenancy == null ? null : DateTime.parse(tenancy['move_in'] as String),
      tenantId: tenant?['id'] as int?,
      tenantName: tenant?['name'] as String?,
      tenantPhone: tenant?['phone'] as String?,
      inviteCode: json['invite_code'] as String?,
      latestBillStatus: bill == null ? null : BillStatus.values.byName(bill['status'] as String),
    );
  }
}