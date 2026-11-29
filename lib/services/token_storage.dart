import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 把登录 token 加密保存在手机上，关掉 app 再打开也还在
class TokenStorage {
  static const _key = 'auth_token';
  final _storage = const FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() => _storage.delete(key: _key);
}