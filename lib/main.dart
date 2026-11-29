import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/auth_provider.dart';
import 'providers/bill_provider.dart';
import 'providers/house_provider.dart';
import 'providers/tenant_provider.dart';
import 'screens/auth/auth_gate.dart';
import 'services/api_service.dart';
import 'services/token_storage.dart';
import 'theme/app_theme.dart';

void main() {
  // 整个 app 共用同一个 ApiService，这样 token 设定一次，所有请求都有
  final api = ApiService();

  runApp(
    MultiProvider(
      providers: [
        Provider<ApiService>.value(value: api),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(api, TokenStorage())..tryAutoLogin(),
        ),
        ChangeNotifierProvider(create: (_) => HouseProvider(api)),
        ChangeNotifierProvider(create: (_) => TenantProvider(api)),
        ChangeNotifierProvider(create: (_) => BillProvider(api)),
      ],
      child: const KongsiBilApp(),
    ),
  );
}

class KongsiBilApp extends StatelessWidget {
  const KongsiBilApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KongsiBil',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AuthGate(),
    );
  }
}