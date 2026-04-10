import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() { super.initState(); _load(); }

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
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Transactions'),
        leading: BackButton(onPressed: () => context.go('/home')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Center(child: ErrorBanner(message: _error!))
              : _items.isEmpty
                  ? const Center(child: Text('No transactions.', style: TextStyle(color: AppColors.textMuted)))
                  : RefreshIndicator(
                      color: AppColors.accent,
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final tx = _items[i] as Map<String, dynamic>;
                          final isCredit = (tx['type']?.toString() ?? '').toLowerCase() == 'deposit';
                          return ListTile(
                            leading: Icon(
                              isCredit ? Icons.arrow_downward : Icons.arrow_upward,
                              color: isCredit ? AppColors.success : AppColors.textMuted,
                              size: 20,
                            ),
                            title: Text(tx['type']?.toString() ?? '—',
                                style: const TextStyle(color: AppColors.text, fontSize: 13)),
                            subtitle: Text(tx['created_at']?.toString() ?? '—',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                            trailing: Text(
                              '${tx['amount'] ?? '—'} ${tx['currency'] ?? ''}',
                              style: TextStyle(
                                color: isCredit ? AppColors.success : AppColors.text,
                                fontWeight: FontWeight.w600, fontSize: 13),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
