import 'package:shared_preferences/shared_preferences.dart';

class TokenService {
  static Future<void> setToken(String token) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('authToken', token);
  }

  static Future<String?> getToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('authToken');
  }

  /// Persists the member's original token before impersonating a creator.
  static Future<void> setOriginalMemberToken(String token) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('original_member_token', token);
  }

  static Future<String?> getOriginalMemberToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('original_member_token');
  }

  static Future<void> clearOriginalMemberToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove('original_member_token');
  }
}
