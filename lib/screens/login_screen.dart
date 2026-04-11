import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/gw_button.dart';
import '../widgets/gw_text_field.dart';
import '../widgets/error_banner.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  bool _showPassword = false;
  bool _loading = false;
  String? _error;
  bool _requires2fa = false;
  String? _tempToken;

  bool _showForgotPassword = false;
  final _resetEmailCtrl = TextEditingController();
  final _resetCodeCtrl = TextEditingController();
  final _resetNewPwCtrl = TextEditingController();
  bool _resetSent = false;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    _codeCtrl.dispose();
    _resetEmailCtrl.dispose();
    _resetCodeCtrl.dispose();
    _resetNewPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_usernameCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final result = await ref.read(authProvider.notifier).login(
        _usernameCtrl.text.trim(),
        _passwordCtrl.text,
      );
      if (result != null && result['requires_2fa'] == true) {
        setState(() {
          _requires2fa = true;
          _tempToken = result['temp_token'] as String?;
          _loading = false;
        });
        return;
      }
      if (mounted) context.go('/account');
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _handle2fa() async {
    if (_codeCtrl.text.trim().isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authProvider.notifier).verify2fa(_tempToken!, _codeCtrl.text.trim());
      if (mounted) context.go('/account');
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  Future<void> _handleResetStep() async {
    setState(() { _loading = true; _error = null; });
    try {
      if (!_resetSent) {
        await ApiClient.requestPasswordReset(_resetEmailCtrl.text.trim());
        setState(() { _resetSent = true; _loading = false; });
      } else {
        await ApiClient.confirmPasswordReset(
          email: _resetEmailCtrl.text.trim(),
          code: _resetCodeCtrl.text.trim(),
          newPassword: _resetNewPwCtrl.text,
        );
        setState(() { _showForgotPassword = false; _resetSent = false; _loading = false; });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Password updated — please sign in.')),
          );
        }
      }
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              _BrandHeader(),
              const SizedBox(height: 40),
              if (_showForgotPassword)
                _buildForgotPassword()
              else if (_requires2fa)
                _buildTwoFa()
              else
                _buildLogin(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLogin() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Sign in', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 6),
      const Text('Enter your username and password.', style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
      const SizedBox(height: 28),
      if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 14)],
      GwTextField(controller: _usernameCtrl, label: 'Username', hint: 'your.username'),
      const SizedBox(height: 14),
      GwTextField(
        controller: _passwordCtrl,
        label: 'Password',
        hint: '••••••••',
        obscureText: !_showPassword,
        onSubmitted: (_) => _handleLogin(),
        suffixIcon: IconButton(
          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility,
              color: AppColors.textMuted, size: 18),
          onPressed: () => setState(() => _showPassword = !_showPassword),
        ),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          onPressed: () => setState(() { _showForgotPassword = true; _error = null; }),
          child: const Text('Forgot password?', style: TextStyle(color: AppColors.accent, fontSize: 13)),
        ),
      ),
      GwButton(label: 'Sign in', loading: _loading, onPressed: _handleLogin),
    ],
  );

  Widget _buildTwoFa() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Two-factor authentication',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 6),
      const Text('Enter the 6-digit code from your authenticator app.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 14)),
      const SizedBox(height: 28),
      if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 14)],
      GwTextField(
        controller: _codeCtrl,
        label: 'Authenticator code',
        hint: '000000',
        keyboardType: TextInputType.number,
        maxLength: 6,
        onSubmitted: (_) => _handle2fa(),
      ),
      const SizedBox(height: 20),
      GwButton(label: 'Verify', loading: _loading, onPressed: _handle2fa),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => setState(() { _requires2fa = false; _tempToken = null; _codeCtrl.clear(); }),
        child: const Text('Back', style: TextStyle(color: AppColors.textMuted)),
      ),
    ],
  );

  Widget _buildForgotPassword() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Reset password',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.text)),
      const SizedBox(height: 6),
      Text(
        _resetSent
            ? 'Enter the code we sent you and choose a new password.'
            : 'Enter your registered email address.',
        style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
      ),
      const SizedBox(height: 28),
      if (_error != null) ...[ErrorBanner(message: _error!), const SizedBox(height: 14)],
      GwTextField(
        controller: _resetEmailCtrl,
        label: 'Email',
        hint: 'you@example.com',
        keyboardType: TextInputType.emailAddress,
        readOnly: _resetSent,
      ),
      if (_resetSent) ...[
        const SizedBox(height: 14),
        GwTextField(controller: _resetCodeCtrl, label: 'Reset code', hint: '123456', keyboardType: TextInputType.number),
        const SizedBox(height: 14),
        GwTextField(controller: _resetNewPwCtrl, label: 'New password', hint: '••••••••', obscureText: true),
      ],
      const SizedBox(height: 20),
      GwButton(label: _resetSent ? 'Set new password' : 'Send code', loading: _loading, onPressed: _handleResetStep),
      const SizedBox(height: 12),
      TextButton(
        onPressed: () => setState(() { _showForgotPassword = false; _resetSent = false; _error = null; }),
        child: const Text('Back to sign in', style: TextStyle(color: AppColors.textMuted)),
      ),
    ],
  );
}

class _BrandHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 38, height: 38,
        decoration: BoxDecoration(color: AppColors.accent, borderRadius: BorderRadius.circular(8)),
        child: const Icon(Icons.bolt, color: AppColors.bg, size: 22),
      ),
      const SizedBox(width: 10),
      const Text('Guildwell',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.text)),
    ],
  );
}
