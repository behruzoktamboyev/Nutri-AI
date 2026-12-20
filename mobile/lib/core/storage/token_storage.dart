import 'dart:convert';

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

abstract class AppPreferencesStorage {
  String readThemeMode();
  Future<void> writeThemeMode(String mode);
  String readLocaleCode();
  Future<void> writeLocaleCode(String code);
  List<Map<String, dynamic>> readChatHistory(int userId);
  Future<void> writeChatHistory(int userId, List<Map<String, dynamic>> messages);
  Future<void> clearChatHistory(int userId);
}

class SharedPrefsAppPreferencesStorage implements AppPreferencesStorage {
  SharedPrefsAppPreferencesStorage(this._prefs);

  static const String _themeKey = 'nutri_ai_theme_mode';
  static const String _localeKey = 'nutri_ai_locale_code';
  static String _chatKey(int userId) => 'nutri_ai_chat_history_$userId';

  final SharedPreferences _prefs;

  @override
  String readThemeMode() => _prefs.getString(_themeKey) ?? 'light';

  @override
  Future<void> writeThemeMode(String mode) async {
    await _prefs.setString(_themeKey, mode);
  }

  @override
  String readLocaleCode() => _prefs.getString(_localeKey) ?? 'uz';

  @override
  Future<void> writeLocaleCode(String code) async {
    await _prefs.setString(_localeKey, code);
  }

  @override
  List<Map<String, dynamic>> readChatHistory(int userId) {
    final raw = _prefs.getString(_chatKey(userId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> writeChatHistory(
    int userId,
    List<Map<String, dynamic>> messages,
  ) async {
    final trimmed =
        messages.length > 60 ? messages.sublist(messages.length - 60) : messages;
    await _prefs.setString(_chatKey(userId), jsonEncode(trimmed));
  }

  @override
  Future<void> clearChatHistory(int userId) async {
    await _prefs.remove(_chatKey(userId));
  }
}

class InMemoryAppPreferencesStorage implements AppPreferencesStorage {
  String _themeMode = 'light';
  String _localeCode = 'uz';
  final Map<int, List<Map<String, dynamic>>> _chatHistory = {};

  @override
  String readThemeMode() => _themeMode;

  @override
  Future<void> writeThemeMode(String mode) async {
    _themeMode = mode;
  }

  @override
  String readLocaleCode() => _localeCode;

  @override
  Future<void> writeLocaleCode(String code) async {
    _localeCode = code;
  }

  @override
  List<Map<String, dynamic>> readChatHistory(int userId) =>
      List.unmodifiable(_chatHistory[userId] ?? const []);

  @override
  Future<void> writeChatHistory(
    int userId,
    List<Map<String, dynamic>> messages,
  ) async {
    _chatHistory[userId] = List<Map<String, dynamic>>.from(messages);
  }

  @override
  Future<void> clearChatHistory(int userId) async {
    _chatHistory.remove(userId);
  }
}
