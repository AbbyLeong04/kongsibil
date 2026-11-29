import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/house.dart';
import '../../models/space.dart';
import '../../providers/auth_provider.dart';
import '../../providers/house_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/error_view.dart';
import '../../widgets/floor_plan.dart';
import 'space_form_screen.dart';

class OwnerHomeScreen extends StatefulWidget {
  const OwnerHomeScreen({super.key});

  @override
  State<OwnerHomeScreen> createState() => _OwnerHomeScreenState();
}

class _OwnerHomeScreenState extends State<OwnerHomeScreen> {
  @override
  void initState() {
    super.initState();
    // load() 一开始就 notifyListeners()，不能在画面建立的当下执行，
    // 所以等第一帧画完再载入
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadIfNeeded());
  }

  int get _houseId => context.read<AuthProvider>().user!.houseId!;

  void _loadIfNeeded() {
    final houses = context.read<HouseProvider>();
    // 刚建立房屋时 Provider 里已经有资料，就不用再载入一次
    if (houses.house?.id != _houseId) houses.load(_houseId);
  }

  void _openForm([Space? space]) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => SpaceFormScreen(space: space)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final houses = context.watch<HouseProvider>();
    final house = houses.house;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(house?.name ?? 'My house'),
            if (house != null)
              Text(
                '${house.rooms.length} rooms · ${house.occupiedCount} tenants',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkMuted),
              ),
          ],
        ),
      ),
      floatingActionButton: house == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Add space'),
            ),
      body: _buildBody(houses, house),
    );
  }

  Widget _buildBody(HouseProvider houses, House? house) {
    // 状态 1：第一次载入失败
    if (house == null && houses.loadError != null) {
      return ErrorView(
        title: "Couldn't load your house",
        message: houses.loadError!,
        onRetry: () => houses.load(_houseId),
      );
    }

    // 状态 2：载入中
    if (house == null) {
      return const Center(child: CircularProgressIndicator());
    }

    // 状态 3：有资料
    final selected = houses.selectedSpace;

    return RefreshIndicator(
      onRefresh: () => houses.load(house.id),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 96), // 底部留空间给 FAB
        children: [
          if (houses.loadError != null) ...[
            ErrorBanner(message: houses.loadError!),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: _StatBox(
                  label: 'Rooms rented',
                  value: '${house.occupiedCount} of ${house.rooms.length}',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatBox(label: 'Rent from tenants', value: rm(house.rentFromTenants)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (house.spaces.isEmpty)
            _EmptyPlan(onAdd: () => _openForm())
          else
            FloorPlan(
              spaces: house.spaces,
              selectedId: selected?.id,
              // 再点一次同一个空间就取消选择
              onSpaceTap: (s) => houses.select(s.id == selected?.id ? null : s.id),
            ),
          const SizedBox(height: 10),
          const _Legend(),
          const SizedBox(height: 16),
          if (selected != null)
            _SpaceDetailCard(
              space: selected,
              house: house,
              onEdit: () => _openForm(selected),
            )
          else
            const Text(
              'Tap a space to see its details.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkMuted),
            ),
        ],
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  Widget _item(SpaceColors c, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: c.fill,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 6,
      children: [
        _item(SpaceColors.rented, 'Rented'),
        _item(SpaceColors.vacant, 'Available'),
        _item(SpaceColors.shared, 'Shared space'),
      ],
    );
  }
}

class _EmptyPlan extends StatelessWidget {
  const _EmptyPlan({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            const Icon(Icons.grid_view_rounded, size: 40, color: AppColors.outline),
            const SizedBox(height: 12),
            const Text('No spaces yet', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text(
              'Add rooms, bathrooms and common areas to draw your house.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.inkMuted),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add first space'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpaceDetailCard extends StatelessWidget {
  const _SpaceDetailCard({required this.space, required this.house, required this.onEdit});

  final Space space;
  final House house;
  final VoidCallback onEdit;

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.inkMuted))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sharedNames = house.spaces
        .where((s) => space.sharedBy.contains(s.id))
        .map((s) => s.name)
        .join(', ');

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
            _row(space.isRoom ? 'Monthly rent' : 'Monthly cost', rm(space.price ?? 0)),
            if (space.isRoom) _row('Tenant', space.tenantName ?? 'Available'),
            if (!space.isRoom) _row('Shared by', sharedNames.isEmpty ? '–' : sharedNames),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit space'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}