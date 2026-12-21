import '../../../core/network/api_exception.dart';
import '../models/profile_models.dart';

abstract class ProfileRepository {
  /// Returns `null` when the authenticated user has not completed onboarding.
  Future<UserProfile?> getProfile();
  Future<UserProfile> upsertProfile(ProfileUpsertRequest request);
  Future<UserProfile> updateTargets(TargetOverrideRequest request);
  Future<WeightLog> logWeight({
    required double weightKg,
    DateTime? loggedDate,
    String? note,
  });
  Future<List<WeightLog>> listWeights({int limit = 60});
  Future<List<BodyMetricSnapshot>> listMetricHistory({int limit = 50});
  Future<WaterSummary> logWater({
    required int amountMl,
    DateTime? loggedDate,
  });
  Future<WaterSummary> getWaterSummary({DateTime? date});
  Future<ProfileProgress> getProgress();
  Future<OnboardingConclusion> getOnboardingAiConclusion(
    OnboardingConclusionRequest request,
  );
  Future<void> saveOnboardingStep(String stepKey, Map<String, dynamic> data);
  Future<void> completeOnboarding();
}

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._client);

  final ApiClient _client;

  @override
  Future<UserProfile?> getProfile() async {
    try {
      final json = await _client.get('/api/v1/profile');
      return UserProfile.fromJson(json as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  @override
  Future<UserProfile> upsertProfile(ProfileUpsertRequest request) async {
    final json = await _client.put(
      '/api/v1/profile',
      body: request.toJson(),
    );
    return UserProfile.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<UserProfile> updateTargets(TargetOverrideRequest request) async {
    final json = await _client.patch(
      '/api/v1/profile/targets',
      body: request.toJson(),
    );
    return UserProfile.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<WeightLog> logWeight({
    required double weightKg,
    DateTime? loggedDate,
    String? note,
  }) async {
    final json = await _client.post(
      '/api/v1/profile/weights',
      body: {
        'weight_kg': weightKg,
        'logged_date': loggedDate == null ? null : _isoDate(loggedDate),
        'note': note,
      },
    );
    return WeightLog.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<List<WeightLog>> listWeights({int limit = 60}) async {
    final json = await _client.get(
      '/api/v1/profile/weights',
      query: {'limit': limit},
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(WeightLog.fromJson)
        .toList();
  }

  @override
  Future<List<BodyMetricSnapshot>> listMetricHistory({int limit = 50}) async {
    final json = await _client.get(
      '/api/v1/profile/metric-history',
      query: {'limit': limit},
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(BodyMetricSnapshot.fromJson)
        .toList();
  }

  @override
  Future<WaterSummary> logWater({
    required int amountMl,
    DateTime? loggedDate,
  }) async {
    final json = await _client.post(
      '/api/v1/profile/water',
      body: {
        'amount_ml': amountMl,
        'logged_date': loggedDate == null ? null : _isoDate(loggedDate),
      },
    );
    return WaterSummary.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<WaterSummary> getWaterSummary({DateTime? date}) async {
    final json = await _client.get(
      '/api/v1/profile/water',
      query: {'date': date == null ? null : _isoDate(date)},
    );
    return WaterSummary.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<ProfileProgress> getProgress() async {
    final json = await _client.get('/api/v1/profile/progress');
    return ProfileProgress.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<OnboardingConclusion> getOnboardingAiConclusion(
    OnboardingConclusionRequest request,
  ) async {
    final json = await _client.post(
      '/api/v1/onboarding/ai-conclusion',
      body: request.toJson(),
    );
    return OnboardingConclusion.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> saveOnboardingStep(
    String stepKey,
    Map<String, dynamic> data,
  ) async {
    await _client.put(
      '/api/v1/onboarding/step/$stepKey',
      body: {'data': data},
    );
  }

  @override
  Future<void> completeOnboarding() async {
    await _client.post('/api/v1/onboarding/complete');
  }

  String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }
}
