import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gw_card.dart';
import '../../widgets/error_banner.dart';

class SettlementScreen extends ConsumerStatefulWidget {
  const SettlementScreen({super.key});

  @override
  ConsumerState<SettlementScreen> createState() => _SettlementScreenState();
}

class _SettlementScreenState extends ConsumerState<SettlementScreen> {
  List<dynamic> _accounts = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiClient.fetchBankAccounts(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _accounts = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    if (_error != null) return Center(child: ErrorBanner(message: _error!));

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_accounts.isEmpty)
            const Center(child: Text('No bank accounts linked.', style: TextStyle(color: AppColors.textMuted)))
          else
            ..._accounts.map((a) {
              final acc = a as Map<String, dynamic>;
              return GwCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(acc['bank_name']?.toString() ?? '—',
                      style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.text, fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('IBAN: ${acc['iban'] ?? acc['account_number'] ?? '—'}',
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ]),
              );
            }),
        ],
      ),
    );
  }
}
