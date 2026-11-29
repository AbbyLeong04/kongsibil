import 'package:flutter/foundation.dart';

import '../models/house.dart';
import '../models/space.dart';
import '../services/api_service.dart';

class HouseProvider extends ChangeNotifier {
  HouseProvider(this._api);

  final ApiService _api;

  House? _house;
  bool _isLoading = false;
  String? _loadError;
  int? _selectedSpaceId;

  House? get house => _house;
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  Space? get selectedSpace =>
      _selectedSpaceId == null ? null : _house?.spaceById(_selectedSpaceId!);

  /// GET /houses/{id}
  Future<void> load(int houseId) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final data = await _api.get('/houses/$houseId');
      _house = House.fromJson(data['house']);
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void select(int? spaceId) {
    _selectedSpaceId = spaceId;
    notifyListeners();
  }

  /// POST /houses。成功回传新房屋的 id；失败会丢出 ApiException，由画面处理
  Future<int> createHouse({
    required String name,
    String? address,
    required String template,
  }) async {
    final data = await _api.post('/houses', {
      'name': name,
      'address': address,
      'template': template,
    });
    _house = House.fromJson(data['house']);
    notifyListeners();
    return _house!.id;
  }

  /// spaceId 是 null → POST 新增；有值 → PUT 修改
  Future<void> saveSpace({int? spaceId, required Map<String, dynamic> body}) async {
    if (spaceId == null) {
      await _api.post('/houses/${_house!.id}/spaces', body);
    } else {
      await _api.put('/spaces/$spaceId', body);
    }
    // 重新读取整间屋子：改了共用房间，其他空间的资料也可能跟着变
    await load(_house!.id);
  }

  /// DELETE /spaces/{id}
  Future<void> deleteSpace(int spaceId) async {
    await _api.delete('/spaces/$spaceId');
    if (_selectedSpaceId == spaceId) _selectedSpaceId = null;
    await load(_house!.id);
  }

  /// 登出时清掉，避免下一个登录的人看到上一个人的房屋
  void clear() {
    _house = null;
    _selectedSpaceId = null;
    _loadError = null;
    notifyListeners();
  }
}