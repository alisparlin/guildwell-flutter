import 'dart:convert';

/// Decode a JWT payload without verifying the signature.
/// Used on the client to read `auth_type`, `sub`, `exp`.
Map<String, dynamic> decodeJwtPayload(String token) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return {};
    // Base64Url decode with padding fix
    var payload = parts[1];
    final rem = payload.length % 4;
    if (rem != 0) payload += '=' * (4 - rem);
    final decoded = utf8.decode(base64Url.decode(payload));
    return jsonDecode(decoded) as Map<String, dynamic>;
  } catch (_) {
    return {};
  }
}

/// Returns true if the JWT exp claim is in the future.
bool isTokenValid(String? token) {
  if (token == null || token.isEmpty) return false;
  final payload = decodeJwtPayload(token);
  final exp = payload['exp'];
  if (exp == null) return false;
  final expiry = DateTime.fromMillisecondsSinceEpoch((exp as int) * 1000);
  return DateTime.now().isBefore(expiry);
}
