import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  final String email;
  final String displayName;
  final String localId;
  final String idToken;
  const AuthUser({required this.email, required this.displayName, required this.localId, required this.idToken});
}

class AuthService {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _tokenKey = 'auth_id_token';
  static const _emailKey = 'auth_email';
  static const _nameKey = 'auth_name';
  static const _idKey = 'auth_local_id';

  static bool get configured => apiKey.isNotEmpty;

  static Future<AuthUser> _request(String endpoint, Map<String, dynamic> body) async {
    if (!configured) throw Exception('Authentication setup pending: Firebase API key is not configured in the app build.');
    final response = await http.post(
      Uri.parse('https://identitytoolkit.googleapis.com/v1/$endpoint?key=$apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ).timeout(const Duration(seconds: 25));
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      final message = (data['error'] as Map?)?['message']?.toString() ?? 'Authentication failed';
      throw Exception(_friendly(message));
    }
    return AuthUser(
      email: (data['email'] ?? '').toString(),
      displayName: (data['displayName'] ?? '').toString(),
      localId: (data['localId'] ?? '').toString(),
      idToken: (data['idToken'] ?? '').toString(),
    );
  }

  static String _friendly(String value) {
    if (value.contains('EMAIL_EXISTS')) return 'This email is already registered.';
    if (value.contains('INVALID_EMAIL')) return 'Enter a valid email address.';
    if (value.contains('WEAK_PASSWORD')) return 'Password must contain at least 6 characters.';
    if (value.contains('INVALID_LOGIN_CREDENTIALS') || value.contains('INVALID_PASSWORD') || value.contains('EMAIL_NOT_FOUND')) return 'Email or password is incorrect.';
    if (value.contains('TOO_MANY_ATTEMPTS')) return 'Too many attempts. Please try again later.';
    if (value.contains('OPERATION_NOT_ALLOWED')) return 'Enable Email/Password sign-in in Firebase Authentication.';
    return value.replaceAll('_', ' ').toLowerCase();
  }

  static Future<AuthUser> register(String name, String email, String password) async {
    final user = await _request('accounts:signUp', {'email': email.trim(), 'password': password, 'returnSecureToken': true});
    final updated = await _request('accounts:update', {'idToken': user.idToken, 'displayName': name.trim(), 'returnSecureToken': true});
    final result = AuthUser(email: user.email, displayName: name.trim(), localId: user.localId, idToken: updated.idToken);
    await _save(result);
    return result;
  }

  static Future<AuthUser> login(String email, String password) async {
    final user = await _request('accounts:signInWithPassword', {'email': email.trim(), 'password': password, 'returnSecureToken': true});
    await _save(user);
    return user;
  }

  static Future<void> resetPassword(String email) async {
    if (!configured) throw Exception('Authentication setup pending: Firebase API key is not configured.');
    final response = await http.post(
      Uri.parse('https://identitytoolkit.googleapis.com/v1/accounts:sendOobCode?key=$apiKey'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'requestType': 'PASSWORD_RESET', 'email': email.trim()}),
    ).timeout(const Duration(seconds: 25));
    if (response.statusCode >= 400) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(_friendly(((data['error'] as Map?)?['message'] ?? 'Could not send reset email').toString()));
    }
  }

  static Future<void> _save(AuthUser user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, user.idToken);
    await prefs.setString(_emailKey, user.email);
    await prefs.setString(_nameKey, user.displayName);
    await prefs.setString(_idKey, user.localId);
  }

  static Future<AuthUser?> currentUser() async {
    final p = await SharedPreferences.getInstance();
    final token = p.getString(_tokenKey);
    if (token == null || token.isEmpty) return null;
    return AuthUser(email: p.getString(_emailKey) ?? '', displayName: p.getString(_nameKey) ?? '', localId: p.getString(_idKey) ?? '', idToken: token);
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
  }

  static Future<Map<String, String>> profile() async {
    final p = await SharedPreferences.getInstance();
    return {'name': p.getString('profile_name') ?? p.getString(_nameKey) ?? '', 'phone': p.getString('profile_phone') ?? '', 'photo': p.getString('profile_photo') ?? ''};
  }
}
