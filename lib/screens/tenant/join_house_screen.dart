import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/invite.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../utils/session.dart';
import '../../widgets/error_banner.dart';

class JoinHouseScreen extends StatefulWidget {
  const JoinHouseScreen({super.key});

  @override
  State<JoinHouseScreen> createState() => _JoinHouseScreenState();
}

class _JoinHouseScreenState extends State<JoinHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  Invite? _preview; // 检查通过后显示的确认卡片
  bool _busy = false;
  String? _codeError; // 服务器说邀请码无效
  String? _bannerError;

  String get _code => _codeController.text.trim().toUpperCase();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  /// 第 1 步：GET /invites/{code}，先给住户看是哪间房
  Future<void> _check() async {
    setState(() {
      _codeError = null;
      _bannerError = null;
      _preview = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      final data = await context.read<ApiService>().get('/invites/${Uri.encodeComponent(_code)}');
      if (!mounted) return;
      setState(() {
        _preview = Invite.fromJson(data['invite']);
        _busy = false;
      });
    } on ApiException catch (e) {
      if (mounted) _showError(e);
    }
  }

  /// 第 2 步：POST /invites/join，真正加入
  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      final data = await context.read<ApiService>().post('/invites/join', {'code': _code});
      if (!mounted) return;
      // AuthGate 看到 houseId 有值，会自动换成房屋画面
      context.read<AuthProvider>().setHouseId(data['house_id'] as int);
    } on ApiException catch (e) {
      if (mounted) _showError(e);
    }
  }

  void _showError(ApiException e) {
    setState(() {
      _busy = false;
      _preview = null;
      _codeError = e.fieldErrors['code'];
      _bannerError = _codeError == null ? e.message : null;
    });
    _formKey.currentState!.validate();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final preview = _preview;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Join a house'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => signOut(context),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(color: Color(0xFFE6F4F1), shape: BoxShape.circle),
                  child: const Icon(Icons.key_outlined, size: 44, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Enter your invite code',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ask your house owner for the code.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 24),
              if (_bannerError != null) ...[
                ErrorBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _codeController,
                textAlign: TextAlign.center,
                textCapitalization: TextCapitalization.characters,
                maxLength: 8,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 3,
                ),
                decoration: const InputDecoration(hintText: 'ABC-1234', counterText: ''),
                onChanged: (_) => setState(() {
                  _preview = null;
                  _codeError = null;
                }),
                validator: (_) {
                  if (!RegExp(r'^[A-Z]{3}-\d{4}$').hasMatch(_code)) {
                    return 'Codes look like ABC-1234';
                  }
                  return _codeError;
                },
              ),
              const SizedBox(height: 16),
              if (preview == null)
                FilledButton(
                  onPressed: _busy ? null : _check,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text('Check code'),
                )
              else ...[
                Card(
                  color: const Color(0xFFF2FAF8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFF9FD3C8)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(preview.houseName, style: const TextStyle(fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(
                                '${preview.roomName} · ${rm(preview.rent)} / month\n'
                                'Move in from ${formatDate(preview.moveIn)}',
                                style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _busy ? null : _join,
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text('Join house'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}