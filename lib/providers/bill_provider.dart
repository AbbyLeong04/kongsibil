import 'package:flutter/foundation.dart';

import '../models/bill.dart';
import '../services/api_service.dart';
import '../utils/format.dart';

class BillProvider extends ChangeNotifier {
  BillProvider(this._api);

  final ApiService _api;

  bool _isLoading = false;
  String? _loadError;

  bool get isLoading => _isLoading;
  String? get loadError => _loadError;

  // ================= 房主：某个月的账单 =================

  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<Bill> _monthBills = [];
  bool _monthLoaded = false;

  DateTime get month => _month;
  List<Bill> get monthBills => _monthBills;
  bool get monthLoaded => _monthLoaded;

  double get monthTotal => _monthBills.fold(0.0, (sum, b) => sum + b.total);
  double get monthReceived => _monthBills
      .where((b) => b.status == BillStatus.paid)
      .fold(0.0, (sum, b) => sum + b.total);

  /// GET /houses/{id}/bills?month=...（传入 month 就是切换月份）
  Future<void> loadMonth(int houseId, [DateTime? month]) async {
    if (month != null && month != _month) {
      _month = month;
      _monthBills = [];
      _monthLoaded = false;
    }
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final data = await _api.get('/houses/$houseId/bills?month=${apiMonth(_month)}');
      _monthBills = (data['bills'] as List)
          .map((b) => Bill.fromJson(b as Map<String, dynamic>))
          .toList();
      _monthLoaded = true;
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// POST /houses/{id}/bills/preview
  Future<List<BillPreview>> preview(int houseId, Map<String, dynamic> utilities) async {
    final data = await _api.post('/houses/$houseId/bills/preview', utilities);
    return (data['bills'] as List)
        .map((b) => BillPreview.fromJson(b as Map<String, dynamic>))
        .toList();
  }

  /// POST /houses/{id}/bills
  Future<void> send(int houseId, Map<String, dynamic> body) async {
    await _api.post('/houses/$houseId/bills', body);
    await loadMonth(houseId);
  }

  // ================= 住户：自己的账单 =================

  List<Bill> _myBills = [];
  bool _myLoaded = false;

  List<Bill> get myBills => _myBills;
  bool get myLoaded => _myLoaded;

  /// GET /me/bills
  Future<void> loadMine() async {
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      final data = await _api.get('/me/bills');
      _myBills = (data['bills'] as List)
          .map((b) => Bill.fromJson(b as Map<String, dynamic>))
          .toList();
      _myLoaded = true;
    } on ApiException catch (e) {
      _loadError = e.message;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ================= 共用：改付款状态 =================

  /// PUT /bills/{id}/status，然后把列表里那一张换成新的
  Future<void> setStatus(int billId, BillStatus status) async {
    final data = await _api.put('/bills/$billId/status', {'status': status.name});
    final updated = Bill.fromJson(data['bill']);

    _monthBills = [for (final b in _monthBills) b.id == updated.id ? updated : b];
    _myBills = [for (final b in _myBills) b.id == updated.id ? updated : b];
    notifyListeners();
  }

  void clear() {
    _monthBills = [];
    _monthLoaded = false;
    _myBills = [];
    _myLoaded = false;
    _loadError = null;
    _month = DateTime(DateTime.now().year, DateTime.now().month);
    notifyListeners();
  }
}