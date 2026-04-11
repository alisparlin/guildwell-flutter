import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_banner.dart';

class BalanceScreen extends ConsumerStatefulWidget {
  const BalanceScreen({super.key});

  @override
  ConsumerState<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends ConsumerState<BalanceScreen> {
  Map<String, dynamic>? _account;
  List<dynamic> _wallets = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiClient.fetchTradingAccount(auth.token!, isCompany: auth.isCompany),
        ApiClient.fetchWallets(auth.token!, isCompany: auth.isCompany),
      ]);
      if (mounted) {
        setState(() {
          _account = results[0] as Map<String, dynamic>;
          _wallets = results[1] as List<dynamic>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    if (_error != null) return Center(child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ErrorBanner(message: _error!),
        const SizedBox(height: 12),
        TextButton(onPressed: _load, child: const Text('Retry', style: TextStyle(color: AppColors.accent))),
      ]),
    ));

    final balances = (_account?['balances'] as List<dynamic>?) ?? [];

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          if (balances.isNotEmpty) ...[
            _SectionHeader(title: 'Trading Balances'),
            const SizedBox(height: 10),
            ...balances.map((b) {
              final bal = b as Map<String, dynamic>;
              final ccy = bal['currency']?.toString() ?? '—';
              final available = bal['available']?.toString() ?? bal['balance']?.toString() ?? '—';
              final total = bal['total']?.toString();
              return _BalanceCard(
                icon: _ccyIcon(ccy),
                iconColor: _ccyColor(ccy),
                currency: ccy,
                available: available,
                total: total,
              );
            }),
            const SizedBox(height: 20),
          ],
          if (_wallets.isNotEmpty) ...[
            _SectionHeader(title: 'Wallets'),
            const SizedBox(height: 10),
            ..._wallets.map((w) {
              final wallet = w as Map<String, dynamic>;
              final ccy = wallet['currency']?.toString() ?? wallet['asset']?.toString() ?? '—';
              final balance = wallet['balance']?.toString() ?? wallet['amount']?.toString() ?? '—';
              final address = wallet['address']?.toString();
              return _WalletCard(
                currency: ccy,
                balance: balance,
                address: address,
              );
            }),
          ],
          if (balances.isEmpty && _wallets.isEmpty)
            const Center(
              child: Padding(
                padding: EdgeInsets.only(top: 60),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.account_balance_wallet_outlined, color: AppColors.textMuted, size: 40),
                  SizedBox(height: 12),
                  Text('No balances available.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  String _ccyIcon(String ccy) => switch (ccy.toUpperCase()) {
        'BTC' => '₿', 'ETH' => 'Ξ', 'SOL' => '◎', 'BNB' => 'B',
        'USDT' || 'USDC' => 'T', 'USD' => '\$', 'EUR' => '€', 'GBP' => '£',
        _ => ccy.isNotEmpty ? ccy[0] : '?',
      };

  Color _ccyColor(String ccy) => switch (ccy.toUpperCase()) {
        'BTC' => const Color(0xFFF7931A),
        'ETH' => const Color(0xFF627EEA),
        'SOL' => const Color(0xFF9945FF),
        'USDT' || 'USDC' => const Color(0xFF26A17B),
        'USD' => AppColors.success,
        'EUR' => const Color(0xFF6366F1),
        _ => AppColors.textMuted,
      };
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) => Text(title,
      style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0));
}

class _BalanceCard extends StatelessWidget {
  final String icon;
  final Color iconColor;
  final String currency;
  final String available;
  final String? total;

  const _BalanceCard({
    required this.icon,
    required this.iconColor,
    required this.currency,
    required this.available,
    this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: iconColor, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(icon, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(currency, style: const TextStyle(color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
              const SizedBox(height: 3),
              Text(available, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 18)),
              if (total != null) ...[
                const SizedBox(height: 2),
                Text('Total: $total', style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
              ],
            ]),
          ),
          const Text('Available', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final String currency;
  final String balance;
  final String? address;

  const _WalletCard({required this.currency, required this.balance, this.address});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(color: AppColors.input, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.textMuted, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(currency, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
              if (address != null) ...[
                const SizedBox(height: 3),
                Text(address!, style: const TextStyle(color: AppColors.textMuted, fontSize: 11), overflow: TextOverflow.ellipsis),
              ],
            ]),
          ),
          Text(balance, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14)),
        ],
      ),
    );
  }
}
