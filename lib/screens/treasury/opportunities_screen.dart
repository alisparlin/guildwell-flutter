import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_banner.dart';

class OpportunitiesScreen extends ConsumerStatefulWidget {
  const OpportunitiesScreen({super.key});

  @override
  ConsumerState<OpportunitiesScreen> createState() => _OpportunitiesScreenState();
}

class _OpportunitiesScreenState extends ConsumerState<OpportunitiesScreen> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiClient.fetchOpportunities(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _items = data; _loading = false; });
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

    if (_items.isEmpty) {
      return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.trending_up_outlined, color: AppColors.textMuted, size: 40),
        SizedBox(height: 12),
        Text('No yield opportunities available.', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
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
          final o = _items[i] as Map<String, dynamic>;
          final name = o['name']?.toString() ?? o['title']?.toString() ?? '—';
          final status = (o['status']?.toString() ?? '').toUpperCase();
          final apy = o['apy']?.toString() ?? o['yield']?.toString() ?? o['rate']?.toString();
          final currency = o['currency']?.toString() ?? '';
          final minAmount = o['min_amount']?.toString() ?? o['minimum']?.toString();
          final description = o['description']?.toString() ?? o['details']?.toString() ?? '';

          return Container(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  width: 42, height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.trending_up, color: AppColors.accent, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: const TextStyle(
                      color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14)),
                  if (currency.isNotEmpty)
                    Text(currency, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ])),
                if (apy != null)
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('$apy%', style: const TextStyle(
                        color: AppColors.success, fontWeight: FontWeight.w800, fontSize: 16)),
                    const Text('APY', style: TextStyle(color: AppColors.textMuted, fontSize: 10)),
                  ]),
              ]),
              if (description.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(description, style: const TextStyle(
                    color: AppColors.textMuted, fontSize: 12, height: 1.5)),
              ],
              if (minAmount != null || status.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(children: [
                  if (minAmount != null)
                    Text('Min: $minAmount', style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
                  const Spacer(),
                  if (status.isNotEmpty)
                    _StatusChip(status: status),
                ]),
              ],
            ]),
          );
        },
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  Color get _color => switch (status) {
        'ACTIVE' || 'AVAILABLE' => AppColors.success,
        'PENDING' => AppColors.warning,
        'CLOSED' || 'INACTIVE' => AppColors.textMuted,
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
        child: Text(status, style: TextStyle(
            color: _color, fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 0.4)),
      );
}
