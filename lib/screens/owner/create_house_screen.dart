import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/house_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_banner.dart';

class CreateHouseScreen extends StatefulWidget {
  const CreateHouseScreen({super.key});

  @override
  State<CreateHouseScreen> createState() => _CreateHouseScreenState();
}

class _CreateHouseScreenState extends State<CreateHouseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  String _template = '4r2b';
  bool _saving = false;
  String? _bannerError;
  Map<String, String> _serverErrors = {};

  // (key, 标题, 说明)
  static const _templates = [
    ('4r2b', '4 rooms, 2 baths', 'Master room with its own bathroom'),
    ('3r1b', '3 rooms, 1 bath', 'Small terrace house'),
    ('blank', 'Blank grid', 'Add every space yourself'),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _serverErrors = {};
      _bannerError = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    final address = _addressController.text.trim();

    try {
      final houseId = await context.read<HouseProvider>().createHouse(
            name: _nameController.text.trim(),
            address: address.isEmpty ? null : address,
            template: _template,
          );
      if (!mounted) return;
      // AuthGate 看到 houseId 有值了，会自动换成平面图画面
      context.read<AuthProvider>().setHouseId(houseId);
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('New house'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Text(
                'Set up your house',
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Pick a layout to start with. You can change every space later.',
                style: text.bodyMedium?.copyWith(color: AppColors.inkMuted),
              ),
              const SizedBox(height: 20),
              if (_bannerError != null) ...[
                ErrorBanner(message: _bannerError!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'House name',
                  prefixIcon: Icon(Icons.home_outlined),
                ),
                validator: (value) {
                  final v = value?.trim() ?? '';
                  if (v.isEmpty) return 'Enter a name for your house';
                  if (v.length > 40) return 'Use 40 characters or fewer';
                  return _serverErrors['name'];
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Address (optional)',
                  prefixIcon: Icon(Icons.place_outlined),
                ),
              ),
              const SizedBox(height: 24),
              const Text('Start from a template', style: TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              for (final t in _templates) ...[
                _TemplateCard(
                  title: t.$2,
                  subtitle: t.$3,
                  selected: _template == t.$1,
                  onTap: () => setState(() => _template = t.$1),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      )
                    : const Text('Create house'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.outlineVariant,
        width: selected ? 2 : 1,
      ),
    );

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? const Color(0xFFE6F4F1) : Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_off,
                  color: selected ? AppColors.primary : AppColors.outline,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.inkMuted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}