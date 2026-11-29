import 'package:intl/intl.dart';

final _twoDecimals = NumberFormat('#,##0.00');
final _noDecimals = NumberFormat('#,##0');

/// 1670 → "RM 1,670.00"
String rm(num value) => 'RM ${_twoDecimals.format(value)}';

/// 平面图上用的短格式：500 → "RM 500"；12.5 → "RM 12.50"
String rmShort(num value) =>
    value == value.roundToDouble() ? 'RM ${_noDecimals.format(value)}' : rm(value);

final _day = DateFormat('dd MMM yyyy');
final _apiDay = DateFormat('yyyy-MM-dd');

/// 画面显示用：01 Dec 2026
String formatDate(DateTime d) => _day.format(d);

/// 送给 API 用：2026-12-01
String apiDate(DateTime d) => _apiDay.format(d);


/// November 2026
String formatMonth(DateTime d) => DateFormat('MMMM yyyy').format(d);

/// 送给 API：2026-11
String apiMonth(DateTime d) => DateFormat('yyyy-MM').format(d);