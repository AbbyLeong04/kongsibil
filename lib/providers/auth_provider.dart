import 'package:flutter/foundation.dart';

import '../models/user.dart';
import '../services/api_service.dart';
import '../services/token_storage.dart';

/// checking = 刚打开 app，正在确认 token；loggedOut = 显示欢迎页；loggedIn = 显示首页
/// offline = 有存着的 token，但现在连不上服务器确认
enum AuthStatus { checking, offline, loggedOut, loggedIn }

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api, this._tokenStorage);

  final ApiService _api;
  final TokenStorage _tokenStorage;

  // 私有栏位（底线开头）：只有这个类别能改
  AuthStatus _status = AuthStatus.checking;
  User? _user;
  bool _isBusy = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = {};

  // 公开的 getter：画面只能读，不能直接改
  AuthStatus get status => _status;
  User? get user => _user;
  bool get isBusy => _isBusy;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;

  /// App 一打开就执行：如果之前登录过，用存着的 token 向服务器确认身份
  Future<void> tryAutoLogin() async {
    final token = await _tokenStorage.read();

    if (token == null) {
      _status = AuthStatus.loggedOut;
      notifyListeners();
      return;
    }

    _api.token = token;
    try {
      final data = await _api.get('/me');
      _user = User.fromJson(data['user']);
      _status = AuthStatus.loggedIn;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        // token 过期或被删除：真的要重新登录
        await _tokenStorage.clear();
        _api.token = null;
        _status = AuthStatus.loggedOut;
      } else {
        // 只是连不上服务器：保留 token，不要把用户登出
        _errorMessage = e.message;
        _status = AuthStatus.offline;
      }
    }
    notifyListeners();
  }

  /// 在"连不上服务器"画面按重试
  Future<void> retryAutoLogin() async {
    _status = AuthStatus.checking;
    notifyListeners();
    await tryAutoLogin();
  }

  Future<bool> login(String email, String password) {
    return _authenticate('/login', {'email': email, 'password': password});
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String role,
  }) {
    return _authenticate('/register', {
      'name': name,
      'email': email,
      'password': password,
      'phone': phone,
      'role': role,
    });
  }

  /// 登录和注册的共同流程。成功回传 true，失败回传 false（错误放在 fieldErrors / errorMessage）
  Future<bool> _authenticate(String path, Map<String, dynamic> body) async {
    _isBusy = true;
    _errorMessage = null;
    _fieldErrors = {};
    notifyListeners(); // 按钮变成转圈圈

    try {
      final data = await _api.post(path, body);
      final token = data['token'] as String;

      await _tokenStorage.save(token);
      _api.token = token;
      _user = User.fromJson(data['user']);
      _status = AuthStatus.loggedIn;
      return true;
    } on ApiException catch (e) {
      _fieldErrors = Map.of(e.fieldErrors);
      // 有栏位错误就显示在输入框下面；没有的话（例如断网）才显示红色横幅
      _errorMessage = e.fieldErrors.isEmpty ? e.message : null;
      return false;
    } finally {
      _isBusy = false;
      notifyListeners(); // 不论成功失败都会执行
    }
  }

  Future<void> logout() async {
    try {
      await _api.post('/logout');
    } on ApiException {
      // 就算服务器连不上，也照样在手机上登出
    }
    await _tokenStorage.clear();
    _api.token = null;
    _user = null;
    _status = AuthStatus.loggedOut;
    notifyListeners();
  }

  /// 打开登录或注册页、重新送出前清除旧的错误（不通知画面）
  void clearErrors() {
    _errorMessage = null;
    _fieldErrors = {};
  }

  /// 用户修改某个输入框时，把那个栏位的服务器错误拿掉
  void clearFieldError(String field) => _fieldErrors.remove(field);

  /// 房主建立房屋后呼叫。AuthGate 会因此从"建立房屋"换到平面图
  void setHouseId(int houseId) {
    _user = _user?.copyWith(houseId: houseId);
    notifyListeners();
  }
}