import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_card.dart';
import '../widgets/gw_button.dart';
import '../widgets/error_banner.dart';

class SpotTradingScreen extends ConsumerStatefulWidget {
  const SpotTradingScreen({super.key});

  @override
  ConsumerState<SpotTradingScreen> createState() => _SpotTradingScreenState();
}

class _SpotTradingScreenState extends ConsumerState<SpotTradingScreen> {
  List<dynamic> _markets = [];
  Map<String, dynamic>? _rfq;
  bool _loading = true;
  bool _executing = false;
  String? _error;
  String _fromCcy = 'USD';
  String _toCcy = 'BTC';
  final _amtCtrl = TextEditingController();

  @override
  void initState() { super.initState(); _loadMarkets(); }

  @override
  void dispose() { _amtCtrl.dispose(); super.dispose(); }

  Future<void> _loadMarkets() async {
    final auth = ref.read(authProvider);
    setState(() { _loading = true; _error = null; });
    try {
      final data = await ApiClient.fetchTradingMarkets(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _markets = data; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _requestQuote() async {
    final auth = ref.read(authProvider);
    setState(() { _rfq = null; _error = null; });
    try {
      final quote = await ApiClient.requestRfq(auth.token!, {
        'buy_currency': _toCcy,
        'sell_currency': _fromCcy,
        'sell_quantity': double.tryParse(_amtCtrl.text) ?? 0,
      });
      if (mounted) setState(() => _rfq = quote);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _executeTrade() async {
    if (_rfq == null) return;
    final auth = ref.read(authProvider);
    setState(() { _executing = true; _error = null; });
    try {
      await ApiClient.executeTrade(auth.token!, {'rfq_id': _rfq!['rfq_id']});
      if (mounted) {
        setState(() { _rfq = null; _executing = false; _amtCtrl.clear(); });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Trade executed successfully!')));
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _executing = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Convert'),
        leading: BackButton(onPressed: () => context.go('/home')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 12)],
                GwCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Request a Quote', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                      const SizedBox(height: 16),
                      Row(children: [
                        Expanded(child: _CurrencyPicker(label: 'Sell', value: _fromCcy,
                            markets: _markets, onChanged: (v) => setState(() => _fromCcy = v))),
                        const Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                            child: Icon(Icons.swap_horiz, color: AppColors.accent)),
                        Expanded(child: _CurrencyPicker(label: 'Buy', value: _toCcy,
                            markets: _markets, onChanged: (v) => setState(() => _toCcy = v))),
                      ]),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _amtCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        style: const TextStyle(color: AppColors.text),
                        decoration: InputDecoration(
                          hintText: 'Amount to sell',
                          hintStyle: const TextStyle(color: AppColors.textMuted),
                          filled: true,
                          fillColor: AppColors.input,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppColors.border)),
                          enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: AppColors.border)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        ),
                      ),
                      const SizedBox(height: 14),
                      GwButton(label: 'Get quote', onPressed: _requestQuote),
                    ],
                  ),
                ),
                if (_rfq != null) ...[
                  const SizedBox(height: 12),
                  GwCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Quote', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                        const Divider(height: 20),
                        _QuoteRow(label: 'Rate', value: _rfq!['rate']?.toString() ?? '—'),
                        _QuoteRow(label: 'You sell', value: '${_rfq!['sell_quantity']} ${_rfq!['sell_currency']}'),
                        _QuoteRow(label: 'You receive', value: '${_rfq!['buy_quantity']} ${_rfq!['buy_currency']}'),
                        _QuoteRow(label: 'Expires', value: _rfq!['expiry_time']?.toString() ?? '—'),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: GwButton(label: 'Execute trade', loading: _executing, onPressed: _executeTrade),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

class _CurrencyPicker extends StatelessWidget {
  final String label;
  final String value;
  final List<dynamic> markets;
  final void Function(String) onChanged;

  const _CurrencyPicker({required this.label, required this.value, required this.markets, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    // Extract unique currencies from markets list
    final currencies = <String>{'USD', 'EUR', 'GBP', 'BTC', 'ETH', 'USDC'};
    for (final m in markets) {
      final market = m as Map<String, dynamic>;
      final sym = market['symbol']?.toString() ?? '';
      if (sym.length >= 6) {
        currencies.add(sym.substring(0, 3));
        currencies.add(sym.substring(3));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        value: currencies.contains(value) ? value : currencies.first,
        dropdownColor: AppColors.card,
        style: const TextStyle(color: AppColors.text, fontSize: 14),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.input,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          isDense: true,
        ),
        items: currencies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    ]);
  }
}

class _QuoteRow extends StatelessWidget {
  final String label;
  final String value;
  const _QuoteRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
      const Spacer(),
      Text(value, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w600, fontSize: 13)),
    ]),
  );
}
