import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConfig {
  // 打包时可以用 --dart-define=API_URL=... 指定；没指定就用开发用的地址
  static const String baseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: kIsWeb ? 'http://localhost:8000/api' : 'http://10.0.2.2:8000/api',
  );

  static const Duration timeout = Duration(seconds: 15);
}