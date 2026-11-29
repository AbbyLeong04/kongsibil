class Invite {
  final String code;
  final String houseName;
  final String roomName;
  final double rent;
  final DateTime moveIn;
  final DateTime expiresAt;

  const Invite({
    required this.code,
    required this.houseName,
    required this.roomName,
    required this.rent,
    required this.moveIn,
    required this.expiresAt,
  });

  factory Invite.fromJson(Map<String, dynamic> json) {
    return Invite(
      code: json['code'] as String,
      houseName: json['house_name'] as String,
      roomName: json['room_name'] as String,
      rent: (json['rent'] as num).toDouble(),
      moveIn: DateTime.parse(json['move_in'] as String),
      expiresAt: DateTime.parse(json['expires_at'] as String).toLocal(),
    );
  }
}