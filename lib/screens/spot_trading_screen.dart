import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/error_banner.dart';
import '../widgets/gw_app_header.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Currency metadata helpers
// ─────────────────────────────────────────────────────────────────────────────

const _kFiatCurrencies = {'USD', 'EUR', 'GBP', 'CHF', 'AED', 'SGD'};
const _kCryptoCurrencies = {'BTC', 'ETH', 'USDT', 'USDC', 'SOL', 'BNB', 'XRP', 'ADA', 'DOT'};

bool _isFiat(String ccy) => _kFiatCurrencies.contains(ccy.toUpperCase());

Color _ccyColor(String ccy) => switch (ccy.toUpperCase()) {
      'BTC' => const Color(0xFFF7931A),
      'ETH' => const Color(0xFF627EEA),
      'SOL' => const Color(0xFF9945FF),
      'BNB' => const Color(0xFFF3BA2F),
      'USDT' || 'USDC' => const Color(0xFF26A17B),
      'XRP' => const Color(0xFF00AAE4),
      'ADA' => const Color(0xFF0033AD),
      'DOT' => const Color(0xFFE6007A),
      'USD' => const Color(0xFF22C55E),
      'EUR' => const Color(0xFF6366F1),
      'GBP' => const Color(0xFF3B82F6),
      _ => AppColors.textMuted,
    };

String _ccySymbol(String ccy) => switch (ccy.toUpperCase()) {
      'BTC' => '₿',
      'ETH' => 'Ξ',
      'SOL' => '◎',
      'BNB' => 'B',
      'USDT' || 'USDC' => 'T',
      'XRP' => 'X',
      'USD' => '\$',
      'EUR' => '€',
      'GBP' => '£',
      _ => ccy.isNotEmpty ? ccy[0] : '?',
    };

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────

class SpotTradingScreen extends ConsumerStatefulWidget {
  const SpotTradingScreen({super.key});

  @override
  ConsumerState<SpotTradingScreen> createState() => _SpotTradingScreenState();
}

