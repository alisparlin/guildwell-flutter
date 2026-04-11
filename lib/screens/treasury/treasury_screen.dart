import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gw_app_header.dart';
import '../../widgets/error_banner.dart';
import 'balance_screen.dart';
import 'settlement_screen.dart';
import 'beneficiaries_screen.dart';
import 'opportunities_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Tab definitions
// ─────────────────────────────────────────────────────────────────────────────

const _kTabs = [
  (label: 'My History', key: 'history'),
  (label: 'Balances',   key: 'balance'),
  (label: 'Accounts',   key: 'accounts'),
  (label: 'Recipients', key: 'beneficiaries'),
  (label: 'Yields',     key: 'opportunities'),
];

// ─────────────────────────────────────────────────────────────────────────────
// Root screen
// ─────────────────────────────────────────────────────────────────────────────

class TreasuryScreen extends StatefulWidget {
  final String initialTab;
  const TreasuryScreen({super.key, this.initialTab = 'history'});

  @override
  State<TreasuryScreen> createState() => _TreasuryScreenState();
}

class _TreasuryScreenState extends State<TreasuryScreen> {
  late int _tabIndex;

  @override
  void initState() {
    super.initState();
    _tabIndex = _kTabs.indexWhere((t) => t.key == widget.initialTab).clamp(0, _kTabs.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const GwAppHeader(),
      bottomNavigationBar: _BottomNav(
        onSendNow: () => context.go('/transactions'),
        onConvert: () => context.go('/spot-trading'),
        onAccount: () => context.go('/account'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Page title
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 14),
            child: Text('Treasury',
                style: TextStyle(
                    color: AppColors.text,
                    fontSize: 28,
                    fontWeight: FontWeight.w800)),
          ),

          // Pill tab bar
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _kTabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final selected = i == _tabIndex;
                return GestureDetector(
                  onTap: () => setState(() => _tabIndex = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.accent : AppColors.card,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: selected ? AppColors.accent : AppColors.border,
                      ),
                    ),
                    child: Text(
                      _kTabs[i].label,
                      style: TextStyle(
                        color: selected ? AppColors.bg : AppColors.textMuted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Tab content
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: const [
                _HistoryTab(),
                BalanceScreen(),
                SettlementScreen(),
                BeneficiariesScreen(),
                OpportunitiesScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// History tab  (My History)
// ─────────────────────────────────────────────────────────────────────────────

const _kTypeOptions = [
  'All Transfers',
  'Inbound',
  'Outbound',
  'Internal Sweep',
  'External Transfer',
  'Automated Batch',
  'Treasury Outbound',
];

class _HistoryTab extends ConsumerStatefulWidget {
  const _HistoryTab();

  @override
  ConsumerState<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends ConsumerState<_HistoryTab> {
  List<dynamic> _all = [];
  bool _loading = true;
  String? _error;

  // Filters
  final _searchCtrl = TextEditingController();
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 30));
  DateTime _endDate = DateTime.now();
  String _type = 'All Transfers';

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiClient.fetchTransactionHistory(
        auth.token!,
        isCompany: auth.isCompany,
        params: {
          'start_date': DateFormat('yyyy-MM-dd').format(_startDate),
          'end_date': DateFormat('yyyy-MM-dd').format(_endDate),
        },
      );
      if (mounted) setState(() { _all = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<dynamic> get _filtered {
    final q = _searchCtrl.text.trim().toLowerCase();
    return _all.where((item) {
      final m = item as Map<String, dynamic>;
      final name = (m['name'] ?? m['description'] ?? m['type'] ?? '').toString().toLowerCase();
      final typeMatch = _type == 'All Transfers' ||
          (m['type'] ?? m['transaction_type'] ?? '').toString().toLowerCase() ==
              _type.toLowerCase();
      return (q.isEmpty || name.contains(q)) && typeMatch;
    }).toList();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.card,
          ),
        ),
        child: child!,
      ),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(picked)) _endDate = picked;
      } else {
        _endDate = picked;
        if (_startDate.isAfter(picked)) _startDate = picked;
      }
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Search bar
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      style: const TextStyle(color: AppColors.text, fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'Search transactions...',
                        hintStyle: TextStyle(color: AppColors.textMuted, fontSize: 14),
                        prefixIcon: Icon(Icons.search, color: AppColors.textMuted, size: 20),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Date range row
                  Row(
                    children: [
                      Expanded(child: _DateButton(
                        label: 'START DATE',
                        date: _startDate,
                        onTap: () => _pickDate(isStart: true),
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: _DateButton(
                        label: 'END DATE',
                        date: _endDate,
                        onTap: () => _pickDate(isStart: false),
                      )),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Transaction type filter
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('TRANSACTION TYPE',
                                  style: TextStyle(
                                      color: AppColors.textMuted,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.8)),
                              const SizedBox(height: 4),
                              Text(_type,
                                  style: const TextStyle(
                                      color: AppColors.text,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _showTypeFilter(context),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: AppColors.input,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.tune,
                                color: AppColors.accent, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Section header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Recent Activity',
                          style: TextStyle(
                              color: AppColors.text,
                              fontSize: 18,
                              fontWeight: FontWeight.w700)),
                      GestureDetector(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: const Text('CSV export coming soon.',
                                  style: TextStyle(color: AppColors.text)),
                              backgroundColor: AppColors.card,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          );
                        },
                        child: const Text('DOWNLOAD CSV',
                            style: TextStyle(
                                color: AppColors.accent,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),

          // Transaction list / states
          if (_loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.accent)),
            )
          else if (_error != null)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ErrorBanner(message: _error!),
                    const SizedBox(height: 12),
                    TextButton(onPressed: _load,
                        child: const Text('Retry', style: TextStyle(color: AppColors.accent))),
                  ],
                ),
              ),
            )
          else if (items.isEmpty)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.receipt_long_outlined, color: AppColors.textMuted, size: 40),
                    SizedBox(height: 12),
                    Text('No transactions found.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              sliver: SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) =>
                    _TransactionCard(item: items[i] as Map<String, dynamic>),
              ),
            ),
        ],
      ),
    );
  }

  void _showTypeFilter(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 16),
              decoration: BoxDecoration(
                  color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Transaction Type',
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 8),
            ..._kTypeOptions.map((opt) => ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              title: Text(opt, style: TextStyle(
                color: _type == opt ? AppColors.accent : AppColors.text,
                fontWeight: _type == opt ? FontWeight.w600 : FontWeight.w400,
                fontSize: 14,
              )),
              trailing: _type == opt
                  ? const Icon(Icons.check, color: AppColors.accent, size: 18)
                  : null,
              onTap: () {
                setState(() => _type = opt);
                Navigator.pop(context);
              },
            )),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Transaction card
