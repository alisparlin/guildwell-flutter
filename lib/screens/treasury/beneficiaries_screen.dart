import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/gw_card.dart';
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
      child: _items.isEmpty
          ? const Center(child: Text('No beneficiaries added.', style: TextStyle(color: AppColors.textMuted)))
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final b = _items[i] as Map<String, dynamic>;
                return GwCard(
                  child: Row(children: [
                    const CircleAvatar(backgroundColor: AppColors.input, radius: 20,
                        child: Icon(Icons.person_outline, color: AppColors.textMuted, size: 18)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(b['name']?.toString() ?? '—',
                          style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w500, fontSize: 14)),
                      Text(b['email']?.toString() ?? '—',
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ])),
                  ]),
                );
              }),
    );
  }
}
