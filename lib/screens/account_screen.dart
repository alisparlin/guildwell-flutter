import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../models/auth_models.dart';
import '../models/client_models.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_app_header.dart';
import '../widgets/gw_button.dart';
import '../widgets/gw_text_field.dart';
import '../widgets/error_banner.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  ClientProfile? _client;
  CompanyProfile? _company;
  KycStatus? _kyc;
  List<ClientProfile> _companyUsers = [];
  bool _loading = true;
  String? _error;
  bool _showAllUsers = false;

  final _curPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _curPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confirmPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final auth = ref.read(authProvider);
    if (!auth.isAuthenticated) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (auth.isCompany) {
        final company = await ApiClient.fetchCompanyProfile(auth.token!);
        final kycData = await ApiClient.fetchKycStatus(auth.token!, isCompany: true);
        final users = await ApiClient.fetchCompanyUsers(auth.token!);
        if (mounted) {
          setState(() {
            _company = company;
            _kyc = KycStatus.fromJson(kycData);
            _companyUsers = users;
            _loading = false;
          });
        }
      } else {
        final client = await ApiClient.fetchClientProfile(auth.token!);
        final kycData = await ApiClient.fetchKycStatus(auth.token!);
        if (mounted) {
          setState(() {
            _client = client;
            _kyc = KycStatus.fromJson(kycData);
            _loading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isCompany = auth.isCompany;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const GwAppHeader(),
      bottomNavigationBar: _BottomNav(
        onSendNow: () => context.go('/transactions'),
        onTrading: () => context.go('/spot-trading'),
        onTreasury: () => context.go('/treasury'),
      ),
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
                            style: TextStyle(color: AppColors.accent)),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: AppColors.accent,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      // ── IDENTITY & STATUS ──────────────────────────────
                      _SectionLabel(text: 'IDENTITY & STATUS'),
                      const SizedBox(height: 10),
                      _IdentityCard(
                        isCompany: isCompany,
                        name: isCompany
                            ? (_company?.legalName ?? '—')
                            : (_client?.displayName ?? '—'),
                        clientType: isCompany
                            ? (_company?.clientTypeName ?? 'Institutional')
                            : (_client?.clientTypeName ?? 'Individual'),
                        kyc: _kyc,
                        onKycTap: () => context.go('/kyc'),
                      ),
                      const SizedBox(height: 22),

                      // ── SECURITY VAULT ─────────────────────────────────
                      _SectionLabel(text: 'SECURITY VAULT'),
                      const SizedBox(height: 10),
                      _SecurityCard(
                        totpEnabled: isCompany
                            ? (_company?.totpEnabled ?? false)
                            : (_client?.totpEnabled ?? false),
                        onPasswordTap: () {
                          _curPwCtrl.clear();
                          _newPwCtrl.clear();
                          _confirmPwCtrl.clear();
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: AppColors.card,
                            shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20))),
                            builder: (_) => _PasswordSheet(
                              curCtrl: _curPwCtrl,
                              newCtrl: _newPwCtrl,
                              confirmCtrl: _confirmPwCtrl,
                              onSubmit: (cur, nw) async {
                                if (isCompany) {
                                  await ApiClient.changeCompanyPassword(
                                      auth.token!,
                                      currentPassword: cur,
                                      newPassword: nw);
                                } else {
                                  await ApiClient.changeClientPassword(
                                      auth.token!,
                                      currentPassword: cur,
                                      newPassword: nw);
                                }
                              },
                            ),
                          );
                        },
                        on2faTap: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: AppColors.card,
                            shape: const RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(20))),
                            builder: (_) => _TwoFaSheet(
                              token: auth.token!,
                              isCompany: isCompany,
                              totpEnabled: isCompany
                                  ? (_company?.totpEnabled ?? false)
                                  : (_client?.totpEnabled ?? false),
                              onChanged: _load,
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 22),

                      // ── AUTHORIZED USERS (company only) ────────────────
                      if (isCompany) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _SectionLabel(text: 'AUTHORIZED USERS'),
                            GestureDetector(
                              onTap: () => showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: AppColors.card,
                                shape: const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.vertical(
                                        top: Radius.circular(20))),
                                builder: (_) => _AddUserSheet(
                                    token: auth.token!, onCreated: _load),
                              ),
                              child: const Text(
                                'ADD NEW',
                                style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _UsersCard(
                          users: _companyUsers,
                          showAll: _showAllUsers,
                          onToggleShowAll: () =>
                              setState(() => _showAllUsers = !_showAllUsers),
                        ),
                      ],
                    ],
                  ),
                ),
    );
  }
}

