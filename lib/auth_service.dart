import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  final String email, displayName, localId, idToken;
  const AuthUser({required this.email, required this.displayName, required this.localId, required this.idToken});
}

/// Offline demo authentication. Accounts exist only on this device.
class AuthService {
  static const _tokenKey = 'demo_session_id';
  static const _emailKey = 'demo_session_email';
  static const _nameKey = 'demo_session_name';
  static const _idKey = 'demo_session_user_id';

  static String _accountKey(String email) => 'demo_user_${Uri.encodeComponent(email.trim().toLowerCase())}';

  static Future<AuthUser> register(String name, String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final normalized = email.trim().toLowerCase();
    final key = _accountKey(normalized);
    if (p.containsKey(key)) throw Exception('This email is already registered. Please sign in.');
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    await p.setString(key, '${name.trim().replaceAll('|', ' ')}|$password|$id');
    final user = AuthUser(email: normalized, displayName: name.trim(), localId: id, idToken: 'local-demo-$id');
    await _save(user);
    await p.setString('profile_name', name.trim());
    return user;
  }

  static Future<AuthUser> login(String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final normalized = email.trim().toLowerCase();
    final raw = p.getString(_accountKey(normalized));
    final parts = raw?.split('|') ?? [];
    if (parts.length < 3 || parts[1] != password) {
      throw Exception('Email or password is incorrect. Register on this device first.');
    }
    final user = AuthUser(email: normalized, displayName: parts[0], localId: parts.sublist(2).join('|'), idToken: 'local-demo-${parts.sublist(2).join('|')}');
    await _save(user);
    return user;
  }

  static Future<void> resetPassword(String email) async {
    final p = await SharedPreferences.getInstance();
    if (!p.containsKey(_accountKey(email))) throw Exception('No local account found for this email.');
    throw Exception('Offline demo mode: email password reset is unavailable. Sign in with your saved password.');
  }

  static Future<void> _save(AuthUser user) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_tokenKey, user.idToken);
    await p.setString(_emailKey, user.email);
    await p.setString(_nameKey, user.displayName);
    await p.setString(_idKey, user.localId);
  }

  static Future<AuthUser?> currentUser() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString(_tokenKey), email = p.getString(_emailKey);
    if (token == null || email == null || !token.startsWith('local-demo-')) return null;
    return AuthUser(email: email, displayName: p.getString(_nameKey) ?? '', localId: p.getString(_idKey) ?? '', idToken: token);
  }

  static Future<void> signOut() async {
    final p = await SharedPreferences.getInstance();
    for (final key in [_tokenKey, _emailKey, _nameKey, _idKey]) { await p.remove(key); }
  }

  static Future<void> saveProfile({required String name, required String phone, String? photoUrl}) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('profile_name', name);
    await p.setString('profile_phone', phone);
    if (photoUrl != null) await p.setString('profile_photo', photoUrl);
    await p.setString(_nameKey, name);
  }

  static Future<Map<String, String>> profile() async {
    final p = await SharedPreferences.getInstance();
    return {'name': p.getString('profile_name') ?? p.getString(_nameKey) ?? '', 'phone': p.getString('profile_phone') ?? '', 'photo': p.getString('profile_photo') ?? ''};
  }
}
