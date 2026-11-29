import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/bill.dart';
import '../../providers/auth_provider.dart';
import '../../providers/bill_provider.dart';
import '../../providers/tenant_provider.dart';
import '../../services/api_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/bill_widgets.dart';
import '../../widgets/error_banner.dart';
import '../../widgets/error_view.dart';
import '../bill_detail_screen.dart';

class BillsScreen extends StatefulWidget {
  const BillsScreen({super.key});

  @override
  State<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends State<BillsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tnb = TextEditingController();
  final _water = TextEditingController();
  final _wifi = TextEditingController();
  final _dueController = TextEditingController();
  DateTime? _dueDate;
  List<BillPreview>? _preview;
  bool _busy = false;
  bool _checkDueDate = false; // 预览时不检查到期日，发出时才检查
  String? _bannerError;
  Map<String, String> _serverErrors = {};

  int get _houseId => context.read<AuthProvider>().user!.houseId!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final bills = context.read<BillProvider>();
      if (!bills.monthLoaded) bills.loadMonth(_houseId);
    });
  }

  @override
  void dispose() {
    for (final c in [_tnb, _water, _wifi, _dueController]) {
      c.dispose();
    }
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _changeMonth(int delta) {
    final bills = context.read<BillProvider>();
    setState(() {
      _preview = null;
      _serverErrors = {};
      _bannerError = null;
    });
    // DateTime(2026, 13) 会自动变成 2027 年 1 月
    bills.loadMonth(_houseId, DateTime(bills.month.year, bills.month.month + delta));
  }

  /// 改了任何数字，旧的预览就不准了，要重新预览才能发出
  void _inputsChanged() {
    if (_preview != null || _serverErrors.isNotEmpty) {
      setState(() {
        _preview = null;
        _serverErrors = {};
      });
    }
  }

  Map<String, dynamic> get _utilities => {
        'tnb': double.parse(_tnb.text.trim()),
        'water': double.parse(_water.text.trim()),
        'wifi': double.parse(_wifi.text.trim()),
      };

  void _handleError(ApiException e) {
    const fieldKeys = {'tnb', 'water', 'wifi', 'due_date'};
    final shownUnderField = e.fieldErrors.keys.any(fieldKeys.contains);

    setState(() {
      _busy = false;
      _serverErrors = e.fieldErrors;
      // 例如 "There are no tenants" 或 "already been sent" 不属于任何输入框，显示在横幅
      _bannerError = shownUnderField ? null : e.message;
    });
    _formKey.currentState!.validate();
  }

  Future<void> _pickDueDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? today.add(const Duration(days: 7)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 90)),
      helpText: 'Due date',
    );
    if (picked == null) return;
    setState(() {
      _dueDate = picked;
      _dueController.text = formatDate(picked);
      _serverErrors.remove('due_date');
    });
  }

  Future<void> _runPreview() async {
    setState(() {
      _checkDueDate = false;
      _serverErrors = {};
      _bannerError = null;
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      final preview = await context.read<BillProvider>().preview(_houseId, _utilities);
      if (!mounted) return;
      setState(() {
        _preview = preview;
        _busy = false;
      });
    } on ApiException catch (e) {
      if (mounted) _handleError(e);
    }
  }

  Future<void> _send() async {
    setState(() {
      _checkDueDate = true;
      _serverErrors = {};
      _bannerError = null;
    });
    if (!_formKey.currentState!.validate()) return;

    final bills = context.read<BillProvider>();
    final count = _preview?.length ?? 0;
    setState(() => _busy = true);

    try {
      await bills.send(_houseId, {
        ..._utilities,
        'month': apiMonth(bills.month),
        'due_date': apiDate(_dueDate!),
      });
      if (!mounted) return;
      context.read<TenantProvider>().load(_houseId); // 住户列表的状态标签也要更新
      _toast('Bills sent to $count tenants');
      setState(() {
        _busy = false;
        _preview = null;
        _dueDate = null;
        for (final c in [_tnb, _water, _wifi, _dueController]) {
          c.clear();
        }
      });
    } on ApiException catch (e) {
      if (mounted) _handleError(e);
    }
  }

  Future<void> _markPaid(Bill bill) async {
    try {
      await context.read<BillProvider>().setStatus(bill.id, BillStatus.paid);
      if (!mounted) return;
      context.read<TenantProvider>().load(_houseId);
      _toast('${bill.tenantName} marked as paid');
    } on ApiException catch (e) {
      if (mounted) _toast(e.message);
    }
  }

  Future<void> _remind(Bill bill) async {
    final message = 'Hi ${bill.tenantName}! Your KongsiBil bill for ${formatMonth(bill.monthDate)} '
        'is ${rm(bill.total)}, due ${formatDate(bill.dueDate)}. '
        'Open the app to see the breakdown. Thank you!';
    final uri = Uri.parse('https://wa.me/6${bill.tenantPhone}?text=${Uri.encodeComponent(message)}');

    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) _toast("Couldn't open WhatsApp");
    } catch (_) {
      if (mounted) _toast("Couldn't open WhatsApp");
    }
  }

  void _openDetail(Bill bill) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => BillDetailScreen(bill: bill)));
  }

  @override
  Widget build(BuildContext context) {
    final bills = context.watch<BillProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Bills')),
      body: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                tooltip: 'Previous month',
                icon: const Icon(Icons.chevron_left),
                onPressed: () => _changeMonth(-1),
              ),
              SizedBox(
                width: 150,
                child: Text(
                  formatMonth(bills.month),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'Next month',
                icon: const Icon(Icons.chevron_right),
                onPressed: () => _changeMonth(1),
              ),
            ],
          ),
          Expanded(child: _buildBody(bills)),
        ],
      ),
    );
  }

  Widget _buildBody(BillProvider bills) {
    if (!bills.monthLoaded && bills.loadError != null) {
      return ErrorView(
        title: "Couldn't load bills",
        message: bills.loadError!,
        onRetry: () => bills.loadMonth(_houseId),
      );
    }
    if (!bills.monthLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    return bills.monthBills.isEmpty ? _buildForm() : _buildList(bills);
  }

  // ---------- 模式 1：还没发账单 → 输入表单 ----------

  Widget _moneyField(TextEditingController c, String label, String key, [IconData? icon]) {
    return TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label, prefixIcon: icon == null ? null : Icon(icon)),
      onChanged: (_) => _inputsChanged(),
      validator: (value) {
        final v = value?.trim() ?? '';
        if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v)) return 'Enter an amount, e.g. 30.00';
        return _serverErrors[key];
      },
    );
  }

  Widget _buildForm() {
    final preview = _preview;
    final previewTotal = preview?.fold<double>(0, (sum, p) => sum + p.total) ?? 0;

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text(
            "No bills for this month yet. Enter this month's utility bills to create them.",
            style: TextStyle(color: AppColors.inkMuted),
          ),
          const SizedBox(height: 16),
          if (_bannerError != null) ...[
            ErrorBanner(message: _bannerError!),
            const SizedBox(height: 16),
          ],
          _moneyField(_tnb, 'TNB electricity (RM)', 'tnb', Icons.bolt_outlined),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _moneyField(_water, 'Water (RM)', 'water')),
              const SizedBox(width: 12),
              Expanded(child: _moneyField(_wifi, 'Wi-Fi (RM)', 'wifi')),
            ],
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _dueController,
            readOnly: true,
            onTap: _pickDueDate,
            decoration: const InputDecoration(
              labelText: 'Due date',
              prefixIcon: Icon(Icons.event_outlined),
            ),
            validator: (_) {
              if (!_checkDueDate) return null;
              if (_dueDate == null) return 'Choose a due date';
              return _serverErrors['due_date'];
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _busy ? null : _runPreview,
            icon: const Icon(Icons.calculate_outlined),
            label: const Text('Preview bills'),
          ),
          if (preview != null) ...[
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  for (final p in preview)
                    ListTile(
                      dense: true,
                      title: Text(p.tenantName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(p.roomName),
                      trailing: Text(rm(p.total), style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
                    trailing: Text(rm(previewTotal), style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : _send,
              icon: const Icon(Icons.send_outlined),
              label: Text('Send bills to ${preview.length} tenants'),
            ),
          ],
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  // ---------- 模式 2：已经发了 → 付款进度 ----------

  Widget _buildList(BillProvider bills) {
    final expected = bills.monthTotal;
    final received = bills.monthReceived;

    return RefreshIndicator(
      onRefresh: () => bills.loadMonth(_houseId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Expanded(child: _Stat(label: 'Expected', value: rm(expected))),
              const SizedBox(width: 8),
              Expanded(child: _Stat(label: 'Received', value: rm(received), color: AppColors.primary)),
              const SizedBox(width: 8),
              Expanded(child: _Stat(label: 'Pending', value: rm(expected - received), color: AppColors.error)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: expected == 0 ? 0 : received / expected,
              minHeight: 8,
              backgroundColor: AppColors.outlineVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (final bill in bills.monthBills) ...[
            _OwnerBillCard(
              bill: bill,
              onTap: () => _openDetail(bill),
              onRemind: () => _remind(bill),
              onMarkPaid: () => _markPaid(bill),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color = AppColors.ink});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: AppColors.inkMuted)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerBillCard extends StatelessWidget {
  const _OwnerBillCard({
    required this.bill,
    required this.onTap,
    required this.onRemind,
    required this.onMarkPaid,
  });

  final Bill bill;
  final VoidCallback onTap;
  final VoidCallback onRemind;
  final VoidCallback onMarkPaid;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.primaryContainer,
                    foregroundColor: AppColors.onPrimaryContainer,
                    child: Text(bill.tenantName[0].toUpperCase()),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(bill.tenantName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          '${bill.roomName} · due ${formatDate(bill.dueDate)}',
                          style: const TextStyle(fontSize: 12, color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(rm(bill.total), style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 4),
                      StatusTag(bill.status),
                    ],
                  ),
                ],
              ),
              if (bill.status != BillStatus.paid) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: onRemind,
                        icon: const Icon(Icons.chat_outlined),
                        label: const Text('Remind'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onMarkPaid,
                        icon: const Icon(Icons.check),
                        label: Text(bill.status == BillStatus.checking ? 'Confirm' : 'Mark paid'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}