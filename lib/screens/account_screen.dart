import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../models/client_models.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_card.dart';
import '../widgets/gw_button.dart';
import '../widgets/gw_text_field.dart';
import '../widgets/error_banner.dart';
import '../widgets/status_badge.dart';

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

  // Password change
  bool _pwModalOpen = false;
  final _curPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  final _confirmPwCtrl = TextEditingController();
  bool _pwLoading = false;
  String? _pwError;
  String? _pwSuccess;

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
      if (auth.isCompany) {
        final company = await ApiClient.fetchCompanyProfile(auth.token!);
        final kycData = await ApiClient.fetchKycStatus(auth.token!, isCompany: true);
        final users = await ApiClient.fetchCompanyUsers(auth.token!);
        if (mounted) setState(() {
          _company = company;
          _kyc = KycStatus.fromJson(kycData);
          _companyUsers = users;
          _loading = false;
        });
      } else {
        final client = await ApiClient.fetchClientProfile(auth.token!);
        final kycData = await ApiClient.fetchKycStatus(auth.token!);
        if (mounted) setState(() {
          _client = client;
          _kyc = KycStatus.fromJson(kycData);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _changePassword() async {
    if (_newPwCtrl.text != _confirmPwCtrl.text) {
      setState(() => _pwError = 'Passwords do not match.');
      return;
    }
    final auth = ref.read(authProvider);
    setState(() { _pwLoading = true; _pwError = null; _pwSuccess = null; });
    try {
      if (auth.isCompany) {
        await ApiClient.changeCompanyPassword(auth.token!,
            currentPassword: _curPwCtrl.text, newPassword: _newPwCtrl.text);
      } else {
        await ApiClient.changeClientPassword(auth.token!,
            currentPassword: _curPwCtrl.text, newPassword: _newPwCtrl.text);
      }
      setState(() { _pwSuccess = 'Password updated.'; _pwLoading = false; });
      _curPwCtrl.clear(); _newPwCtrl.clear(); _confirmPwCtrl.clear();
    } catch (e) {
      setState(() { _pwError = e.toString().replaceFirst('Exception: ', ''); _pwLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final isCompany = auth.isCompany;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Account'),
        leading: BackButton(onPressed: () => context.go('/home')),
        actions: [
          TextButton(
            onPressed: () async {
              await ref.read(authProvider.notifier).logout();
              if (mounted) context.go('/login');
            },
            child: const Text('Log out', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? Center(child: ErrorBanner(message: _error!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Profile card
                    GwCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isCompany ? 'Company information' : 'Profile',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                          const Divider(height: 20),
                          _InfoRow(icon: Icons.email_outlined, label: isCompany ? _company?.email : _client?.email),
                          _InfoRow(icon: Icons.person_outline,
                              label: isCompany ? _company?.displayName : _client?.displayName),
                          _InfoRow(icon: Icons.phone_outlined,
                              label: isCompany ? _company?.phoneNumber : _client?.phoneNumber),
                          _InfoRow(icon: Icons.location_on_outlined,
                              label: isCompany ? _company?.country : _client?.country),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // KYC card
                    GwCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('KYC status',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                          const SizedBox(height: 12),
                          if (_kyc != null) ...[
                            Row(children: [
                              StatusBadge(label: _kyc!.friendlyLabel, status: _kyc!.normalized),
                            ]),
                            if (_kyc!.provider != null) ...[
                              const SizedBox(height: 6),
                              Text('Provider: ${_kyc!.provider}',
                                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                            ],
                          ] else
                            const Text('Not started', style: TextStyle(color: AppColors.textMuted)),
                          const SizedBox(height: 12),
                          if (_kyc == null || _kyc!.notStarted || _kyc!.isInProgress || _kyc!.needsAction)
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.verified_user_outlined, size: 16),
                                label: Text(_kyc?.needsAction == true ? 'Resubmit documents'
                                    : _kyc?.isInProgress == true ? 'Continue verification'
                                    : 'Start verification'),
                                onPressed: () => context.go('/kyc'),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Security
                    GwCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Security',
                              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                          const Divider(height: 20),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.lock_outline, color: AppColors.textMuted, size: 18),
                            title: const Text('Change password', style: TextStyle(color: AppColors.text, fontSize: 14)),
                            trailing: const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
                            onTap: () => setState(() { _pwModalOpen = true; _pwError = null; _pwSuccess = null; }),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Company users
                    if (isCompany) ...[
                      GwCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Users',
                                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
                                TextButton.icon(
                                  icon: const Icon(Icons.add, size: 16, color: AppColors.accent),
                                  label: const Text('Add user', style: TextStyle(color: AppColors.accent, fontSize: 13)),
                                  onPressed: () => _showAddUserSheet(context),
                                ),
                              ],
                            ),
                            const Divider(height: 16),
                            if (_companyUsers.isEmpty)
                              const Text('No users added yet.', style: TextStyle(color: AppColors.textMuted, fontSize: 13))
                            else
                              ..._companyUsers.map((u) => _UserRow(user: u)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],

                    // Password modal inline
                    if (_pwModalOpen) _buildPasswordModal(),
                  ],
                ),
    );
  }

  Widget _buildPasswordModal() {
    return GwCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Change password', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: AppColors.text)),
              IconButton(icon: const Icon(Icons.close, size: 18, color: AppColors.textMuted),
                  onPressed: () => setState(() { _pwModalOpen = false; })),
            ],
          ),
          if (_pwError != null) ...[ErrorBanner(message: _pwError!), const SizedBox(height: 10)],
          if (_pwSuccess != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.accent.withOpacity(0.08), borderRadius: BorderRadius.circular(8)),
              child: Text(_pwSuccess!, style: const TextStyle(color: AppColors.accent, fontSize: 13)),
            ),
            const SizedBox(height: 10),
          ],
          GwTextField(controller: _curPwCtrl, label: 'Current password', obscureText: true),
          const SizedBox(height: 10),
          GwTextField(controller: _newPwCtrl, label: 'New password', obscureText: true),
          const SizedBox(height: 10),
          GwTextField(controller: _confirmPwCtrl, label: 'Confirm new password', obscureText: true),
          const SizedBox(height: 14),
          GwButton(label: 'Update password', loading: _pwLoading, onPressed: _changePassword),
        ],
      ),
    );
  }

  void _showAddUserSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => _AddUserSheet(token: ref.read(authProvider).token!, onCreated: _load),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String? label;
  const _InfoRow({required this.icon, this.label});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Icon(icon, size: 15, color: AppColors.textMuted),
      const SizedBox(width: 8),
      Expanded(child: Text(label ?? '—', style: const TextStyle(color: AppColors.text, fontSize: 13))),
    ]),
  );
}

