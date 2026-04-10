import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/auth_models.dart';
import '../models/client_models.dart';
import '../services/api_client.dart';
import '../services/auth_storage.dart';
import '../utils/jwt_utils.dart';

// ── State ──────────────────────────────────────────────────────────────────

class AuthState {
  final AuthSession? session;
  final bool loading;
  final String? error;

  const AuthState({this.session, this.loading = false, this.error});

  bool get isAuthenticated => session != null && session!.isValid;
  bool get isCompany => session?.authType == 'company';
  String? get token => session?.token;
  String? get userType => session?.userType;
  bool get canAccessTreasury => session?.canAccessTreasury ?? true;
  bool get canAccessConvert => session?.canAccessConvert ?? true;
  bool get canSeeBalance => session?.canSeeBalance ?? true;

  AuthState copyWith({AuthSession? session, bool? loading, String? error}) =>
      AuthState(
        session: session ?? this.session,
        loading: loading ?? this.loading,
        error: error,
      );
}

// ── Notifier ───────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  AuthNotifier() : super(const AuthState()) {
    _restore();
  }

  Future<void> _restore() async {
    state = state.copyWith(loading: true);
    final session = await AuthStorage.loadSession();
    state = AuthState(session: session, loading: false);
  }

  /// Returns null on success, or a pre-2FA response map with requires_2fa=true.
  Future<Map<String, dynamic>?> login(String username, String password) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final response = await ApiClient.login(username, password);
      if (response.requires2fa) {
        state = state.copyWith(loading: false);
        return {'requires_2fa': true, 'temp_token': response.tempToken};
      }
      await _buildAndSaveSession(response);
      return null;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString().replaceFirst('Exception: ', ''));
      rethrow;
    }
  }

  Future<void> verify2fa(String tempToken, String code) async {
    state = state.copyWith(loading: true, error: null);
    try {
      final response = await ApiClient.verify2fa(tempToken, code);
      await _buildAndSaveSession(response);
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString().replaceFirst('Exception: ', ''));
      rethrow;
    }
  }

  Future<void> _buildAndSaveSession(LoginResponse response) async {
    final token = response.accessToken ?? '';
    final payload = decodeJwtPayload(token);
    final authType = payload['auth_type'] as String? ?? 'client';
    final expiresAt = response.expiresAt ?? DateTime.now().add(const Duration(hours: 8));

    // For clients, fetch their user_type for permission control
    String? userType;
    if (authType == 'client') {
      try {
        final profile = await ApiClient.fetchClientProfile(token);
        userType = profile.userType.isNotEmpty ? profile.userType : null;
      } catch (_) {}
    }

    final session = AuthSession(
      token: token,
      expiresAt: expiresAt,
      user: response.user,
      roles: response.roles,
      authType: authType,
      userType: userType,
    );

    await AuthStorage.saveSession(session);
    state = AuthState(session: session, loading: false);
  }

  Future<void> logout() async {
    await AuthStorage.clearSession();
    state = const AuthState();
  }

  void clearError() => state = state.copyWith(error: null);
}

// ── Providers ──────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (_) => AuthNotifier(),
);

/// Convenience: current token (throws if null — only use in authenticated context)
final tokenProvider = Provider<String>((ref) {
  return ref.watch(authProvider).token ?? '';
});

/// Whether the current session belongs to a company account
final isCompanyProvider = Provider<bool>((ref) {
  return ref.watch(authProvider).isCompany;
});

/// The user_type of a company-onboarded client (null for direct clients/companies)
final userTypeProvider = Provider<String?>((ref) {
  return ref.watch(authProvider).userType;
});
