import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gw_card.dart';
import '../../widgets/error_banner.dart';

class BalanceScreen extends ConsumerStatefulWidget {
  const BalanceScreen({super.key});

  @override
  ConsumerState<BalanceScreen> createState() => _BalanceScreenState();
}

class _BalanceScreenState extends ConsumerState<BalanceScreen> {
  Map<String, dynamic>? _account;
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
      final data = await ApiClient.fetchTradingAccount(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _account = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    if (_error != null) return Center(child: ErrorBanner(message: _error!));

    final balances = (_account?['balances'] as List<dynamic>?) ?? [];
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GwCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Trading Balance', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                const Divider(height: 20),
                if (balances.isEmpty)
                  const Text('No balances available.', style: TextStyle(color: AppColors.textMuted))
                else
                  ...balances.map((b) {
                    final bal = b as Map<String, dynamic>;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(children: [
                        Text(bal['currency']?.toString() ?? '—',
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                        const Spacer(),
                        Text(bal['available']?.toString() ?? '—',
                            style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
                      ]),
                    );
                  }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