class _SpotTradingScreenState extends ConsumerState<SpotTradingScreen>
    with SingleTickerProviderStateMixin {
  // ── Data ─────────────────────────────────────────────────────────────────
  List<dynamic> _markets = [];
  Map<String, dynamic>? _account;
  List<dynamic> _history = [];
  bool _marketsLoading = true;
  bool _historyLoading = false;
  String? _error;

  // ── Trade form ────────────────────────────────────────────────────────────
  bool _isBuyMode = true; // Buy = send fiat, receive crypto
  String _sendCcy = 'USD';
  String _receiveCcy = 'BTC';
  final _amtCtrl = TextEditingController();
  Map<String, dynamic>? _rfq; // current quote
  bool _gettingQuote = false;
  bool _executing = false;
  String? _tradeError;

  // ── Tabs ──────────────────────────────────────────────────────────────────
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _tabCtrl.addListener(() {
      if (_tabCtrl.index == 1 && _history.isEmpty) _loadHistory();
    });
    _load();
  }

  @override
  void dispose() {
    _amtCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  // ── Network ───────────────────────────────────────────────────────────────

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    setState(() { _marketsLoading = true; _error = null; });
    try {
      final results = await Future.wait([
        ApiClient.fetchTradingMarkets(auth.token!, isCompany: auth.isCompany),
        ApiClient.fetchTradingAccount(auth.token!, isCompany: auth.isCompany),
      ]);
      if (!mounted) return;
      final markets = results[0] as List<dynamic>;
      final account = results[1] as Map<String, dynamic>;
      // Seed the currency lists from live market data
      final ccys = _extractCurrencies(markets);
      setState(() {
        _markets = markets;
        _account = account;
        _marketsLoading = false;
        if (!ccys.contains(_sendCcy)) _sendCcy = ccys.first;
        if (!ccys.contains(_receiveCcy)) {
          _receiveCcy = ccys.length > 1 ? ccys[1] : ccys.first;
        }
      });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _marketsLoading = false; });
    }
  }

  Future<void> _loadHistory() async {
    final auth = ref.read(authProvider);
    setState(() => _historyLoading = true);
    try {
      final data = await ApiClient.fetchTradingHistory(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _history = data; _historyLoading = false; });
    } catch (_) {
      if (mounted) setState(() => _historyLoading = false);
    }
  }

  Future<void> _getQuote() async {
    final rawAmt = _amtCtrl.text.replaceAll(',', '.').trim();
    final amount = double.tryParse(rawAmt) ?? 0;
    if (amount <= 0) {
      setState(() => _tradeError = 'Enter a valid amount.');
      return;
    }
    final auth = ref.read(authProvider);
    setState(() { _rfq = null; _tradeError = null; _gettingQuote = true; });
    try {
      final quote = await ApiClient.requestRfq(auth.token!, {
        'buy_currency': _receiveCcy,
        'sell_currency': _sendCcy,
        'sell_quantity': amount,
      });
      if (mounted) setState(() { _rfq = quote; _gettingQuote = false; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _tradeError = e.toString().replaceFirst('Exception: ', '');
          _gettingQuote = false;
        });
      }
    }
  }

  Future<void> _executeTrade() async {
    if (_rfq == null) return;
    final auth = ref.read(authProvider);
    setState(() { _executing = true; _tradeError = null; });
    try {
      await ApiClient.executeTrade(auth.token!, {'rfq_id': _rfq!['rfq_id']});
      if (!mounted) return;
      setState(() { _rfq = null; _executing = false; _amtCtrl.clear(); });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(children: [
            Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
            SizedBox(width: 8),
            Text('Trade executed successfully!', style: TextStyle(color: AppColors.text)),
          ]),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      _loadHistory();
    } catch (e) {
      if (mounted) {
        setState(() {
          _tradeError = e.toString().replaceFirst('Exception: ', '');
          _executing = false;
        });
      }
    }
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  List<String> _extractCurrencies(List<dynamic> markets) {
    final ccys = <String>{..._kFiatCurrencies, ..._kCryptoCurrencies};
    for (final m in markets) {
      final sym = (m as Map<String, dynamic>)['symbol']?.toString() ?? '';
      if (sym.length >= 6) {
        ccys.add(sym.substring(0, sym.length - 4).toUpperCase());
        ccys.add(sym.substring(sym.length - 4).toUpperCase());
      }
      final base = m['base_currency']?.toString().toUpperCase();
      final quote = m['quote_currency']?.toString().toUpperCase();
      if (base != null) ccys.add(base);
      if (quote != null) ccys.add(quote);
    }
    return ccys.toList()..sort();
  }

  double? _balanceFor(String ccy) {
    if (_account == null) return null;
    // Try common account shapes
    final balances = _account!['balances'];
    if (balances is Map) {
      final v = balances[ccy] ?? balances[ccy.toUpperCase()];
      if (v != null) return double.tryParse(v.toString());
    }
    if (balances is List) {
      for (final b in balances) {
        if (b is Map && (b['currency'] ?? b['asset']) == ccy) {
          return double.tryParse((b['balance'] ?? b['amount'] ?? '0').toString());
        }
      }
    }
    return null;
  }

  String _formatBalance(double? v) {
    if (v == null) return '';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(2)}K';
    return v.toStringAsFixed(2);
  }

  void _swapCurrencies() {
    setState(() {
      final tmp = _sendCcy;
      _sendCcy = _receiveCcy;
      _receiveCcy = tmp;
      _rfq = null;
    });
  }

  void _onBuySellToggle(bool isBuy) {
    if (_isBuyMode == isBuy) return;
    setState(() {
      _isBuyMode = isBuy;
      _rfq = null;
      _tradeError = null;
      // Enforce convention: Buy → fiat send, Sell → crypto send
      if (isBuy && !_isFiat(_sendCcy)) _swapCurrencies();
      if (!isBuy && _isFiat(_sendCcy)) _swapCurrencies();
    });
  }

  // ── Market rate from market list ──────────────────────────────────────────

  double? _spotRateFrom(String sell, String buy) {
    for (final m in _markets) {
      final map = m as Map<String, dynamic>;
      final sym = map['symbol']?.toString().toUpperCase() ?? '';
      final price = double.tryParse(map['price']?.toString() ?? '');
      if (price == null) continue;
      if (sym == '$buy$sell') return 1 / price;
      if (sym == '$sell$buy') return price;
    }
    return null;
  }

  String _receiveEstimate() {
    if (_rfq != null) {
      final qty = _rfq!['buy_quantity'];
      return qty?.toString() ?? '—';
    }
    final rawAmt = _amtCtrl.text.replaceAll(',', '.').trim();
    final amount = double.tryParse(rawAmt);
    if (amount == null || amount == 0) return '—';
    final rate = _spotRateFrom(_sendCcy, _receiveCcy);
    if (rate == null) return '—';
    return (amount * rate).toStringAsFixed(6);
  }

  String _rateLabel() {
    if (_rfq != null) {
      final rate = _rfq!['rate'];
      if (rate != null) return '1 $_receiveCcy = $rate $_sendCcy';
    }
    final rate = _spotRateFrom(_sendCcy, _receiveCcy);
    if (rate != null && rate > 0) {
      return '1 $_receiveCcy = ${(1 / rate).toStringAsFixed(2)} $_sendCcy';
    }
    return '';
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const GwAppHeader(),
      bottomNavigationBar: _buildBottomNav(context),
      body: _marketsLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : RefreshIndicator(
              color: AppColors.accent,
              onRefresh: _load,
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_error != null) ...[
                            ErrorBanner(message: _error!),
                            const SizedBox(height: 12),
                          ],
                          // Buy / Sell toggle
                          _BuySellToggle(
                            isBuy: _isBuyMode,
                            onChanged: _onBuySellToggle,
                          ),
                          const SizedBox(height: 16),

                          // Trade panel
                          _TradePanel(
                            isBuy: _isBuyMode,
                            sendCcy: _sendCcy,
                            receiveCcy: _receiveCcy,
                            amtCtrl: _amtCtrl,
                            balance: _balanceFor(_sendCcy),
                            receiveEstimate: _receiveEstimate(),
                            rateLabel: _rateLabel(),
                            rfq: _rfq,
                            tradeError: _tradeError,
                            gettingQuote: _gettingQuote,
                            executing: _executing,
                            availableCurrencies: _extractCurrencies(_markets),
                            onSendCcyChanged: (v) => setState(() { _sendCcy = v; _rfq = null; }),
                            onReceiveCcyChanged: (v) => setState(() { _receiveCcy = v; _rfq = null; }),
                            onSwap: _swapCurrencies,
                            onGetQuote: _getQuote,
                            onExecute: _executeTrade,
                            formatBalance: _formatBalance,
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),
                  ),

                  // Tab bar — pinned
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabBarDelegate(
                      TabBar(
                        controller: _tabCtrl,
                        indicatorColor: AppColors.accent,
                        indicatorWeight: 2,
                        labelColor: AppColors.text,
                        unselectedLabelColor: AppColors.textMuted,
                        labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
                        tabs: const [
                          Tab(text: 'Market Trends'),
                          Tab(text: 'Trade History'),
                        ],
                      ),
                    ),
                  ),

                  // Tab content
                  SliverFillRemaining(
                    child: TabBarView(
                      controller: _tabCtrl,
                      children: [
                        _MarketTrendsTab(markets: _markets),
                        _TradeHistoryTab(history: _history, loading: _historyLoading),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NavItem(icon: Icons.send_outlined, label: 'SEND NOW', selected: false,
                  onTap: () => context.go('/transactions')),
              const _NavItem(icon: Icons.show_chart, label: 'CONVERT', selected: true, onTap: null),
              _NavItem(icon: Icons.account_balance_outlined, label: 'TREASURY', selected: false,
                  onTap: () => context.go('/treasury')),
              _NavItem(icon: Icons.person_outline, label: 'ACCOUNT', selected: false,
                  onTap: () => context.go('/account')),
            ],
          ),
        ),
      ),
    );
  }

}

