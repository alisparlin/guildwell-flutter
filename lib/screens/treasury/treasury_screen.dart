import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../theme/app_theme.dart';
import 'history_screen.dart';
import 'balance_screen.dart';
import 'settlement_screen.dart';
import 'beneficiaries_screen.dart';
import 'opportunities_screen.dart';

/// Self-contained Treasury screen with an internal TabBar.
/// Pass [initialTab] as one of: 'history', 'balance', 'settlement',
/// 'beneficiaries', 'opportunities'.
class TreasuryScreen extends StatefulWidget {
  final String initialTab;

  const TreasuryScreen({super.key, this.initialTab = 'balance'});

  @override
  State<TreasuryScreen> createState() => _TreasuryScreenState();
}

class _TreasuryScreenState extends State<TreasuryScreen>
    with SingleTickerProviderStateMixin {
  static const _tabs = [
    (label: 'History', key: 'history'),
    (label: 'Balance', key: 'balance'),
    (label: 'Settlement', key: 'settlement'),
    (label: 'Beneficiaries', key: 'beneficiaries'),
    (label: 'Opportunities', key: 'opportunities'),
  ];

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    final initialIndex =
        _tabs.indexWhere((t) => t.key == widget.initialTab).clamp(0, _tabs.length - 1);
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: initialIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Treasury Management'),
        leading: BackButton(onPressed: () => context.go('/home')),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppColors.accent,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          unselectedLabelStyle:
              const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
          tabAlignment: TabAlignment.start,
          tabs: _tabs.map((t) => Tab(text: t.label)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          HistoryScreen(),
          BalanceScreen(),
          SettlementScreen(),
          BeneficiariesScreen(),
          OpportunitiesScreen(),
        ],
      ),
    );
  }
}