class _UserRow extends StatelessWidget {
  final ClientProfile user;
  const _UserRow({required this.user});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(user.email, style: const TextStyle(color: AppColors.text, fontSize: 13)),
          Text(user.userType, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      )),
      StatusBadge(label: user.isActive ? 'Active' : 'Pending', status: user.isActive ? 'APPROVED' : 'NOT_STARTED'),
    ]),
  );
}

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
    _firstCtrl.dispose(); _lastCtrl.dispose(); _emailCtrl.dispose();
    _usernameCtrl.dispose(); _countryCtrl.dispose();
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
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Add user', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17, color: AppColors.text)),
              const SizedBox(height: 4),
              const Text('An onboarding email will be sent to the new user.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
              const SizedBox(height: 18),
              if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 12)],
              Row(children: [
                Expanded(child: GwTextField(controller: _firstCtrl, label: 'First name', validator: (v) => v!.isEmpty ? 'Required' : null)),
                const SizedBox(width: 10),
                Expanded(child: GwTextField(controller: _lastCtrl, label: 'Last name', validator: (v) => v!.isEmpty ? 'Required' : null)),
              ]),
              const SizedBox(height: 12),
              GwTextField(controller: _emailCtrl, label: 'Email', keyboardType: TextInputType.emailAddress, validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              GwTextField(controller: _usernameCtrl, label: 'Username', validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              GwTextField(controller: _countryCtrl, label: 'Country', validator: (v) => v!.isEmpty ? 'Required' : null),
              const SizedBox(height: 12),
              _DropdownField(
                label: 'User role',
                value: _userType,
                items: const ['Ubo', 'Director', 'Executor', 'accountant', 'viewer'],
                displayItems: const ['UBO', 'Director', 'Executor', 'Accountant', 'Viewer'],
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
              GwButton(label: 'Add user', loading: _loading, onPressed: _submit),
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

  const _DropdownField({required this.label, required this.value, required this.items, required this.onChanged, this.displayItems});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        value: value,
        dropdownColor: AppColors.card,
        style: const TextStyle(color: AppColors.text, fontSize: 14),
        decoration: InputDecoration(
          filled: true,
          fillColor: AppColors.input,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.border)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        ),
        items: items.asMap().entries.map((e) => DropdownMenuItem(
          value: e.value,
          child: Text(displayItems?[e.key] ?? e.value),
        )).toList(),
        onChanged: (v) { if (v != null) onChanged(v); },
      ),
    ],
  );
}
