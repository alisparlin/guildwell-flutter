import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/auth_models.dart';

const _kSessionKey = 'guildwell_auth_session';

class AuthStorage {
  AuthStorage._();

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static Future<void> saveSession(AuthSession session) async {
    await _storage.write(
      key: _kSessionKey,
      value: jsonEncode(session.toJson()),
    );
  }

  static Future<AuthSession?> loadSession() async {
    try {
      final raw = await _storage.read(key: _kSessionKey);
      if (raw == null) return null;
      final session = AuthSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      return session.isValid ? session : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    await _storage.delete(key: _kSessionKey);
  }
}
