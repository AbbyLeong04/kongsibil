import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/tenant_room.dart';
import '../../providers/auth_provider.dart';
import '../../providers/house_provider.dart';
import '../../providers/tenant_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/bill_widgets.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/error_view.dart';
import 'invite_screen.dart';

class TenantsScreen extends StatefulWidget {
  const TenantsScreen({super.key});

  @override
  State<TenantsScreen> createState() => _TenantsScreenState();
}

class _TenantsScreenState extends State<TenantsScreen> {
  int get _houseId => context.read<AuthProvider>().user!.houseId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tenants = context.read<TenantProvider>();
      if (!tenants.loaded) tenants.load(_houseId);
    });
  }

  void _invite([int? roomId]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => InviteScreen(roomId: roomId)),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// 0123456789 → https://wa.me/60123456789
  Future<void> _message(TenantRoom room) async {
    final uri = Uri.parse('https://wa.me/6${room.tenantPhone ?? ''}');
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _toast("Couldn't open WhatsApp");
    } catch (_) {
      if (mounted) _toast("Couldn't open WhatsApp");
    }
  }

  Future<void> _moveOut(TenantRoom room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Move ${room.tenantName} out of ${room.roomName}?'),
        content: const Text('The room becomes available. Past bills are kept.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Move out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await context.read<TenantProvider>().moveOut(houseId: _houseId, tenancyId: room.tenancyId!);
      if (!mounted) return;
      context.read<HouseProvider>().load(_houseId); // 平面图上那间房变回空房
      _toast('${room.tenantName} moved out');
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tenants = context.watch<TenantProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Tenants')),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Invite tenant',
        onPressed: () => _invite(),
        child: const Icon(Icons.person_add_alt_1_outlined),
      ),
      body: _buildBody(tenants),
    );
  }

  Widget _buildBody(TenantProvider tenants) {
    if (!tenants.loaded && tenants.loadError != null) {
      return ErrorView(
        title: "Couldn't load tenants",
        message: tenants.loadError!,
        onRetry: () => tenants.load(_houseId),
      );
    }
    if (!tenants.loaded) {
      return const Center(child: CircularProgressIndicator());
    }
    if (tenants.rooms.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text(
            'No rooms yet.\nAdd rooms on the House tab first.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.inkMuted),
          ),
        ),
      );
    }

    final rented = tenants.rooms.where((r) => !r.isVacant).length;

    return RefreshIndicator(
      onRefresh: () => tenants.load(_houseId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 96),
        children: [
          if (tenants.loadError != null) ...[
            ErrorBanner(message: tenants.loadError!),
            const SizedBox(height: 12),
          ],
          Text(
            '$rented of ${tenants.rooms.length} rooms rented',
            style: const TextStyle(color: AppColors.inkMuted),
          ),
          const SizedBox(height: 12),
          for (final room in tenants.rooms) ...[
            room.isVacant
                ? _VacantCard(room: room, onInvite: () => _invite(room.roomId))
                : _TenantCard(
                    room: room,
                    onMessage: () => _message(room),
                    onMoveOut: () => _moveOut(room),
                  ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _TenantCard extends StatelessWidget {
  const _TenantCard({required this.room, required this.onMessage, required this.onMoveOut});

  final TenantRoom room;
  final VoidCallback onMessage;
  final VoidCallback onMoveOut;

  @override
  Widget build(BuildContext context) {
    final name = room.tenantName ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.primaryContainer,
                  foregroundColor: AppColors.onPrimaryContainer,
                  child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        '${room.roomName} · ${rm(room.rent)} / month',
                        style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                      ),
                      if (room.moveIn != null)
                        Text(
                          'Since ${formatDate(room.moveIn!)}',
                          style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                        ),
                    ],
                  ),
                ),
                if (room.latestBillStatus != null) StatusTag(room.latestBillStatus!),
                PopupMenuButton<String>(
                  tooltip: 'More',
                  onSelected: (value) {
                    if (value == 'move_out') onMoveOut();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'move_out', child: Text('Move out')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onMessage,
                  icon: const Icon(Icons.chat_outlined),
                  label: const Text('Message on WhatsApp'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VacantCard extends StatelessWidget {
  const _VacantCard({required this.room, required this.onInvite});

  final TenantRoom room;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${room.roomName} is available', style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(
                    '${rm(room.rent)} / month',
                    style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                  ),
                  if (room.inviteCode != null)
                    Text(
                      'Waiting for code ${room.inviteCode}',
                      style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              onPressed: onInvite,
              icon: const Icon(Icons.key_outlined),
              label: Text(room.inviteCode == null ? 'Invite' : 'New code'),
            ),
          ],
        ),
      ),
    );
  }
}