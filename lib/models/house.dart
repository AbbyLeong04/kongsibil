import 'space.dart';

class House {
  final int id;
  final String name;
  final String? address;
  final List<Space> spaces;

  const House({
    required this.id,
    required this.name,
    this.address,
    required this.spaces,
  });

  List<Space> get rooms => spaces.where((s) => s.isRoom).toList();

  int get occupiedCount => rooms.where((r) => r.tenantId != null).length;

  /// 已出租房间的月租总和
  double get rentFromTenants => rooms
      .where((r) => r.tenantId != null)
      .fold(0.0, (sum, r) => sum + (r.price ?? 0));

  Space? spaceById(int id) {
    for (final s in spaces) {
      if (s.id == id) return s;
    }
    return null;
  }

  factory House.fromJson(Map<String, dynamic> json) {
    return House(
      id: json['id'] as int,
      name: json['name'] as String,
      address: json['address'] as String?,
      spaces: (json['spaces'] as List)
          .map((s) => Space.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }
}