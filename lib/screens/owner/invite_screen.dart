import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/invite.dart';
import '../../providers/auth_provider.dart';
import '../../providers/tenant_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/error_banner.dart';

class InviteScreen extends StatefulWidget {
  const InviteScreen({super.key, this.roomId});

  final int? roomId; // 从空房卡片进来时已经选好房间

  @override
  State<InviteScreen> createState() => _InviteScreenState();
}

class _InviteScreenState extends State<InviteScreen> {
  final _formKey = GlobalKey<FormState>();
  final _dateController = TextEditingController();
  int? _roomId;
  DateTime? _moveIn;
  Invite? _invite;
  bool _saving = false;
  String? _bannerError;
  Map<String, String> _serverErrors = {};

  @override
  void initState() {
    super.initState();
    _roomId = widget.roomId;
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _moveIn ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'Move-in date',
    );
    if (picked == null) return;

    setState(() {
      _moveIn = picked;
      _dateController.text = formatDate(picked);
      _serverErrors.remove('move_in');
    });
  }

  Future<void> _create() async {
    setState(() {
      _serverErrors = {};
      _bannerError = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final houseId = context.read<AuthProvider>().user!.houseId!;

    try {
      final invite = await context.read<TenantProvider>().createInvite(
            houseId: houseId,
            roomId: _roomId!,
            moveIn: _moveIn!,
          );
      if (!mounted) return;
      setState(() {
        _invite = invite;
        _saving = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _serverErrors = e.fieldErrors;
        _bannerError = e.fieldErrors.isEmpty ? e.message : null;
      });
      _formKey.currentState!.validate();
    }
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _invite!.code));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Code copied')));
  }

  Future<void> _share() async {
    final i = _invite!;
    final text = 'Hi! You are invited to ${i.roomName} at ${i.houseName} on KongsiBil.\n'
        'Move-in date: ${formatDate(i.moveIn)}\n'
        'Invite code: ${i.code} (valid until ${formatDate(i.expiresAt)})';
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      await _copy(); // 有些浏览器没有分享功能，就改成复制
    }
  }

  @override
  Widget build(BuildContext context) {
    final vacant = context.watch<TenantProvider>().vacantRooms;
    // 下拉选单的预设值一定要在选项里面，不然 Flutter 会报错
    final initialRoom = vacant.any((r) => r.roomId == _roomId) ? _roomId : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Invite tenant')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (_bannerError != null) ...[
                ErrorBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              if (vacant.isEmpty)
                const Text(
                  'All rooms are rented. Move a tenant out or add a room to invite someone new.',
                  style: TextStyle(color: AppColors.inkMuted),
                )
              else ...[
                DropdownButtonFormField<int>(
                  initialValue: initialRoom,
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    prefixIcon: Icon(Icons.bed_outlined),
                  ),
                  items: [
                    for (final r in vacant)
                      DropdownMenuItem(
                        value: r.roomId,
                        child: Text('${r.roomName} · ${rm(r.rent)} / month'),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _roomId = value;
                    _invite = null;
                  }),
                  validator: (value) => value == null ? 'Choose a room' : _serverErrors['room_id'],
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _dateController,
                  readOnly: true, // 不能打字，只能用日历选
                  onTap: _pickDate,
                  decoration: const InputDecoration(
                    labelText: 'Move-in date',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                  ),
                  validator: (_) => _moveIn == null ? 'Choose a move-in date' : _serverErrors['move_in'],
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _create,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(_invite == null ? 'Create invite code' : 'Create a new code'),
                ),
              ],
              if (_invite != null) ...[
                const SizedBox(height: 24),
                _CodeCard(invite: _invite!, onCopy: _copy, onShare: _share),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CodeCard extends StatelessWidget {
  const _CodeCard({required this.invite, required this.onCopy, required this.onShare});

  final Invite invite;
  final VoidCallback onCopy;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F4F1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary, width: 2),
      ),
      child: Column(
        children: [
          const Text('Invite code', style: TextStyle(color: AppColors.inkMuted)),
          const SizedBox(height: 6),
          SelectableText(
            invite.code,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 32,
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
              color: AppColors.onPrimaryContainer,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${invite.roomName} · moves in ${formatDate(invite.moveIn)}',
            style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
          ),
          Text(
            'Valid until ${formatDate(invite.expiresAt)}',
            style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined),
                  label: const Text('Copy'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onShare,
                  icon: const Icon(Icons.share_outlined),
                  label: const Text('Share'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}