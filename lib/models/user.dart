/// 一个用户。Laravel 回传的 JSON 长这样：
/// {"id": 1, "name": "Leong Li Kee", "email": "...", "phone": "0123456789", "role": "owner", ...}
class User {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String role; // 'owner' 或 'tenant'
  final int? houseId; // 房主：自己的房屋；住户：住的房屋；还没有就是 null

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.role,
    this.houseId,
  });

  bool get isOwner => role == 'owner';

  /// 复制一份，只换掉 houseId（User 的栏位都是 final，不能直接改）
  User copyWith({int? houseId}) => User(
        id: id,
        name: name,
        email: email,
        phone: phone,
        role: role,
        houseId: houseId ?? this.houseId,
      );

  /// 把 JSON（Map）转换成 User 对象
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String? ?? '',
      role: json['role'] as String,
      houseId: json['house_id'] as int?,
    );
  }
}