// ── Section label ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.0,
        ),
      );
}

// ── Identity card ─────────────────────────────────────────────────────────────

class _IdentityCard extends StatelessWidget {
  final bool isCompany;
  final String name;
  final String clientType;
  final KycStatus? kyc;
  final VoidCallback onKycTap;

  const _IdentityCard({
    required this.isCompany,
    required this.name,
    required this.clientType,
    required this.kyc,
    required this.onKycTap,
  });

  @override
  Widget build(BuildContext context) {
    final kycApproved = kyc?.isApproved ?? false;
    final kycLabel = kyc?.friendlyLabel ?? 'Not started';

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top: name + icon
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isCompany
                            ? 'COMPANY INFORMATION'
                            : 'PERSONAL INFORMATION',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        name,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.input,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    isCompany ? Icons.business_outlined : Icons.person_outline,
                    color: AppColors.textMuted,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),

          const Divider(height: 1, thickness: 1, color: AppColors.border),

          // Bottom: client type | kyc status
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              children: [
                // Client type column
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CLIENT TYPE',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        clientType,
                        style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 36, color: AppColors.border),
                // KYC status column
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'KYC STATUS',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            if (kycApproved) ...[
                              const Icon(Icons.check_circle,
                                  color: AppColors.accent, size: 14),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              kycLabel,
                              style: TextStyle(
                                color: kycApproved
                                    ? AppColors.accent
                                    : AppColors.warning,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (!kycApproved && kyc?.notStarted == false) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: onKycTap,
                            child: const Text(
                              'Continue →',
                              style: TextStyle(
                                  color: AppColors.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Security card ─────────────────────────────────────────────────────────────

class _SecurityCard extends StatelessWidget {
  final bool totpEnabled;
  final VoidCallback onPasswordTap;
  final VoidCallback on2faTap;

  const _SecurityCard({
    required this.totpEnabled,
    required this.onPasswordTap,
    required this.on2faTap,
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
          _SecurityRow(
            icon: Icons.lock_reset_outlined,
            iconBg: const Color(0xFF1A2744),
            iconColor: const Color(0xFF7B9FD4),
            title: 'Change password',
            subtitle: 'Update your account password',
            onTap: onPasswordTap,
          ),
          const Divider(height: 1, thickness: 1, color: AppColors.border),
          _SecurityRow(
            icon: Icons.shield_outlined,
            iconBg: const Color(0xFF1A2744),
            iconColor: const Color(0xFF7B9FD4),
            title: '2FA Authentication',
            subtitle: totpEnabled ? 'Enabled & Secure' : 'Not enabled — tap to set up',
            subtitleColor: totpEnabled ? AppColors.accent : AppColors.warning,
            onTap: on2faTap,
            isLast: true,
          ),
        ],
      ),
    );
  }
}

class _SecurityRow extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Color subtitleColor;
  final VoidCallback onTap;
  final bool isLast;

  const _SecurityRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.subtitleColor = AppColors.textMuted,
    required this.onTap,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.vertical(
        top: isLast ? Radius.zero : const Radius.circular(14),
        bottom: isLast ? const Radius.circular(14) : Radius.zero,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w500)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: TextStyle(color: subtitleColor, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}

// ── Users card ────────────────────────────────────────────────────────────────

class _UsersCard extends StatelessWidget {
  final List<ClientProfile> users;
  final bool showAll;
  final VoidCallback onToggleShowAll;

  const _UsersCard(
      {required this.users,
      required this.showAll,
      required this.onToggleShowAll});

  @override
  Widget build(BuildContext context) {
    final visible = showAll ? users : users.take(3).toList();
    final hasMore = users.length > 3;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          if (users.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('No users added yet.',
                  style:
                      TextStyle(color: AppColors.textMuted, fontSize: 13)),
            )
          else ...[
            ...visible.asMap().entries.map((entry) {
              final isLast = entry.key == visible.length - 1 && !hasMore;
              return Column(
                children: [
                  _UserTile(user: entry.value, isLast: isLast),
                  if (!isLast)
                    const Divider(
                        height: 1,
                        thickness: 1,
                        color: AppColors.border,
                        indent: 68),
                ],
              );
            }),
            if (hasMore) ...[
              const Divider(height: 1, thickness: 1, color: AppColors.border),
              GestureDetector(
                onTap: onToggleShowAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Center(
                    child: Text(
                      showAll ? 'SHOW LESS' : 'SHOW MORE',
                      style: const TextStyle(
                        color: AppColors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final ClientProfile user;
  final bool isLast;

  const _UserTile({required this.user, this.isLast = false});

  String get _initials {
    final name = user.displayName.trim();
    final parts = name.split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return user.email[0].toUpperCase();
    if (parts.length == 1) return parts[0][0].toUpperCase();
    return '${parts[0][0]}${parts[parts.length - 1][0]}'.toUpperCase();
  }

  String get _roleLabel {
    return switch (user.userType.toLowerCase()) {
      'ubo' => 'UBO',
      'director' => 'Director',
      'executor' => 'Executor',
      'accountant' => 'Accountant',
      'viewer' => 'Viewer',
      'master' => 'Master',
      _ => user.userType.isNotEmpty ? user.userType : 'User',
    };
  }

  Color get _badgeBg {
    return switch (user.userType.toLowerCase()) {
      'ubo' || 'director' || 'executor' => const Color(0xFF1A2744),
      'accountant' => const Color(0xFF1A2744),
      _ => AppColors.input,
    };
  }

  Color get _badgeText {
    return switch (user.userType.toLowerCase()) {
      'ubo' || 'director' || 'executor' => const Color(0xFF7B9FD4),
      'accountant' => AppColors.warning,
      _ => AppColors.textMuted,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Avatar with online dot
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.input,
                child: Text(
                  _initials,
                  style: const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 14),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color:
                        user.isActive ? AppColors.success : AppColors.textMuted,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.card, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          // Name + role
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.displayName.isNotEmpty ? user.displayName : user.email,
                  style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  style:
                      const TextStyle(color: AppColors.textMuted, fontSize: 12),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Role badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: _badgeBg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Text(
              _roleLabel.toUpperCase(),
              style: TextStyle(
                color: _badgeText,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bottom navigation ─────────────────────────────────────────────────────────

class _BottomNav extends StatelessWidget {
  final VoidCallback onSendNow;
  final VoidCallback onTrading;
  final VoidCallback onTreasury;

  const _BottomNav(
      {required this.onSendNow,
      required this.onTrading,
      required this.onTreasury});

  @override
  Widget build(BuildContext context) {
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
              _NavItem(
                  icon: Icons.send_outlined,
                  label: 'SEND NOW',
                  selected: false,
                  onTap: onSendNow),
              _NavItem(
                  icon: Icons.show_chart,
                  label: 'TRADING',
                  selected: false,
                  onTap: onTrading),
              _NavItem(
                  icon: Icons.account_balance_outlined,
                  label: 'TREASURY',
                  selected: false,
                  onTap: onTreasury),
              const _NavItem(
                  icon: Icons.person,
                  label: 'ACCOUNT',
                  selected: true,
                  onTap: null),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _NavItem(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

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
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight:
                    selected ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Password bottom sheet ─────────────────────────────────────────────────────

class _PasswordSheet extends StatefulWidget {
  final TextEditingController curCtrl;
  final TextEditingController newCtrl;
  final TextEditingController confirmCtrl;
  final Future<void> Function(String cur, String nw) onSubmit;

  const _PasswordSheet({
    required this.curCtrl,
    required this.newCtrl,
    required this.confirmCtrl,
    required this.onSubmit,
  });

  @override
  State<_PasswordSheet> createState() => _PasswordSheetState();
}

class _PasswordSheetState extends State<_PasswordSheet> {
  bool _loading = false;
  String? _error;
  bool _success = false;

  Future<void> _submit() async {
    if (widget.newCtrl.text != widget.confirmCtrl.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await widget.onSubmit(widget.curCtrl.text, widget.newCtrl.text);
      if (mounted) setState(() { _loading = false; _success = true; });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: const Color(0xFF1A2744),
                      borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.lock_reset_outlined,
                      color: Color(0xFF7B9FD4), size: 18),
                ),
                const SizedBox(width: 12),
                const Text('Change password',
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_success) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AppColors.success.withValues(alpha: 0.2))),
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline,
                        color: AppColors.success, size: 16),
                    SizedBox(width: 8),
                    Text('Password updated successfully.',
                        style:
                            TextStyle(color: AppColors.success, fontSize: 13)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GwButton(
                  label: 'Done',
                  onPressed: () => Navigator.pop(context)),
            ] else ...[
              GwTextField(
                  controller: widget.curCtrl,
                  label: 'Current password',
                  obscureText: true),
              const SizedBox(height: 12),
              GwTextField(
                  controller: widget.newCtrl,
                  label: 'New password',
                  obscureText: true),
              const SizedBox(height: 12),
              GwTextField(
                  controller: widget.confirmCtrl,
                  label: 'Confirm new password',
                  obscureText: true),
              const SizedBox(height: 20),
              GwButton(
                  label: 'Update password',
                  loading: _loading,
                  onPressed: _submit),
            ],
          ],
        ),
      ),
    );
  }
}

// ── 2FA bottom sheet ──────────────────────────────────────────────────────────

class _TwoFaSheet extends StatefulWidget {
  final String token;
  final bool isCompany;
  final bool totpEnabled;
  final VoidCallback onChanged;

  const _TwoFaSheet({
    required this.token,
    required this.isCompany,
    required this.totpEnabled,
    required this.onChanged,
  });

  @override
  State<_TwoFaSheet> createState() => _TwoFaSheetState();
}

class _TwoFaSheetState extends State<_TwoFaSheet> {
  // 'idle' | 'setup' | 'disable'
  String _step = 'idle';
  TwoFactorSetupResponse? _setup;
  final _codeCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSetup() async {
    setState(() { _loading = true; _error = null; });
    try {
      final s = await ApiClient.setup2fa(widget.token, isCompany: widget.isCompany);
      setState(() { _setup = s; _step = 'setup'; _loading = false; });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _enable() async {
    setState(() { _loading = true; _error = null; });
    try {
      await ApiClient.enable2fa(widget.token, _codeCtrl.text.trim(),
          isCompany: widget.isCompany);
      widget.onChanged();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _disable() async {
    setState(() { _loading = true; _error = null; });
    try {
      await ApiClient.disable2fa(widget.token, _codeCtrl.text.trim(),
          isCompany: widget.isCompany);
      widget.onChanged();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                      color: const Color(0xFF1A2744),
                      borderRadius: BorderRadius.circular(9)),
                  child: const Icon(Icons.shield_outlined,
                      color: Color(0xFF7B9FD4), size: 18),
                ),
                const SizedBox(width: 12),
                const Text('2FA Authentication',
                    style: TextStyle(
                        color: AppColors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 20),
            if (_error != null) ...[
              ErrorBanner(message: _error!),
              const SizedBox(height: 12),
            ],
            if (_step == 'idle') ..._idleView(),
            if (_step == 'setup') ..._setupView(),
            if (_step == 'disable') ..._disableView(),
          ],
        ),
      ),
    );
  }

  List<Widget> _idleView() {
    if (widget.totpEnabled) {
      return [
        _StatusChip(enabled: true),
        const SizedBox(height: 16),
        const Text(
          'Your account is protected by two-factor authentication. '
          'To disable it, enter your current authenticator code.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 20),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error)),
          onPressed: () => setState(() => _step = 'disable'),
          child: const Text('Disable 2FA'),
        ),
      ];
    } else {
      return [
        _StatusChip(enabled: false),
        const SizedBox(height: 16),
        const Text(
          'Two-factor authentication adds an extra layer of security. '
          'Use an authenticator app like Google Authenticator or Authy.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 20),
        GwButton(
            label: 'Set up 2FA',
            loading: _loading,
            onPressed: _startSetup),
      ];
    }
  }

  List<Widget> _setupView() {
    return [
      const Text(
        '1. Scan this QR code with your authenticator app',
        style: TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: 14),
      Center(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: QrImageView(
            data: _setup!.provisioningUri,
            version: QrVersions.auto,
            size: 160,
          ),
        ),
      ),
      const SizedBox(height: 14),
      const Text(
        "Can't scan? Enter this secret manually:",
        style: TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
      const SizedBox(height: 6),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
            color: AppColors.input, borderRadius: BorderRadius.circular(8)),
        child: Text(
          _setup!.secret,
          style: const TextStyle(
              color: AppColors.text,
              fontSize: 13,
              fontFamily: 'monospace',
              letterSpacing: 1),
        ),
      ),
      const SizedBox(height: 20),
      const Text(
        '2. Enter the 6-digit code from your app',
        style: TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w500),
      ),
      const SizedBox(height: 10),
      GwTextField(
        controller: _codeCtrl,
        label: 'Authenticator code',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: 20),
      GwButton(label: 'Enable 2FA', loading: _loading, onPressed: _enable),
    ];
  }

  List<Widget> _disableView() {
    return [
      const Text(
        'Enter your current authenticator code to disable 2FA.',
        style: TextStyle(color: AppColors.textMuted, fontSize: 13, height: 1.5),
      ),
      const SizedBox(height: 16),
      GwTextField(
        controller: _codeCtrl,
        label: 'Authenticator code',
        keyboardType: TextInputType.number,
      ),
      const SizedBox(height: 20),
      GwButton(
        label: 'Confirm disable',
        loading: _loading,
        onPressed: _disable,
      ),
    ];
  }
}

class _StatusChip extends StatelessWidget {
  final bool enabled;
  const _StatusChip({required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: enabled
            ? AppColors.accent.withValues(alpha: 0.08)
            : AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: enabled
              ? AppColors.accent.withValues(alpha: 0.2)
              : AppColors.warning.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            enabled ? Icons.verified_user : Icons.warning_amber_outlined,
            color: enabled ? AppColors.accent : AppColors.warning,
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            enabled ? 'Enabled & Secure' : 'Not enabled',
            style: TextStyle(
              color: enabled ? AppColors.accent : AppColors.warning,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Add user bottom sheet ─────────────────────────────────────────────────────

class _AddUserSheet extends ConsumerStatefulWidget {
  final String token;
  final VoidCallback onCreated;
  const _AddUserSheet({required this.token, required this.onCreated});

  @override
  ConsumerState<_AddUserSheet> createState() => _AddUserSheetState();
}

class _AddUserSheetState extends ConsumerState<_AddUserSheet> {
  final _form = GlobalKey<FormState>();
  final _firstCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _countryCtrl = TextEditingController();
  String _userType = 'viewer';
  String _riskScore = 'Low';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _firstCtrl.dispose();
    _lastCtrl.dispose();
    _emailCtrl.dispose();
    _usernameCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ApiClient.createCompanyUser(widget.token, {
        'username': _usernameCtrl.text.trim(),
        'first_name': _firstCtrl.text.trim(),
        'last_name': _lastCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'country': _countryCtrl.text.trim(),
        'user_type': _userType,
        'client_risk_score': _riskScore,
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onCreated();
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const Text('Add user',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 17,
                      color: AppColors.text)),
              const SizedBox(height: 4),
              const Text(
                  'An onboarding email will be sent to the new user.',
                  style:
                      TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 18),
              if (_error != null) ...[
                ErrorBanner(message: _error!),
                const SizedBox(height: 12)
              ],
              Row(children: [
                Expanded(
                    child: GwTextField(
                        controller: _firstCtrl,
                        label: 'First name',
                        validator: (v) =>
                            v!.isEmpty ? 'Required' : null)),
                const SizedBox(width: 10),
                Expanded(
                    child: GwTextField(
                        controller: _lastCtrl,
                        label: 'Last name',
                        validator: (v) =>
                            v!.isEmpty ? 'Required' : null)),
              ]),
              const SizedBox(height: 12),
              GwTextField(
                  controller: _emailCtrl,
                  label: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              GwTextField(
                  controller: _usernameCtrl,
                  label: 'Username',
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              GwTextField(
                  controller: _countryCtrl,
                  label: 'Country',
                  validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              _DropdownField(
                label: 'User role',
                value: _userType,
                items: const [
                  'Ubo',
                  'Director',
                  'Executor',
                  'accountant',
                  'viewer'
                ],
                displayItems: const [
                  'UBO',
                  'Director',
                  'Executor',
                  'Accountant',
                  'Viewer'
                ],
                onChanged: (v) => setState(() => _userType = v),
              ),
              const SizedBox(height: 12),
              _DropdownField(
                label: 'Risk score',
                value: _riskScore,
                items: const ['Low', 'Medium', 'High', 'Severe'],
                onChanged: (v) => setState(() => _riskScore = v),
              ),
              const SizedBox(height: 20),
              GwButton(
                  label: 'Add user',
                  loading: _loading,
                  onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final List<String>? displayItems;
  final void Function(String) onChanged;

  const _DropdownField(
      {required this.label,
      required this.value,
      required this.items,
      required this.onChanged,
      this.displayItems});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(
                  color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: value,
            dropdownColor: AppColors.card,
            style:
                const TextStyle(color: AppColors.text, fontSize: 14),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.input,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppColors.border)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide:
                      const BorderSide(color: AppColors.border)),
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 13),
            ),
            items: items.asMap().entries.map((e) => DropdownMenuItem(
                  value: e.value,
                  child: Text(displayItems?[e.key] ?? e.value),
                )).toList(),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ],
      );
}
