import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  // Android 模拟器里，10.0.2.2 代表"你的电脑"。
  // 模拟器自己也有一个 localhost，所以不能写 localhost。
  static const String baseUrl =
    kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api';

  // 等多久没有回应就当作失败（用于显示 network error 画面）
  static const Duration timeout = Duration(seconds: 15);
}