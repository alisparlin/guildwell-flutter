import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_app_header.dart';
import '../widgets/gw_button.dart';
import '../widgets/error_banner.dart';

class TermsScreen extends ConsumerStatefulWidget {
  const TermsScreen({super.key});

  @override
  ConsumerState<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends ConsumerState<TermsScreen> {
  Map<String, dynamic>? _status;
  bool _loading = true;
  bool _accepting = false;
  String? _error;
  String? _acceptError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    setState(() { _loading = true; _error = null; });
    try {
      final s = await ApiClient.fetchTermsStatus(auth.token!, isCompany: auth.isCompany);
      if (mounted) setState(() { _status = s; _loading = false; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  Future<void> _accept() async {
    final version = _status?['terms_version']?.toString() ??
        _status?['version']?.toString() ??
        '1.0';
    final auth = ref.read(authProvider);
    setState(() { _accepting = true; _acceptError = null; });
    try {
      await ApiClient.acceptTerms(auth.token!, version, isCompany: auth.isCompany);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle_outline, color: AppColors.success, size: 16),
              SizedBox(width: 8),
              Text('Terms accepted.', style: TextStyle(color: AppColors.text)),
            ]),
            backgroundColor: AppColors.card,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _acceptError = e.toString().replaceFirst('Exception: ', '');
          _accepting = false;
        });
      }
    }
    if (mounted) setState(() => _accepting = false);
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final accepted = _status?['accepted'] as bool? ??
        _status?['terms_accepted'] as bool? ??
        false;
    final version = _status?['terms_version']?.toString() ??
        _status?['version']?.toString();
    final acceptedAt = _status?['accepted_at']?.toString() ??
        _status?['terms_accepted_at']?.toString();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const GwAppHeader(),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ErrorBanner(message: _error!),
                      const SizedBox(height: 14),
                      TextButton(
                          onPressed: _load,
                          child: const Text('Retry',
                              style: TextStyle(color: AppColors.accent))),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    // Page title
                    const Text('Terms & Conditions',
                        style: TextStyle(
                            color: AppColors.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    const Text(
                        'Review and manage your acceptance of platform terms.',
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                    const SizedBox(height: 20),

                    // Status card
                    _StatusCard(
                      accepted: accepted,
                      version: version,
                      acceptedAt: acceptedAt,
                    ),
                    const SizedBox(height: 20),

                    // All extra fields from status response (non-standard keys)
                    if (_status != null) ...[
                      ..._status!.entries
                          .where((e) => !const {
                                'accepted',
                                'terms_accepted',
                                'terms_version',
                                'version',
                                'accepted_at',
                                'terms_accepted_at',
                              }.contains(e.key))
                          .map((e) => _InfoRow(
                                label: _prettyKey(e.key),
                                value: e.value?.toString() ?? '—',
                              )),
                      if (_status!.keys.any((k) => !const {
                            'accepted',
                            'terms_accepted',
                            'terms_version',
                            'version',
                            'accepted_at',
                            'terms_accepted_at',
                          }.contains(k)))
                        const SizedBox(height: 20),
                    ],

                    // Accept error
                    if (_acceptError != null) ...[
                      ErrorBanner(message: _acceptError!),
                      const SizedBox(height: 12),
                    ],

                    // Action
                    if (!accepted)
                      _AcceptPanel(accepting: _accepting, onAccept: _accept)
                    else
                      _AcceptedBanner(acceptedAt: acceptedAt),
                  ],
                ),
    );
  }

  String _prettyKey(String key) {
    return key.replaceAll('_', ' ').split(' ').map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).join(' ');
  }
}

// ── Status card ───────────────────────────────────────────────────────────────

class _StatusCard extends StatelessWidget {
  final bool accepted;
  final String? version;
  final String? acceptedAt;

  const _StatusCard({
    required this.accepted,
    this.version,
    this.acceptedAt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Header strip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: accepted
                  ? AppColors.success.withValues(alpha: 0.08)
                  : AppColors.warning.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(13)),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accepted
                        ? AppColors.success.withValues(alpha: 0.15)
                        : AppColors.warning.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    accepted ? Icons.verified_outlined : Icons.gavel_outlined,
                    color: accepted ? AppColors.success : AppColors.warning,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      accepted ? 'Terms Accepted' : 'Pending Acceptance',
                      style: TextStyle(
                          color: accepted ? AppColors.success : AppColors.warning,
                          fontWeight: FontWeight.w700,
                          fontSize: 14),
                    ),
                    if (version != null)
                      Text('Version $version',
                          style: const TextStyle(
                              color: AppColors.textMuted, fontSize: 11)),
                  ],
                ),
              ],
            ),
          ),
          // Details
          if (accepted && acceptedAt != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 14, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Text('Accepted on',
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 13)),
                  const Spacer(),
                  Text(
                    acceptedAt!.length >= 10
                        ? acceptedAt!.substring(0, 10)
                        : acceptedAt!,
                    style: const TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w600,
                        fontSize: 13),
                  ),
                ],
              ),
            )
          else if (!accepted)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Text(
                'You must accept the platform Terms & Conditions to access all features.',
                style: TextStyle(
                    color: AppColors.textMuted, fontSize: 13, height: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Accept panel ──────────────────────────────────────────────────────────────

class _AcceptPanel extends StatelessWidget {
  final bool accepting;
  final VoidCallback onAccept;

  const _AcceptPanel({required this.accepting, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Accept Terms',
              style: TextStyle(
                  color: AppColors.text,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          const Text(
            'By accepting, you confirm that you have read and agree to the '
            'platform Terms & Conditions, including all applicable policies '
            'and guidelines governing the use of Guildwell services.',
            style: TextStyle(
                color: AppColors.textMuted, fontSize: 13, height: 1.6),
          ),
          const SizedBox(height: 16),
          GwButton(
              label: 'Accept Terms & Conditions',
              loading: accepting,
              onPressed: onAccept),
        ],
      ),
    );
  }
}

// ── Already-accepted banner ───────────────────────────────────────────────────

class _AcceptedBanner extends StatelessWidget {
  final String? acceptedAt;

  const _AcceptedBanner({this.acceptedAt});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline,
              color: AppColors.success, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'You have already accepted the current version of the Terms & Conditions.',
              style: TextStyle(
                  color: AppColors.success, fontSize: 13, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Info row ──────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w500,
                    fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
