import 'dart:convert';

import '../../features/auth/models/auth_models.dart';
import '../../features/diary/models/diary_models.dart';
import '../../features/plan/models/plan_models.dart';
import '../../features/profile/models/profile_models.dart';
import '../utils/formatters.dart';
import 'token_storage.dart';

/// Best-effort persistent JSON cache for stale-while-revalidate screen loads.
class AppDataCache {
  AppDataCache(this._storage);

  final AppPreferencesStorage _storage;

  static const String _prefix = 'nutri_ai_cache_';
  static const String _activeUserKey = '${_prefix}active_user';

  static String _profileKey(int userId) => '${_prefix}profile_$userId';
  static String _progressKey(int userId) => '${_prefix}progress_$userId';
  static String _planKey(int userId) => '${_prefix}plan_$userId';
  static String _diaryKey(int userId, DateTime date) =>
      '${_prefix}diary_${userId}_${isoDate(date)}';

  Map<String, dynamic>? _readMap(String key) {
    final raw = _storage.readCacheJson(key);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Ignore corrupt cache entries.
    }
    return null;
  }

  Future<void> _writeMap(String key, Map<String, dynamic> value) async {
    try {
      await _storage.writeCacheJson(key, jsonEncode(value));
    } catch (_) {
      // Cache writes are best-effort and must never break app flows.
    }
  }

  AppUser? readActiveUser() {
    final map = _readMap(_activeUserKey);
    if (map == null) return null;
    try {
      return AppUser.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeActiveUser(AppUser user) =>
      _writeMap(_activeUserKey, user.toJson());

  UserProfile? readProfile(int userId) {
    final map = _readMap(_profileKey(userId));
    if (map == null) return null;
    try {
      return UserProfile.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeProfile(int userId, UserProfile profile) =>
      _writeMap(_profileKey(userId), profile.toJson());

  ProfileProgress? readProgress(int userId) {
    final map = _readMap(_progressKey(userId));
    if (map == null) return null;
    try {
      return ProfileProgress.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeProgress(int userId, ProfileProgress progress) =>
      _writeMap(_progressKey(userId), progress.toJson());

  MealPlan? readPlan(int userId) {
    final map = _readMap(_planKey(userId));
    if (map == null) return null;
    try {
      return MealPlan.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writePlan(int userId, MealPlan plan) =>
      _writeMap(_planKey(userId), plan.toJson());

  DailyDiary? readDiary(int userId, DateTime date) {
    final map = _readMap(_diaryKey(userId, date));
    if (map == null) return null;
    try {
      return DailyDiary.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeDiary(int userId, DailyDiary diary) =>
      _writeMap(_diaryKey(userId, diary.date), diary.toJson());

  Future<void> clearSession(int? userId) async {
    await _storage.removeCacheJson(_activeUserKey);
    if (userId != null) {
      await _storage.removeCacheJson(_profileKey(userId));
      await _storage.removeCacheJson(_progressKey(userId));
    }
  }
}
