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
  Future<void> writeChatHistory(
      int userId, List<Map<String, dynamic>> messages);
  Future<void> clearChatHistory(int userId);
  List<Map<String, dynamic>> readChatThreads(int userId);
  Future<void> writeChatThreads(int userId, List<Map<String, dynamic>> threads);
  String? readActiveChatThreadId(int userId);
  Future<void> writeActiveChatThreadId(int userId, String? threadId);
  Set<String> readAvailableIngredients(int userId);
  Future<void> writeAvailableIngredients(int userId, Set<String> names);
}

class SharedPrefsAppPreferencesStorage implements AppPreferencesStorage {
  SharedPrefsAppPreferencesStorage(this._prefs);

  static const String _themeKey = 'nutri_ai_theme_mode';
  static const String _localeKey = 'nutri_ai_locale_code';
  static String _chatKey(int userId) => 'nutri_ai_chat_history_$userId';
  static String _threadsKey(int userId) => 'nutri_ai_chat_threads_$userId';
  static String _activeThreadKey(int userId) =>
      'nutri_ai_active_chat_thread_$userId';
  static String _pantryKey(int userId) =>
      'nutri_ai_available_ingredients_$userId';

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
    final trimmed = messages.length > 60
        ? messages.sublist(messages.length - 60)
        : messages;
    await _prefs.setString(_chatKey(userId), jsonEncode(trimmed));
  }

  @override
  Future<void> clearChatHistory(int userId) async {
    await _prefs.remove(_chatKey(userId));
  }

  @override
  List<Map<String, dynamic>> readChatThreads(int userId) {
    final raw = _prefs.getString(_threadsKey(userId));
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
  Future<void> writeChatThreads(
    int userId,
    List<Map<String, dynamic>> threads,
  ) async {
    final trimmed = threads.length > 25 ? threads.sublist(0, 25) : threads;
    await _prefs.setString(_threadsKey(userId), jsonEncode(trimmed));
  }

  @override
  String? readActiveChatThreadId(int userId) =>
      _prefs.getString(_activeThreadKey(userId));

  @override
  Future<void> writeActiveChatThreadId(int userId, String? threadId) async {
    if (threadId == null || threadId.isEmpty) {
      await _prefs.remove(_activeThreadKey(userId));
    } else {
      await _prefs.setString(_activeThreadKey(userId), threadId);
    }
  }

  @override
  Set<String> readAvailableIngredients(int userId) {
    final raw = _prefs.getString(_pantryKey(userId));
    if (raw == null || raw.isEmpty) return <String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <String>{};
      return decoded.map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  @override
  Future<void> writeAvailableIngredients(
    int userId,
    Set<String> names,
  ) async {
    final sorted = names.toList()..sort();
    await _prefs.setString(_pantryKey(userId), jsonEncode(sorted));
  }
}

class InMemoryAppPreferencesStorage implements AppPreferencesStorage {
  String _themeMode = 'light';
  String _localeCode = 'uz';
  final Map<int, List<Map<String, dynamic>>> _chatHistory = {};
  final Map<int, List<Map<String, dynamic>>> _chatThreads = {};
  final Map<int, String?> _activeThreads = {};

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

  @override
  List<Map<String, dynamic>> readChatThreads(int userId) =>
      List.unmodifiable(_chatThreads[userId] ?? const []);

  @override
  Future<void> writeChatThreads(
    int userId,
    List<Map<String, dynamic>> threads,
  ) async {
    _chatThreads[userId] = List<Map<String, dynamic>>.from(threads);
  }

  @override
  String? readActiveChatThreadId(int userId) => _activeThreads[userId];

  @override
  Future<void> writeActiveChatThreadId(int userId, String? threadId) async {
    _activeThreads[userId] = threadId;
  }

  final Map<int, Set<String>> _availableIngredients = {};

  @override
  Set<String> readAvailableIngredients(int userId) =>
      Set<String>.from(_availableIngredients[userId] ?? const {});

  @override
  Future<void> writeAvailableIngredients(
    int userId,
    Set<String> names,
  ) async {
    _availableIngredients[userId] = Set<String>.from(names);
  }
}
