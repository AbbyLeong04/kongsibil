import 'package:flutter/foundation.dart';

import '../models/invite.dart';
import '../models/tenant_room.dart';
import '../services/api_service.dart';
import '../utils/format.dart';

/// 房主用：住户列表、产生邀请码、搬走
class TenantProvider extends ChangeNotifier {
  TenantProvider(this._api);

  final ApiService _api;

  List<TenantRoom> _rooms = [];
  bool _loaded = false;
  bool _isLoading = false;
  String? _loadError;

  List<TenantRoom> get rooms => _rooms;
  bool get loaded => _loaded;
  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  List<TenantRoom> get vacantRooms => _rooms.where((r) => r.isVacant).toList();

  /// GET /houses/{id}/tenants
  Future<void> load(int houseId) async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final data = await _api.get('/houses/$houseId/tenants');
      _rooms = (data['rooms'] as List)
          .map((r) => TenantRoom.fromJson(r as Map<String, dynamic>))
          .toList();
      _loaded = true;
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// POST /houses/{id}/invites。失败会丢出 ApiException，由画面处理
  Future<Invite> createInvite({
    required int houseId,
    required int roomId,
    required DateTime moveIn,
  }) async {
    final data = await _api.post('/houses/$houseId/invites', {
      'room_id': roomId,
      'move_in': apiDate(moveIn),
    });
    await load(houseId); // 列表上的空房要显示新的邀请码
    return Invite.fromJson(data['invite']);
  }

  /// DELETE /tenancies/{id}
  Future<void> moveOut({required int houseId, required int tenancyId}) async {
    await _api.delete('/tenancies/$tenancyId');
    await load(houseId);
  }

  void clear() {
    _rooms = [];
    _loaded = false;
    _loadError = null;
    notifyListeners();
  }
}