// ─────────────────────────────────────────────────────────────────────────────
// Buy / Sell toggle
// ─────────────────────────────────────────────────────────────────────────────

class _BuySellToggle extends StatelessWidget {
  final bool isBuy;
  final void Function(bool) onChanged;

  const _BuySellToggle({required this.isBuy, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _ToggleTab(label: 'Buy', selected: isBuy, onTap: () => onChanged(true)),
          _ToggleTab(label: 'Sell', selected: !isBuy, onTap: () => onChanged(false)),
        ],
      ),
    );
  }
}

class _ToggleTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.bg : AppColors.textMuted,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Trade panel
// ─────────────────────────────────────────────────────────────────────────────

class _TradePanel extends StatelessWidget {
  final bool isBuy;
  final String sendCcy;
  final String receiveCcy;
  final TextEditingController amtCtrl;
  final double? balance;
  final String receiveEstimate;
  final String rateLabel;
  final Map<String, dynamic>? rfq;
  final String? tradeError;
  final bool gettingQuote;
  final bool executing;
  final List<String> availableCurrencies;
  final void Function(String) onSendCcyChanged;
  final void Function(String) onReceiveCcyChanged;
  final VoidCallback onSwap;
  final VoidCallback onGetQuote;
  final VoidCallback onExecute;
  final String Function(double?) formatBalance;

