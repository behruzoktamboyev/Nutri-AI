import '../models/profile_models.dart';

/// Builds the six resumable onboarding step payloads required by the backend
/// completion endpoint from the mobile profile request.
abstract final class OnboardingSubmissionBuilder {
  // TODO(profile): Remove this pilot-city fallback once city selection or a
  // delivery zone is collected by onboarding. Backend identity completion
  // currently rejects a missing/empty city when no delivery_zone_id is present.
  static const String _pilotCityFallback = 'Urganch';

  static Map<String, Map<String, dynamic>> build({
    required ProfileUpsertRequest profile,
    required String? fullName,
    required bool safetyConsent,
    String? otherCondition,
  }) {
    final trimmedName = fullName?.trim();
    final trimmedOtherCondition = otherCondition?.trim() ?? '';
    return {
      'identity': {
        if (trimmedName != null && trimmedName.isNotEmpty)
          'full_name': trimmedName,
        'age': profile.age,
        'gender': profile.gender.wire,
        if (profile.deliveryZoneId != null)
          'delivery_zone_id': profile.deliveryZoneId
        else
          'city': _pilotCityFallback,
      },
      'metrics': {
        'height_cm': profile.heightCm,
        'current_weight_kg': profile.currentWeightKg,
        'target_weight_kg': profile.targetWeightKg,
        'goal': profile.goal.wire,
        'pace': 'moderate',
      },
      'schedule': {
        'wake_time': '07:00',
        'sleep_time': '23:00',
        'work_start': '09:00',
        'work_end': '18:00',
        'shift_type': 'standard_day',
        'occupation': 'office_desk',
        'activity_level': profile.activityLevel.wire,
        'meals_per_day': profile.mealsPerDay,
      },
      'medical': {
        'conditions': profile.healthConditions
            .map((slug) => {'slug': slug, 'status': 'active'})
            .toList(growable: false),
        'no_conditions': profile.healthConditions.isEmpty,
        if (trimmedOtherCondition.isNotEmpty)
          'other_conditions': trimmedOtherCondition,
        'is_pregnant': false,
        'is_breastfeeding': false,
        'medications': profile.medications,
      },
      'preferences': {
        'allergies': profile.allergies
            .map(
              (name) => {
                'slug': name.toLowerCase(),
                'name_uz': name,
                'severity': 'allergy',
              },
            )
            .toList(growable: false),
        'disliked_foods': profile.dislikedFoods,
        'diet_pattern': 'balanced',
        'dietary_restrictions': const <String>[],
        'household_size': profile.householdSize,
        'eating_style': profile.homeCookingHabit,
      },
      'consent': {
        'safety_consent': safetyConsent,
        'dietitian_sharing_consent': false,
      },
    };
  }
}
