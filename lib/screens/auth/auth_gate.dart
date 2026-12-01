import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../owner/create_house_screen.dart';
import '../owner/owner_shell.dart';
import '../tenant/join_house_screen.dart';
import '../tenant/tenant_shell.dart';
import '../../widgets/error_view.dart';
import 'welcome_screen.dart';

/// App 的第一个画面：按登录状态和角色，决定显示什么
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return switch (auth.status) {
      AuthStatus.checking => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      AuthStatus.offline => Scaffold(
          body: ErrorView(
            title: "Can't reach the server",
            message: auth.errorMessage ?? 'Check your connection and try again.',
            onRetry: auth.retryAutoLogin,
          ),
        ),
      AuthStatus.loggedOut => const WelcomeScreen(),
      AuthStatus.loggedIn => switch ((auth.user!.isOwner, auth.user!.houseId != null)) {
          (true, false) => const CreateHouseScreen(),
          (true, true) => const OwnerShell(),
          (false, false) => const JoinHouseScreen(),
          (false, true) => const TenantShell(),
        },
    };
  }
}