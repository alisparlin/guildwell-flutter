/// Authentication-related data models mirroring the webclient's auth flow.

class LoginResponse {
  final String? accessToken;
  final DateTime? expiresAt;
  final String? user;
  final List<String> roles;
  final bool requires2fa;
  final String? tempToken;

  const LoginResponse({
    this.accessToken,
    this.expiresAt,
    this.user,
    this.roles = const [],
    this.requires2fa = false,
    this.tempToken,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final token = json['token'] as Map<String, dynamic>?;
    return LoginResponse(
      accessToken: token?['access_token'] as String?,
      expiresAt: token?['expires_at'] != null
          ? DateTime.tryParse(token!['expires_at'] as String)
          : null,
      user: json['user'] as String?,
      roles: (json['roles'] as List<dynamic>?)?.cast<String>() ?? [],
      requires2fa: json['requires_2fa'] == true,
      tempToken: json['temp_token'] as String?,
    );
  }
}

class AuthSession {
  final String token;
  final DateTime expiresAt;
  final String? user;
  final List<String> roles;
  final String authType; // 'client' | 'company'
  final String? userType; // UBO, Director, Executor, accountant, viewer

  const AuthSession({
    required this.token,
    required this.expiresAt,
    this.user,
    this.roles = const [],
    required this.authType,
    this.userType,
  });

  bool get isValid => DateTime.now().isBefore(expiresAt);

  /// Permission helpers matching webclient ProtectedRoute logic
  bool get canAccessTreasury =>
      userType != 'Ubo' && userType != 'Director' && userType != 'Executor';

  bool get canAccessConvert =>
      userType != 'Ubo' && userType != 'Director' && userType != 'accountant';

  bool get canSeeBalance => userType != 'Ubo' && userType != 'Director';

  Map<String, dynamic> toJson() => {
        'token': token,
        'expires_at': expiresAt.toIso8601String(),
        'user': user,
        'roles': roles,
        'auth_type': authType,
        'user_type': userType,
      };

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        token: json['token'] as String,
        expiresAt: DateTime.parse(json['expires_at'] as String),
        user: json['user'] as String?,
        roles: (json['roles'] as List<dynamic>?)?.cast<String>() ?? [],
        authType: json['auth_type'] as String? ?? 'client',
        userType: json['user_type'] as String?,
      );
}

class TwoFactorSetupResponse {
  final String secret;
  final String provisioningUri;

  const TwoFactorSetupResponse({required this.secret, required this.provisioningUri});

  factory TwoFactorSetupResponse.fromJson(Map<String, dynamic> json) =>
      TwoFactorSetupResponse(
        secret: json['secret'] as String? ?? '',
        provisioningUri: json['provisioning_uri'] as String? ?? '',
      );
}
