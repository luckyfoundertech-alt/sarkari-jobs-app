import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AuthUser {
  final String email, displayName, localId, idToken;
  const AuthUser({required this.email, required this.displayName, required this.localId, required this.idToken});
}

class AuthService {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const _tokenKey = 'auth_access_token', _emailKey = 'auth_email', _nameKey = 'auth_name', _idKey = 'auth_local_id';
  static bool get configured => supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty;
  static Uri _uri(String path) => Uri.parse('${supabaseUrl.replaceFirst(RegExp(r'/+$'), '')}/auth/v1/$path');
  static Map<String,String> _headers({String? token}) => {'Content-Type':'application/json','apikey':supabaseAnonKey,if(token != null && token.isNotEmpty) 'Authorization':'Bearer $token'};
  static String _friendly(dynamic value) {
    final s=value.toString(), l=value.toString().toLowerCase();
    if(l.contains('user already registered')) return 'This email is already registered. Please sign in.';
    if(l.contains('invalid login credentials')) return 'Email or password is incorrect.';
    if(l.contains('password should be at least')) return 'Password must be at least 6 characters.';
    if(l.contains('email not confirmed')) return 'Please verify your email using the confirmation link, then sign in.';
    if(l.contains('rate limit')) return 'Too many attempts. Please try again later.';
    if(l.contains('invalid email')) return 'Enter a valid email address.';
    return s;
  }
  static Future<Map<String,dynamic>> _post(String path, Map<String,dynamic> body, {String? token}) async {
    if(!configured) throw Exception('Supabase config missing. Add SUPABASE_URL and SUPABASE_ANON_KEY to GitHub Actions secrets.');
    final r=await http.post(_uri(path),headers:_headers(token:token),body:jsonEncode(body)).timeout(const Duration(seconds:25));
    final decoded=r.body.isEmpty ? <String,dynamic>{} : jsonDecode(r.body);
    final data=decoded is Map<String,dynamic> ? decoded : <String,dynamic>{};
    if(r.statusCode<200 || r.statusCode>=300) throw Exception(_friendly(data['msg'] ?? data['message'] ?? data['error_description'] ?? data['error'] ?? 'Supabase authentication failed (${r.statusCode})'));
    return data;
  }
  static AuthUser _from(Map<String,dynamic> data) {
    final u=(data['user'] is Map ? data['user'] : data) as Map;
    final m=(u['user_metadata'] is Map ? u['user_metadata'] : {}) as Map;
    return AuthUser(email:(u['email']??'').toString(),displayName:(m['full_name']??m['name']??'').toString(),localId:(u['id']??'').toString(),idToken:(data['access_token']??'').toString());
  }
  static Future<Map<String,dynamic>> _put(String path, Map<String,dynamic> body, {String? token}) async {\n    if(!configured) throw Exception('Supabase config missing. Add SUPABASE_URL and SUPABASE_ANON_KEY to GitHub Actions secrets.');\n    final r=await http.put(_uri(path),headers:_headers(token:token),body:jsonEncode(body)).timeout(const Duration(seconds:25));\n    final decoded=r.body.isEmpty ? <String,dynamic>{} : jsonDecode(r.body);\n    final data=decoded is Map<String,dynamic> ? decoded : <String,dynamic>{};\n    if(r.statusCode<200 || r.statusCode>=300) throw Exception(_friendly(data['msg'] ?? data['message'] ?? data['error_description'] ?? data['error'] ?? 'Supabase profile update failed (${r.statusCode})'));\n    return data;\n  }\n  static Future<AuthUser> register(String name,String email,String password) async {
    final d=await _post('signup',{'email':email.trim(),'password':password,'data':{'full_name':name.trim()}});
    final u=_from(d);
    if(u.idToken.isEmpty) throw Exception('Account created. Check your email and confirm it before signing in.');
    await _save(u); return u;
  }
  static Future<AuthUser> login(String email,String password) async {
    final d=await _post('token?grant_type=password',{'email':email.trim(),'password':password});
    final u=_from(d); if(u.idToken.isEmpty) throw Exception('Supabase did not return an access token. Check Auth settings.');
    await _save(u); return u;
  }
  static Future<void> resetPassword(String email) async { await _post('recover',{'email':email.trim()}); }
  static Future<void> _save(AuthUser u) async {
    final p=await SharedPreferences.getInstance(); await p.setString(_tokenKey,u.idToken); await p.setString(_emailKey,u.email); await p.setString(_nameKey,u.displayName); await p.setString(_idKey,u.localId);
  }
  static Future<AuthUser?> currentUser() async {
    final p=await SharedPreferences.getInstance(), token=p.getString(_tokenKey); if(token==null||token.isEmpty) return null;
    try { final r=await http.get(_uri('user'),headers:_headers(token:token)).timeout(const Duration(seconds:15)); if(r.statusCode==200){final u=jsonDecode(r.body) as Map<String,dynamic>; final m=(u['user_metadata'] is Map ? u['user_metadata'] : {}) as Map; final x=AuthUser(email:(u['email']??'').toString(),displayName:(m['full_name']??p.getString(_nameKey)??'').toString(),localId:(u['id']??'').toString(),idToken:token); await p.setString(_emailKey,x.email); await p.setString(_nameKey,x.displayName); await p.setString(_idKey,x.localId); return x;} } catch(_) {}
    await signOut(); return null;
  }
  static Future<void> signOut() async {
    final p=await SharedPreferences.getInstance(), token=p.getString(_tokenKey); if(configured&&token!=null&&token.isNotEmpty){try{await http.post(_uri('logout'),headers:_headers(token:token)).timeout(const Duration(seconds:10));}catch(_){}}
    for(final k in [_tokenKey,_emailKey,_nameKey,_idKey]){await p.remove(k);}
  }
  static Future<void> saveProfile({required String name,required String phone,String? photoUrl}) async {
    final p=await SharedPreferences.getInstance(); await p.setString('profile_name',name); await p.setString('profile_phone',phone); if(photoUrl!=null) await p.setString('profile_photo',photoUrl);
    final token=p.getString(_tokenKey); if(configured&&token!=null&&token.isNotEmpty){await _put('user',{'data':{'full_name':name,'phone':phone,if(photoUrl!=null)'avatar_url':photoUrl}},token:token);}
  }
  static Future<Map<String,String>> profile() async { final p=await SharedPreferences.getInstance(); return {'name':p.getString('profile_name')??p.getString(_nameKey)??'','phone':p.getString('profile_phone')??'','photo':p.getString('profile_photo')??''}; }
}