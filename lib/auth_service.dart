import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  final String email, displayName, localId, idToken;
  const AuthUser({
    required this.email,
    required this.displayName,
    required this.localId,
    required this.idToken,
  });
}

/// Offline demo authentication. No network or third-party auth provider is used.
/// Credentials are stored locally on this device; this is not production security.
class AuthService {
  static const _tokenKey = 'demo_session_id';
  static const _emailKey = 'demo_session_email';
  static const _nameKey = 'demo_session_name';
  static const _idKey = 'demo_session_user_id';
  static const _usersKey = 'demo_local_users';

  static Future<AuthUser> register(String name, String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final normalizedEmail = email.trim().toLowerCase();
    final users = _readUsers(p);
    if (users.containsKey(normalizedEmail)) {
      throw Exception('This email is already registered. Please sign in.');
    }
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    users[normalizedEmail] = {
      'name': name.trim(),
      'password': password,
      'id': id,
    };
    await p.setString(_usersKey, _encodeUsers(users));
    final user = AuthUser(
      email: normalizedEmail,
      displayName: name.trim(),
      localId: id,
      idToken: 'local-demo-$id',
    );
    await _save(user);
    await p.setString('profile_name', name.trim());
    return user;
  }

  static Future<AuthUser> login(String email, String password) async {
    final p = await SharedPreferences.getInstance();
    final normalizedEmail = email.trim().toLowerCase();
    final record = _readUsers(p)[normalizedEmail];
    if (record == null || record['password'] != password) {
      throw Exception('Email or password is incorrect. Register on this device first.');
    }
    final user = AuthUser(
      email: normalizedEmail,
      displayName: record['name'] ?? '',
      localId: record['id'] ?? '',
      idToken: 'local-demo-${record['id'] ?? ''}',
    );
    await _save(user);
    return user;
  }

  static Future<void> resetPassword(String email) async {
    final p = await SharedPreferences.getInstance();
    final exists = _readUsers(p).containsKey(email.trim().toLowerCase());
    if (!exists) throw Exception('No local account found for this email.');
    throw Exception('Offline demo mode: email reset is unavailable. Create a new local account with another email.');
  }

  static Map<String, Map<String, String>> _readUsers(SharedPreferences p) {
    final raw = p.getString(_usersKey);
    if (raw == null || raw.isEmpty) return {};
    // Store each account as separate preferences to avoid external dependencies.
    final result = <String, Map<String, String>>{};
    for (final key in p.getKeys().where((k) => k.startsWith('demo_user_'))) {
      final email = key.substring('demo_user_'.length);
      final value = p.getString(key);
      if (value == null) continue;
      final parts = value.split('|');
      if (parts.length >= 3) {
        result[email] = {'name': parts[0], 'password': parts[1], 'id': parts.sublist(2).join('|')};
      }
    }
    return result;
  }

  static String _encodeUsers(Map<String, Map<String, String>> users) => users.keys.join(',');

  static Future<void> _save(AuthUser user) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_tokenKey, user.idToken);
    await p.setString(_emailKey, user.email);
    await p.setString(_nameKey, user.displayName);
    await p.setString(_idKey, user.localId);
    await p.setString('demo_user_${user.email}', '${user.displayName.replaceAll('|', ' ')}|${_readUsers(p)[user.email]?['password'] ?? ''}|${user.localId}');
  }

  static Future<AuthUser?> currentUser() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString(_tokenKey);
    final email = p.getString(_emailKey);
    if (token == null || email == null || !token.startsWith('local-demo-')) return null;
    return AuthUser(
      email: email,
      displayName: p.getString(_nameKey) ?? '',
      localId: p.getString(_idKey) ?? '',
      idToken: token,
    );
  }

  static Future<void> signOut() async {
    final p = await SharedPreferences.getInstance();
    for (final key in [_tokenKey, _emailKey, _nameKey, _idKey]) {
      await p.remove(key);
    }
  }

  static Future<void> saveProfile({
    required String name,
    required String phone,
    String? photoUrl,
  }) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('profile_name', name);
    await p.setString('profile_phone', phone);
    if (photoUrl != null) await p.setString('profile_photo', photoUrl);
    final email = p.getString(_emailKey);
    if (email != null) await p.setString(_nameKey, name);
  }

  static Future<Map<String, String>> profile() async {
    final p = await SharedPreferences.getInstance();
    return {
      'name': p.getString('profile_name') ?? p.getString(_nameKey) ?? '',
      'phone': p.getString('profile_phone') ?? '',
      'photo': p.getString('profile_photo') ?? '',
    };
  }
}
