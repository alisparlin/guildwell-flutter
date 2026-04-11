import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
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

    if (_accounts.isEmpty) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.account_balance_outlined, color: AppColors.textMuted, size: 40),
        SizedBox(height: 12),
        Text('No bank accounts linked.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
      ]));
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        itemCount: _accounts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final acc = _accounts[i] as Map<String, dynamic>;
          final bankName = acc['bank_name']?.toString() ?? acc['name']?.toString() ?? '—';
          final iban = acc['iban']?.toString() ?? acc['account_number']?.toString() ?? '';
          final currency = acc['currency']?.toString() ?? '';
          final status = (acc['status']?.toString() ?? '').toUpperCase();
          final country = acc['country']?.toString() ?? '';

          return Container(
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
                  decoration: BoxDecoration(
                    color: AppColors.input,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.account_balance_outlined,
                      color: AppColors.textMuted, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(bankName, style: const TextStyle(
                        color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 3),
                    if (iban.isNotEmpty)
                      Text(_maskIban(iban), style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12)),
                    if (country.isNotEmpty)
                      Text(country, style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (currency.isNotEmpty)
                    Text(currency, style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w600)),
                  if (status.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    _StatusChip(status: status),
                  ],
                ]),
              ],
            ),
          );
        },
      ),
    );
  }

  String _maskIban(String iban) {
    if (iban.length <= 8) return iban;
    return '${iban.substring(0, 4)} •••• ${iban.substring(iban.length - 4)}';
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  Color get _color => switch (status) {
        'ACTIVE' || 'VERIFIED' => AppColors.success,
        'PENDING' => AppColors.warning,
        'INACTIVE' || 'REJECTED' => AppColors.error,
        _ => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _color.withValues(alpha: 0.3)),
        ),
        child: Text(status,
            style: TextStyle(color: _color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
      );
}
