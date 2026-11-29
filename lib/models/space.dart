enum SpaceType { room, bathroom, common }

class Space {
  final int id;
  final String name;
  final SpaceType type;
  final double x, y, w, h; // 平面图位置，单位是格（0–10）
  final double? price; // null = 住户看不到（别人的房间）
  final List<int> sharedBy; // 共用这个空间的房间 id
  final int? tenantId;
  final String? tenantName;

  const Space({
    required this.id,
    required this.name,
    required this.type,
    required this.x,
    required this.y,
    required this.w,
    required this.h,
    required this.price,
    required this.sharedBy,
    this.tenantId,
    this.tenantName,
  });

  bool get isRoom => type == SpaceType.room;
  bool get isVacant => isRoom && tenantId == null;

  String get typeLabel => switch (type) {
        SpaceType.room => 'Room',
        SpaceType.bathroom => 'Bathroom',
        SpaceType.common => 'Common area',
      };

  factory Space.fromJson(Map<String, dynamic> json) {
    final tenant = json['tenant'] as Map<String, dynamic>?;

    return Space(
      id: json['id'] as int,
      name: json['name'] as String,
      type: SpaceType.values.byName(json['type'] as String),
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      w: (json['w'] as num).toDouble(),
      h: (json['h'] as num).toDouble(),
      price: (json['price'] as num?)?.toDouble(),
      sharedBy: (json['shared_by'] as List).map((id) => id as int).toList(),
      tenantId: tenant?['id'] as int?,
      tenantName: tenant?['name'] as String?,
    );
  }
}