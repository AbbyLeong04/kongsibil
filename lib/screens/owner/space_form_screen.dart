import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/space.dart';
import '../../providers/house_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/error_banner.dart';

class SpaceFormScreen extends StatefulWidget {
  const SpaceFormScreen({super.key, this.space});

  final Space? space; // null = 新增

  @override
  State<SpaceFormScreen> createState() => _SpaceFormScreenState();
}

class _SpaceFormScreenState extends State<SpaceFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _price;
  late final TextEditingController _x;
  late final TextEditingController _y;
  late final TextEditingController _w;
  late final TextEditingController _h;
  late SpaceType _type;
  late Set<int> _sharedBy;

  bool _saving = false;
  bool _submitted = false;
  String? _bannerError;
  Map<String, String> _serverErrors = {};

  bool get _isNew => widget.space == null;

  @override
  void initState() {
    super.initState();
    final s = widget.space;
    _name = TextEditingController(text: s?.name ?? '');
    _price = TextEditingController(text: (s?.price ?? 0).toStringAsFixed(2));
    _x = TextEditingController(text: _fmt(s?.x ?? 0));
    _y = TextEditingController(text: _fmt(s?.y ?? 0));
    _w = TextEditingController(text: _fmt(s?.w ?? 2));
    _h = TextEditingController(text: _fmt(s?.h ?? 2));
    _type = s?.type ?? SpaceType.room;
    _sharedBy = <int>{...?s?.sharedBy};
  }

  @override
  void dispose() {
    for (final c in [_name, _price, _x, _y, _w, _h]) {
      c.dispose();
    }
    super.dispose();
  }

  /// 5.0 显示成 "5"，5.5 显示成 "5.5"
  static String _fmt(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  double? _num(TextEditingController c) => double.tryParse(c.text.trim());

  /// 服务器回传的位置错误（重叠、超出网格）显示在四个数字框下面
  String? get _positionServerError {
    for (final key in ['x', 'y', 'w', 'h']) {
      final message = _serverErrors[key];
      if (message != null) return message;
    }
    return null;
  }

  Future<void> _save() async {
    setState(() {
      _submitted = true;
      _serverErrors = {};
      _bannerError = null;
    });

    final formOk = _formKey.currentState!.validate();
    final sharesOk = _type == SpaceType.room || _sharedBy.isNotEmpty;
    if (!formOk || !sharesOk) return;

    final body = <String, dynamic>{
      'name': _name.text.trim(),
      'type': _type.name,
      'x': _num(_x),
      'y': _num(_y),
      'w': _num(_w),
      'h': _num(_h),
      'price': _num(_price),
      'shared_by': _type == SpaceType.room ? <int>[] : _sharedBy.toList(),
    };

    setState(() => _saving = true);
    try {
      await context.read<HouseProvider>().saveSpace(spaceId: widget.space?.id, body: body);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isNew ? 'Space added' : 'Space saved')),
      );
      Navigator.of(context).pop();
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

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${widget.space!.name}?'),
        content: const Text('This removes the space from the floor plan. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await context.read<HouseProvider>().deleteSpace(widget.space!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Space deleted')));
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _bannerError = e.message; // 例如："This room has a tenant..."
      });
    }
  }

  Widget _gridField(TextEditingController c, String label, {required double min}) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      decoration: InputDecoration(labelText: label, errorMaxLines: 2),
      validator: (_) {
        final v = _num(c);
        if (v == null) return 'Number';
        if (v < min || v > 10) return '${_fmt(min)}–10';
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final house = context.watch<HouseProvider>().house!;
    final rooms = house.rooms.where((r) => r.id != widget.space?.id).toList();
    final hasTenant = widget.space?.tenantId != null;

    // 即时预览：每个已出租房间要分摊多少
    final price = _num(_price) ?? 0;
    final payingRooms = rooms.where((r) => _sharedBy.contains(r.id) && r.tenantId != null).length;
    final sharePreview = payingRooms == 0
        ? 'No tenants in the ticked rooms yet.'
        : '${rm(price / payingRooms)} each for $payingRooms tenant${payingRooms == 1 ? '' : 's'}.';

    final sharedError = _submitted && _type != SpaceType.room && _sharedBy.isEmpty
        ? 'Choose at least one room'
        : _serverErrors['shared_by'];

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? 'Add space' : 'Edit space'),
        actions: [
          if (!_isNew)
            IconButton(
              tooltip: 'Delete space',
              icon: const Icon(Icons.delete_outline),
              color: AppColors.error,
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode:
              _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (_bannerError != null) ...[
                ErrorBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],

              // ---------- 名称 ----------
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Space name'),
                onChanged: (_) => _serverErrors.remove('name'),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Enter a name';
                  if (v.length > 40) return 'Use 40 characters or fewer';
                  return _serverErrors['name'];
                },
              ),
              const SizedBox(height: 16),

              // ---------- 类型 ----------
              const Text('Type', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SegmentedButton<SpaceType>(
                segments: const [
                  ButtonSegment(value: SpaceType.room, label: Text('Room'), icon: Icon(Icons.bed_outlined)),
                  ButtonSegment(value: SpaceType.bathroom, label: Text('Bath'), icon: Icon(Icons.bathtub_outlined)),
                  ButtonSegment(value: SpaceType.common, label: Text('Common'), icon: Icon(Icons.weekend_outlined)),
                ],
                selected: {_type},
                // 有住户的房间不能改类型
                onSelectionChanged: hasTenant ? null : (s) => setState(() => _type = s.first),
              ),
              if (hasTenant)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: Text(
                    'This room has a tenant, so its type cannot change.',
                    style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                  ),
                ),
              const SizedBox(height: 16),

              // ---------- 价格 ----------
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _type == SpaceType.room ? 'Monthly rent (RM)' : 'Monthly cost (RM)',
                  helperText: _type == SpaceType.room
                      ? null
                      : 'Cleaning, repairs and supplies for this space',
                ),
                onChanged: (_) => setState(() {}), // 更新下面的分摊预览
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v)) {
                    return 'Enter an amount, for example 20.00';
                  }
                  if (double.parse(v) > 99999) return 'Maximum is 99,999';
                  return _serverErrors['price'];
                },
              ),
              const SizedBox(height: 24),

              // ---------- 位置 ----------
              const Text(
                'Position on the floor plan',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              const Text(
                'The house is a 10 × 10 grid. X and Y are the top-left corner.',
                style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _gridField(_x, 'X', min: 0)),
                  const SizedBox(width: 8),
                  Expanded(child: _gridField(_y, 'Y', min: 0)),
                  const SizedBox(width: 8),
                  Expanded(child: _gridField(_w, 'Width', min: 0.5)),
                  const SizedBox(width: 8),
                  Expanded(child: _gridField(_h, 'Height', min: 0.5)),
                ],
              ),
              if (_positionServerError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    _positionServerError!,
                    style: const TextStyle(color: AppColors.error, fontSize: 12),
                  ),
                ),

              // ---------- 共用房间（只有厕所和公共空间） ----------
              if (_type != SpaceType.room) ...[
                const SizedBox(height: 24),
                const Text('Shared by', style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                if (rooms.isEmpty)
                  const Text('Add a room first.', style: TextStyle(color: AppColors.inkMuted))
                else
                  Card(
                    child: Column(
                      children: [
                        for (final r in rooms)
                          CheckboxListTile(
                            value: _sharedBy.contains(r.id),
                            onChanged: (checked) => setState(() {
                              if (checked == true) {
                                _sharedBy.add(r.id);
                              } else {
                                _sharedBy.remove(r.id);
                              }
                              _serverErrors.remove('shared_by');
                            }),
                            title: Text(r.name),
                            subtitle: Text(r.tenantName ?? 'Vacant'),
                            controlAffinity: ListTileControlAffinity.leading,
                            dense: true,
                          ),
                      ],
                    ),
                  ),
                if (sharedError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, left: 12),
                    child: Text(sharedError, style: const TextStyle(color: AppColors.error, fontSize: 12)),
                  ),
                const SizedBox(height: 8),
                Text(sharePreview, style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
              ],

              const SizedBox(height: 28),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : Text(_isNew ? 'Add space' : 'Save space'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}