// ─────────────────────────────────────────────────────────────────────────────

class _TransactionCard extends StatelessWidget {
  final Map<String, dynamic> item;
  const _TransactionCard({required this.item});

  String get _name =>
      item['name']?.toString() ??
      item['description']?.toString() ??
      item['type']?.toString() ??
      '—';

  String get _typeLabel =>
      item['transaction_type']?.toString() ??
      item['type']?.toString() ??
      item['category']?.toString() ??
      '—';

  String get _dateLabel {
    final raw = item['created_at']?.toString() ?? item['date']?.toString() ?? '';
    if (raw.length >= 10) {
      try {
        final d = DateTime.parse(raw);
        return DateFormat('MMM dd').format(d);
      } catch (_) {}
      return raw.substring(0, 10);
    }
    return raw;
  }

  String get _status =>
      (item['status']?.toString() ?? '').toUpperCase();

  double? get _amount {
    final v = item['amount'] ?? item['value'];
    return double.tryParse(v?.toString() ?? '');
  }

  String get _currency =>
      item['currency']?.toString() ?? item['ccy']?.toString() ?? 'USD';

  bool get _isPositive {
    final direction = item['direction']?.toString().toLowerCase() ??
        item['flow']?.toString().toLowerCase() ?? '';
    if (direction == 'inbound' || direction == 'credit') return true;
    if (direction == 'outbound' || direction == 'debit') return false;
    return (_amount ?? 0) >= 0;
  }

  IconData get _icon {
    final type = _typeLabel.toLowerCase();
    if (type.contains('inbound') || type.contains('sweep') && _isPositive) {
      return Icons.south_west;
    }
    if (type.contains('outbound') || type.contains('external')) return Icons.north_east;
    if (type.contains('batch') || type.contains('payroll') || type.contains('automated')) {
      return Icons.payments_outlined;
    }
    if (_status == 'PENDING') return Icons.hourglass_empty_outlined;
    return _isPositive ? Icons.south_west : Icons.north_east;
  }

  Color get _iconBg {
    if (_status == 'PENDING') return AppColors.error.withValues(alpha: 0.12);
    return AppColors.input;
  }

  Color get _iconColor {
    if (_status == 'PENDING') return AppColors.error;
    return _isPositive ? AppColors.success : AppColors.textMuted;
  }

  @override
  Widget build(BuildContext context) {
    final amt = _amount;
    final amtStr = amt != null
        ? '${_isPositive ? '+' : '-'}\$${amt.abs().toStringAsFixed(2)}'
        : (item['amount']?.toString() ?? '—');

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, color: _iconColor, size: 20),
          ),
          const SizedBox(width: 14),

          // Name + subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_name,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 3),
                Text('$_dateLabel • $_typeLabel',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Amount + status
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                amtStr,
                style: TextStyle(
                    color: _isPositive ? AppColors.success : AppColors.text,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
              const SizedBox(height: 5),
              if (_status.isNotEmpty) _StatusBadge(status: _status),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  Color get _bg => switch (status) {
        'SETTLED' => AppColors.textMuted.withValues(alpha: 0.15),
        'COMPLETE' || 'COMPLETED' => AppColors.accent.withValues(alpha: 0.12),
        'PENDING' => AppColors.warning.withValues(alpha: 0.12),
        'FAILED' || 'REJECTED' => AppColors.error.withValues(alpha: 0.12),
        _ => AppColors.input,
      };

  Color get _fg => switch (status) {
        'SETTLED' => AppColors.textMuted,
        'COMPLETE' || 'COMPLETED' => AppColors.accent,
        'PENDING' => AppColors.warning,
        'FAILED' || 'REJECTED' => AppColors.error,
        _ => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _fg.withValues(alpha: 0.3)),
      ),
      child: Text(status,
          style: TextStyle(
              color: _fg,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Date button
// ─────────────────────────────────────────────────────────────────────────────

class _DateButton extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DateButton({required this.label, required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7)),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 14, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(DateFormat('MMM dd, yyyy').format(date),
                    style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom navigation
// ─────────────────────────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final VoidCallback onSendNow;
  final VoidCallback onConvert;
  final VoidCallback onAccount;

  const _BottomNav({
    required this.onSendNow,
    required this.onConvert,
    required this.onAccount,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.send_outlined, label: 'SEND NOW',
                  selected: false, onTap: onSendNow),
              _NavItem(icon: Icons.show_chart, label: 'CONVERT',
                  selected: false, onTap: onConvert),
              const _NavItem(icon: Icons.account_balance_outlined,
                  label: 'TREASURY', selected: true, onTap: null),
              _NavItem(icon: Icons.person_outline, label: 'ACCOUNT',
                  selected: false, onTap: onAccount),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: 0.4)),
          ],
        ),
      ),
    );
  }
}
