import 'package:shared_preferences/shared_preferences.dart';
import 'api_client.dart';

class AuthService {
  static Future<Map<String, dynamic>> login(String username, String password) async {
    final data = await ApiClient.post('/login', {'username': username, 'password': password});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', data['token']);
    await prefs.setString('user_name', data['user']['name']);
    await prefs.setString('user_role', data['user']['role'] ?? '');
    await prefs.setStringList('permissions', List<String>.from(data['user']['permissions'] ?? []));
    await prefs.setBool('is_incharge', data['user']['is_incharge'] == true);
    return data;
  }

  /// Refreshes role/permissions/incharge flag from /me (e.g. after an admin
  /// assigns a category). Silently keeps cached values if offline.
  static Future<void> refreshProfile() async {
    try {
      final data = await ApiClient.get('/me') as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('user_name', data['name'] ?? '');
      await prefs.setString('user_role', data['role'] ?? '');
      await prefs.setStringList('permissions', List<String>.from(data['permissions'] ?? []));
      await prefs.setBool('is_incharge', data['is_incharge'] == true);
    } catch (_) {}
  }

  static Future<bool> isIncharge() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('is_incharge') ?? false;
  }

  static Future<void> logout() async {
    try { await ApiClient.post('/logout', {}); } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('auth_token') != null;
  }

  static Future<String> userName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_name') ?? '';
  }

  static Future<bool> can(String permission) async {
    final prefs = await SharedPreferences.getInstance();
    final perms = prefs.getStringList('permissions') ?? [];
    return perms.contains(permission);
  }
}