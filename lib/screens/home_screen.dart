import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Map<String, dynamic>? _portfolio;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPortfolio();
  }

  Future<void> _loadPortfolio() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    try {
      final data = await ApiClient.fetchPortfolioSummary(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _portfolio = data; _loading = false; });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final session = auth.session;
    final displayName = session?.user ?? 'User';
    final isCompany = auth.isCompany;
    final canTreasury = session?.canAccessTreasury ?? true;
    final canConvert = session?.canAccessConvert ?? true;
    final canBalance = session?.canSeeBalance ?? true;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Guildwell'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => context.go('/inbox'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => context.go('/account'),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _loadPortfolio,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Welcome
            Text('Welcome, $displayName',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text)),
            const SizedBox(height: 4),
            Text(isCompany ? 'Company account' : 'Client account',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            const SizedBox(height: 20),

            // Balance card
            if (canBalance)
              GwCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Portfolio balance', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const SizedBox(height: 6),
                    _loading
                        ? const SizedBox(height: 28, width: 80,
                            child: LinearProgressIndicator(color: AppColors.accent, backgroundColor: AppColors.border))
                        : Text(
                            _portfolio?['total_balance']?.toString() ?? '—',
                            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.text),
                          ),
                  ],
                ),
              ),
            const SizedBox(height: 12),

            // Quick actions grid
            const Text('Quick actions',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textMuted)),
            const SizedBox(height: 10),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.5,
              children: [
                if (canTreasury)
                  _QuickAction(icon: Icons.account_balance_wallet_outlined, label: 'Treasury', onTap: () => context.go('/treasury')),
                if (canConvert)
                  _QuickAction(icon: Icons.swap_horiz, label: 'Convert', onTap: () => context.go('/spot-trading')),
                _QuickAction(icon: Icons.receipt_long_outlined, label: 'Transactions', onTap: () => context.go('/transactions')),
                _QuickAction(icon: Icons.account_circle_outlined, label: 'Account', onTap: () => context.go('/account')),
                _QuickAction(icon: Icons.inbox_outlined, label: 'Inbox', onTap: () => context.go('/inbox')),
                _QuickAction(icon: Icons.verified_user_outlined, label: 'KYC', onTap: () => context.go('/kyc')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickAction({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.accent, size: 22),
            const Spacer(),
            Text(label, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
