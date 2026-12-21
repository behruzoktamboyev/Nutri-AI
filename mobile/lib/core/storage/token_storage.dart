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
  double? readScaleFont();
  Future<void> writeScaleFont(double value);
  double? readScaleUi();
  Future<void> writeScaleUi(double value);
  bool? readScaleFollowSystem();
  Future<void> writeScaleFollowSystem(bool value);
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
  bool readOnboardingCompleted(int userId);
  Future<void> writeOnboardingCompleted(int userId, bool completed);
  String? readCacheJson(String key);
  Future<void> writeCacheJson(String key, String json);
  Future<void> removeCacheJson(String key);
}

class SharedPrefsAppPreferencesStorage implements AppPreferencesStorage {
  SharedPrefsAppPreferencesStorage(this._prefs);

  static const String _themeKey = 'nutri_ai_theme_mode';
  static const String _scaleFontKey = 'app_scale_font';
  static const String _scaleUiKey = 'app_scale_ui';
  static const String _scaleFollowSystemKey = 'app_scale_follow_system';
  static const String _localeKey = 'nutri_ai_locale_code';
  static String _chatKey(int userId) => 'nutri_ai_chat_history_$userId';
  static String _threadsKey(int userId) => 'nutri_ai_chat_threads_$userId';
  static String _activeThreadKey(int userId) =>
      'nutri_ai_active_chat_thread_$userId';
  static String _onboardingCompletedKey(int userId) =>
      'nutri_ai_onboarding_completed_$userId';

  final SharedPreferences _prefs;

  @override
  String readThemeMode() => _prefs.getString(_themeKey) ?? 'light';

  @override
  Future<void> writeThemeMode(String mode) async {
    await _prefs.setString(_themeKey, mode);
  }

  @override
  double? readScaleFont() {
    final value = _prefs.get(_scaleFontKey);
    return value is num ? value.toDouble() : null;
  }

  @override
  Future<void> writeScaleFont(double value) async {
    await _prefs.setDouble(_scaleFontKey, value);
  }

  @override
  double? readScaleUi() {
    final value = _prefs.get(_scaleUiKey);
    return value is num ? value.toDouble() : null;
  }

  @override
  Future<void> writeScaleUi(double value) async {
    await _prefs.setDouble(_scaleUiKey, value);
  }

  @override
  bool? readScaleFollowSystem() {
    final value = _prefs.get(_scaleFollowSystemKey);
    return value is bool ? value : null;
  }

  @override
  Future<void> writeScaleFollowSystem(bool value) async {
    await _prefs.setBool(_scaleFollowSystemKey, value);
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
  bool readOnboardingCompleted(int userId) =>
      _prefs.getBool(_onboardingCompletedKey(userId)) ?? false;

  @override
  Future<void> writeOnboardingCompleted(int userId, bool completed) async {
    if (completed) {
      await _prefs.setBool(_onboardingCompletedKey(userId), true);
    } else {
      await _prefs.remove(_onboardingCompletedKey(userId));
    }
  }

  @override
  String? readCacheJson(String key) => _prefs.getString(key);

  @override
  Future<void> writeCacheJson(String key, String json) async {
    await _prefs.setString(key, json);
  }

  @override
  Future<void> removeCacheJson(String key) async {
    await _prefs.remove(key);
  }
}

class InMemoryAppPreferencesStorage implements AppPreferencesStorage {
  String _themeMode = 'light';
  double? _scaleFont;
  double? _scaleUi;
  bool? _scaleFollowSystem;
  String _localeCode = 'uz';
  final Map<int, List<Map<String, dynamic>>> _chatHistory = {};
  final Map<int, List<Map<String, dynamic>>> _chatThreads = {};
  final Map<int, String?> _activeThreads = {};
  final Set<int> _completedOnboardingUsers = {};
  final Map<String, String> _cache = {};

  @override
  String readThemeMode() => _themeMode;

  @override
  Future<void> writeThemeMode(String mode) async {
    _themeMode = mode;
  }

  @override
  double? readScaleFont() => _scaleFont;

  @override
  Future<void> writeScaleFont(double value) async {
    _scaleFont = value;
  }

  @override
  double? readScaleUi() => _scaleUi;

  @override
  Future<void> writeScaleUi(double value) async {
    _scaleUi = value;
  }

  @override
  bool? readScaleFollowSystem() => _scaleFollowSystem;

  @override
  Future<void> writeScaleFollowSystem(bool value) async {
    _scaleFollowSystem = value;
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

  @override
  bool readOnboardingCompleted(int userId) =>
      _completedOnboardingUsers.contains(userId);

  @override
  Future<void> writeOnboardingCompleted(int userId, bool completed) async {
    if (completed) {
      _completedOnboardingUsers.add(userId);
    } else {
      _completedOnboardingUsers.remove(userId);
    }
  }

  @override
  String? readCacheJson(String key) => _cache[key];

  @override
  Future<void> writeCacheJson(String key, String json) async {
    _cache[key] = json;
  }

  @override
  Future<void> removeCacheJson(String key) async {
    _cache.remove(key);
  }
}
