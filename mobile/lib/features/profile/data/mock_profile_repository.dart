import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../models/profile_models.dart';
import 'profile_repository.dart';

class MockProfileRepository implements ProfileRepository {
  MockProfileRepository(this._store, this._currentUserId);

  final MockStore _store;
  final int Function() _currentUserId;

  int get _userId => _currentUserId();

  @override
  Future<UserProfile?> getProfile() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _store.profiles[_userId];
  }

  @override
  Future<UserProfile> upsertProfile(ProfileUpsertRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final previous = _store.profiles[_userId];
    final profile = _store.buildProfileForRequest(_userId, request);
    _store.profiles[_userId] = profile;
    _store.recordMetricSnapshot(_userId, previous, profile);
    return profile;
  }

  @override
  Future<UserProfile> updateTargets(TargetOverrideRequest request) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _store.applyTargetOverrides(_userId, request);
  }

  @override
  Future<WeightLog> logWeight({
    required double weightKg,
    DateTime? loggedDate,
    String? note,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    return _store.addWeight(_userId, weightKg, note);
  }

  @override
  Future<List<WeightLog>> listWeights({int limit = 60}) async {
    final logs = [...?_store.weights[_userId]]
      ..sort((a, b) => b.loggedDate.compareTo(a.loggedDate));
    return logs.take(limit).toList();
  }

  @override
  Future<List<BodyMetricSnapshot>> listMetricHistory({int limit = 50}) async {
    final items = [...?_store.metricSnapshots[_userId]]
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return items.take(limit).toList();
  }

  @override
  Future<WaterSummary> logWater({
    required int amountMl,
    DateTime? loggedDate,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    final date = loggedDate ?? DateTime.now();
    _store.addWater(_userId, amountMl, date);
    return getWaterSummary(date: date);
  }

  @override
  Future<WaterSummary> getWaterSummary({DateTime? date}) async {
    final day = date ?? DateTime.now();
    final profile = _store.profiles[_userId];
    if (profile == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Profil topilmadi.',
        statusCode: 404,
      );
    }
    final entries = _store.waterLogs[_userId]?[_key(day)] ?? const [];
    final total = entries.fold<int>(0, (sum, entry) => sum + entry.amountMl);
    final target = profile.effectiveWaterMl;
    return WaterSummary(
      loggedDate: DateTime(day.year, day.month, day.day),
      totalMl: total,
      targetMl: target,
      remainingMl: target - total,
      entries: List.unmodifiable(entries),
    );
  }

  @override
  Future<ProfileProgress> getProgress() async {
    if (_store.profiles[_userId] == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Profil topilmadi.',
        statusCode: 404,
      );
    }
    return _store.buildProgress(_userId);
  }

  String _key(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