  const _TradePanel({
    required this.isBuy,
    required this.sendCcy,
    required this.receiveCcy,
    required this.amtCtrl,
    required this.balance,
    required this.receiveEstimate,
    required this.rateLabel,
    required this.rfq,
    required this.tradeError,
    required this.gettingQuote,
    required this.executing,
    required this.availableCurrencies,
    required this.onSendCcyChanged,
    required this.onReceiveCcyChanged,
    required this.onSwap,
    required this.onGetQuote,
    required this.onExecute,
    required this.formatBalance,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (tradeError != null) ...[
            ErrorBanner(message: tradeError!),
            const SizedBox(height: 14),
          ],

          // ── YOU SEND ────────────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('YOU SEND',
                  style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8)),
              if (balance != null)
                Text('Balance: ${formatBalance(balance)} $sendCcy',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 10),
          _AmountRow(
            controller: amtCtrl,
            currency: sendCcy,
            currencies: availableCurrencies,
            onCurrencyChanged: onSendCcyChanged,
            editable: true,
          ),
          const SizedBox(height: 6),
          Text(
            amtCtrl.text.isNotEmpty
                ? '≈ ${amtCtrl.text.replaceAll(',', '.')} $sendCcy'
                : '≈ 0.00 $sendCcy',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),

          // ── Swap button ─────────────────────────────────────────────────
          const SizedBox(height: 14),
          Center(
            child: GestureDetector(
              onTap: onSwap,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.input,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.border, width: 1.5),
                ),
                child: const Icon(Icons.swap_vert,
                    color: AppColors.accent, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 14),

          // ── YOU RECEIVE ─────────────────────────────────────────────────
          const Text('YOU RECEIVE',
              style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8)),
          const SizedBox(height: 10),
          _AmountRow(
            controller: null,
            displayValue: receiveEstimate,
            currency: receiveCcy,
            currencies: availableCurrencies,
            onCurrencyChanged: onReceiveCcyChanged,
            editable: false,
          ),
          if (rateLabel.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(rateLabel,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],

          // ── Action button ────────────────────────────────────────────────
          const SizedBox(height: 20),
          if (rfq == null)
            _GradientButton(
              label: gettingQuote ? 'Fetching quote…' : 'Get Quote',
              loading: gettingQuote,
              onPressed: gettingQuote ? null : onGetQuote,
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Quote summary
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.input,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      _QuoteLine(
                          label: 'You sell',
                          value: '${rfq!['sell_quantity']} ${rfq!['sell_currency']}'),
                      const SizedBox(height: 6),
                      _QuoteLine(
                          label: 'You receive',
                          value: '${rfq!['buy_quantity']} ${rfq!['buy_currency']}'),
                      const SizedBox(height: 6),
                      _QuoteLine(
                          label: 'Rate',
                          value: rfq!['rate']?.toString() ?? '—'),
                      if (rfq!['expiry_time'] != null) ...[
                        const SizedBox(height: 6),
                        _QuoteLine(
                            label: 'Expires',
                            value: rfq!['expiry_time'].toString()),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _GradientButton(
                  label: executing ? 'Executing…' : 'Confirm & Execute',
                  loading: executing,
                  onPressed: executing ? null : onExecute,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: executing ? null : onGetQuote,
                  child: const Text('Refresh quote',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  final TextEditingController? controller;
  final String? displayValue;
  final String currency;
  final List<String> currencies;
  final void Function(String) onCurrencyChanged;
  final bool editable;

  const _AmountRow({
    this.controller,
    this.displayValue,
    required this.currency,
    required this.currencies,
    required this.onCurrencyChanged,
    required this.editable,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: editable
              ? TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[\d.,]')),
                  ],
                  style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w700),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0,00',
                    hintStyle: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 28,
                        fontWeight: FontWeight.w700),
                    contentPadding: EdgeInsets.zero,
                    isDense: true,
                  ),
                )
              : Text(
                  displayValue ?? '—',
                  style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 28,
                      fontWeight: FontWeight.w700),
                ),
        ),
        const SizedBox(width: 12),
        _CurrencyPill(
          currency: currency,
          currencies: currencies,
          onChanged: onCurrencyChanged,
        ),
      ],
    );
  }
}

