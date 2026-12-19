import 'package:shared_preferences/shared_preferences.dart';

abstract class TokenStorage {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clearToken();
}

class SharedPrefsTokenStorage implements TokenStorage {
  SharedPrefsTokenStorage(this._prefs);

  static const String _key = 'nutri_ai_access_token';

  final SharedPreferences _prefs;

  @override
  Future<String?> readToken() async {
    final token = _prefs.getString(_key);
    if (token == null || token.isEmpty) return null;
    return token;
  }

  @override
  Future<void> writeToken(String token) async {
    await _prefs.setString(_key, token);
  }

  @override
  Future<void> clearToken() async {
    await _prefs.remove(_key);
  }
}

class InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> writeToken(String token) async {
    _token = token;
  }

  @override
  Future<void> clearToken() async {
    _token = null;
  }
}
