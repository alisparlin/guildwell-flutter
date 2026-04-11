import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_banner.dart';

class BeneficiariesScreen extends ConsumerStatefulWidget {
  const BeneficiariesScreen({super.key});

  @override
  ConsumerState<BeneficiariesScreen> createState() => _BeneficiariesScreenState();
}

class _BeneficiariesScreenState extends ConsumerState<BeneficiariesScreen> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiClient.fetchBeneficiaries(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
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

    if (_items.isEmpty) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.people_outline, color: AppColors.textMuted, size: 40),
        SizedBox(height: 12),
        Text('No beneficiaries added.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
      ]));
    }

    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final b = _items[i] as Map<String, dynamic>;
          final name = b['name']?.toString() ?? b['full_name']?.toString() ?? '—';
          final email = b['email']?.toString() ?? '';
          final bank = b['bank_name']?.toString() ?? '';
          final iban = b['iban']?.toString() ?? b['account_number']?.toString() ?? '';
          final currency = b['currency']?.toString() ?? '';
          final status = (b['status']?.toString() ?? '').toUpperCase();

          return Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppColors.input,
                  child: Text(_initials(name),
                      style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: const TextStyle(
                        color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 14)),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(email, style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 12), overflow: TextOverflow.ellipsis),
                    ],
                    if (bank.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(bank, style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                    ],
                    if (iban.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(iban, style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11), overflow: TextOverflow.ellipsis),
                    ],
                  ]),
                ),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  if (currency.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.input,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(currency, style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11, fontWeight: FontWeight.w700)),
                    ),
                  if (status.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    _dot(status),
                  ],
                ]),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _dot(String status) {
    final color = switch (status) {
      'ACTIVE' || 'VERIFIED' => AppColors.success,
      'PENDING' => AppColors.warning,
      _ => AppColors.textMuted,
    };
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 4),
      Text(status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w600)),
    ]);
  }
}
