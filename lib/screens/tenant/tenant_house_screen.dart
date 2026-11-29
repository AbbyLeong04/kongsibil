import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/house.dart';
import '../../models/space.dart';
import '../../providers/auth_provider.dart';
import '../../providers/house_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/error_view.dart';
import '../../widgets/floor_plan.dart';

/// 住户看到的平面图：不能编辑，别人的租金也看不到
class TenantHouseScreen extends StatefulWidget {
  const TenantHouseScreen({super.key});

  @override
  State<TenantHouseScreen> createState() => _TenantHouseScreenState();
}

class _TenantHouseScreenState extends State<TenantHouseScreen> {
  int get _houseId => context.read<AuthProvider>().user!.houseId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final houses = context.read<HouseProvider>();
      if (houses.house?.id != _houseId) houses.load(_houseId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user!;
    final houses = context.watch<HouseProvider>();
    final house = houses.house;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(house?.name ?? 'My house'),
            Text(
              'Tap a space to see who shares it',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
            ),
          ],
        ),
      ),
      body: _buildBody(houses, house, me.id),
    );
  }

  Widget _buildBody(HouseProvider houses, House? house, int myId) {
    if (house == null && houses.loadError != null) {
      return ErrorView(
        title: "Couldn't load your house",
        message: houses.loadError!,
        onRetry: () => houses.load(_houseId),
      );
    }
    if (house == null) {
      return const Center(child: CircularProgressIndicator());
    }

    Space? myRoom;
    for (final s in house.spaces) {
      if (s.tenantId == myId) myRoom = s;
    }
    // 还没点任何空间时，预设显示自己的房间
    final selected = houses.selectedSpace ?? myRoom;

    return RefreshIndicator(
      onRefresh: () => houses.load(house.id),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          FloorPlan(
            spaces: house.spaces,
            selectedId: selected?.id,
            onSpaceTap: (s) => houses.select(s.id),
          ),
          const SizedBox(height: 16),
          if (selected != null)
            _SpaceInfoCard(space: selected, house: house, myRoom: myRoom),
        ],
      ),
    );
  }
}

class _SpaceInfoCard extends StatelessWidget {
  const _SpaceInfoCard({required this.space, required this.house, required this.myRoom});

  final Space space;
  final House house;
  final Space? myRoom;

  Widget _row(String label, String value, {bool strong = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.inkMuted))),
          Text(value, style: TextStyle(fontWeight: strong ? FontWeight.w800 : FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];

    if (space.isRoom) {
      if (space.id == myRoom?.id) {
        rows.add(_row('Your room', ''));
        rows.add(_row('Monthly rent', rm(space.price ?? 0), strong: true));
      } else {
        rows.add(_row('Tenant', space.tenantName ?? 'Available'));
      }
    } else {
      // 共用空间：谁共用、我要分摊多少
      final sharers = house.spaces.where((s) => space.sharedBy.contains(s.id)).toList();
      final paying = sharers.where((s) => s.tenantId != null).length;
      final iShare = myRoom != null && space.sharedBy.contains(myRoom!.id);

      rows.add(_row('Monthly cost', rm(space.price ?? 0)));
      rows.add(_row('Shared by', sharers.map((s) => s.name).join(', ')));
      rows.add(const Divider());
      rows.add(iShare && paying > 0
          ? _row('Your share', rm((space.price ?? 0) / paying), strong: true)
          : _row('Your share', "You don't use this space"));
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    space.name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(space.typeLabel, style: const TextStyle(color: AppColors.inkMuted)),
              ],
            ),
            const SizedBox(height: 8),
            ...rows,
          ],
        ),
      ),
    );
  }
}