// Currency pill with icon + code + dropdown
class _CurrencyPill extends StatelessWidget {
  final String currency;
  final List<String> currencies;
  final void Function(String) onChanged;

  const _CurrencyPill({
    required this.currency,
    required this.currencies,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.input,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _CcyIcon(currency: currency, size: 24),
            const SizedBox(width: 8),
            Text(currency,
                style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w600,
                    fontSize: 14)),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down,
                color: AppColors.textMuted, size: 16),
          ],
        ),
      ),
    );
  }

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _CurrencyPicker(
          currencies: currencies,
          selected: currency,
          onSelected: (v) { Navigator.pop(context); onChanged(v); }),
    );
  }
}

class _CcyIcon extends StatelessWidget {
  final String currency;
  final double size;

  const _CcyIcon({required this.currency, this.size = 28});

  @override
  Widget build(BuildContext context) {
    final color = _ccyColor(currency);
    final symbol = _ccySymbol(currency);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Text(symbol,
          style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: size * 0.46)),
    );
  }
}

class _CurrencyPicker extends StatelessWidget {
  final List<String> currencies;
  final String selected;
  final void Function(String) onSelected;

  const _CurrencyPicker({
    required this.currencies,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Handle
        Container(
          width: 36,
          height: 4,
          margin: const EdgeInsets.only(top: 12, bottom: 16),
          decoration: BoxDecoration(
              color: AppColors.border, borderRadius: BorderRadius.circular(2)),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text('Select currency',
                style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(height: 12),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            itemCount: currencies.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: AppColors.border),
            itemBuilder: (_, i) {
              final c = currencies[i];
              final isSelected = c == selected;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: _CcyIcon(currency: c, size: 32),
                title: Text(c,
                    style: TextStyle(
                        color: isSelected ? AppColors.accent : AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                subtitle: Text(
                    _isFiat(c) ? 'Fiat currency' : 'Crypto asset',
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 11)),
                trailing: isSelected
                    ? const Icon(Icons.check, color: AppColors.accent, size: 18)
                    : null,
                onTap: () => onSelected(c),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _GradientButton extends StatelessWidget {
  final String label;
  final bool loading;
  final VoidCallback? onPressed;

  const _GradientButton({
    required this.label,
    this.loading = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: onPressed == null ? 0.5 : 1.0,
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF7B6FE8), Color(0xFF5A8DEE)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          alignment: Alignment.center,
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child:
                      CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
              : Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

class _QuoteLine extends StatelessWidget {
  final String label;
  final String value;
  const _QuoteLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Text(label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      const Spacer(),
      Text(value,
          style: const TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w600,
              fontSize: 12)),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Market Trends tab
// ─────────────────────────────────────────────────────────────────────────────

class _MarketTrendsTab extends StatelessWidget {
  final List<dynamic> markets;
  const _MarketTrendsTab({required this.markets});

  @override
  Widget build(BuildContext context) {
    if (markets.isEmpty) {
      return const Center(
        child: Text('No market data available.',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: markets.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _MarketRow(market: markets[i] as Map<String, dynamic>),
    );
  }
}

class _MarketRow extends StatelessWidget {
  final Map<String, dynamic> market;
  const _MarketRow({required this.market});

  @override
  Widget build(BuildContext context) {
    final sym = market['symbol']?.toString() ?? '';
    // Parse pair from symbol (e.g. BTCUSDT → BTC / USDT)
    final baseCcy = market['base_currency']?.toString().toUpperCase() ??
        (sym.length >= 6 ? sym.substring(0, sym.length - 4).toUpperCase() : sym);
    final quoteCcy = market['quote_currency']?.toString().toUpperCase() ??
        (sym.length >= 6 ? sym.substring(sym.length - 4).toUpperCase() : 'USD');
    final pairLabel = '$baseCcy / $quoteCcy';
    final coinName = market['name']?.toString() ?? _coinName(baseCcy);
    final price = double.tryParse(market['price']?.toString() ?? '');
    final priceStr = price != null
        ? price >= 1
            ? price.toStringAsFixed(2)
            : price.toStringAsFixed(6)
        : (market['price']?.toString() ?? '—');
    final change = double.tryParse(
        (market['change_24h'] ?? market['price_change_percent'] ?? market['change'])
            ?.toString() ?? '');
    final isPos = (change ?? 0) >= 0;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          // Coin icon
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.input,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: _CcyIcon(currency: baseCcy, size: 28)),
          ),
          const SizedBox(width: 14),
          // Pair info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(pairLabel,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 14)),
                const SizedBox(height: 2),
                Text(coinName,
                    style: const TextStyle(
                        color: AppColors.textMuted, fontSize: 12)),
              ],
            ),
          ),
          // Price + change
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(priceStr,
                  style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
              const SizedBox(height: 2),
              if (change != null)
                Text(
                  '${isPos ? '+' : ''}${change.toStringAsFixed(2)}%',
                  style: TextStyle(
                      color: isPos ? AppColors.success : AppColors.error,
                      fontWeight: FontWeight.w500,
                      fontSize: 12),
                ),
            ],
          ),
        ],
      ),
    );
  }

  static String _coinName(String ccy) => switch (ccy.toUpperCase()) {
        'BTC' => 'Bitcoin',
        'ETH' => 'Ethereum',
        'SOL' => 'Solana',
        'BNB' => 'Binance Coin',
        'USDT' => 'Tether',
        'USDC' => 'USD Coin',
        'XRP' => 'XRP',
        'ADA' => 'Cardano',
        'DOT' => 'Polkadot',
        _ => ccy,
      };
}

// ─────────────────────────────────────────────────────────────────────────────
// Trade History tab
// ─────────────────────────────────────────────────────────────────────────────

class _TradeHistoryTab extends StatelessWidget {
  final List<dynamic> history;
  final bool loading;

  const _TradeHistoryTab({required this.history, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.accent));
    }
    if (history.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined,
                color: AppColors.textMuted, size: 40),
            SizedBox(height: 12),
            Text('No trade history yet.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          ],
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: history.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final t = history[i] as Map<String, dynamic>;
        final side = t['side']?.toString().toUpperCase() ?? 'BUY';
        final isBuy = side == 'BUY';
        final baseCcy = t['buy_currency']?.toString().toUpperCase() ??
            t['symbol']?.toString().substring(0, 3).toUpperCase() ?? '—';
        final quoteCcy = t['sell_currency']?.toString().toUpperCase() ?? 'USD';
        final amount = t['buy_quantity'] ?? t['quantity'] ?? '—';
        final rate = t['rate'] ?? t['price'] ?? '—';
        final createdAt = t['created_at']?.toString() ?? '';

        return Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: isBuy
                      ? AppColors.success.withValues(alpha: 0.12)
                      : AppColors.error.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isBuy ? Icons.arrow_downward : Icons.arrow_upward,
                  color: isBuy ? AppColors.success : AppColors.error,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isBuy ? 'Bought $baseCcy' : 'Sold $baseCcy',
                        style: const TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    const SizedBox(height: 2),
                    Text(createdAt.length >= 10 ? createdAt.substring(0, 10) : createdAt,
                        style: const TextStyle(
                            color: AppColors.textMuted, fontSize: 12)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('$amount $baseCcy',
                      style: TextStyle(
                          color: isBuy ? AppColors.success : AppColors.error,
                          fontWeight: FontWeight.w600,
                          fontSize: 13)),
                  const SizedBox(height: 2),
                  Text('@ $rate $quoteCcy',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Pinned tab bar header delegate
// ─────────────────────────────────────────────────────────────────────────────

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height + 1;
  @override
  double get maxExtent => tabBar.preferredSize.height + 1;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: AppColors.bg,
      child: Column(
        children: [
          tabBar,
          const Divider(height: 1, thickness: 1, color: AppColors.border),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_TabBarDelegate old) => tabBar != old.tabBar;
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom nav item
// ─────────────────────────────────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.accent : AppColors.textMuted;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 4),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight:
                        selected ? FontWeight.w700 : FontWeight.w500,
                    letterSpacing: 0.4)),
          ],
        ),
      ),
    );
  }
}
