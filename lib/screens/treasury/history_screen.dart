import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_client.dart';
import '../../theme/app_theme.dart';
import '../../widgets/error_banner.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  List<dynamic> _items = [];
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
      final data = await ApiClient.fetchTransactionHistory(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _items = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator(color: AppColors.accent));
    if (_error != null) return Center(child: ErrorBanner(message: _error!));
    if (_items.isEmpty) {
      return const Center(child: Text('No transactions yet.', style: TextStyle(color: AppColors.textMuted)));
    }
    return RefreshIndicator(
      color: AppColors.accent,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (_, i) {
          final item = _items[i] as Map<String, dynamic>;
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            title: Text(item['type']?.toString() ?? '—',
                style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w500)),
            subtitle: Text(item['created_at']?.toString() ?? '—',
                style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
            trailing: Text(item['amount']?.toString() ?? '—',
                style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
          );
        },
      ),
    );
  }
}
