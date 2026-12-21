import '../../auth/models/auth_models.dart';

class ProfileUpsertRequest {
  const ProfileUpsertRequest({
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
    this.mealsPerDay = 3,
    this.dietaryRestrictions = const [],
    this.allergies = const [],
    this.dislikedFoods = const [],
    this.homeCookingHabit = 'balanced',
    this.budgetLevel = 'standard',
    this.householdSize = 1,
    this.deliveryZoneId,
    this.healthConditions = const [],
    this.medications = '',
    this.healthNotes = '',
  });

  factory ProfileUpsertRequest.fromProfile(
    UserProfile profile, {
    int? age,
    double? heightCm,
    double? currentWeightKg,
    double? targetWeightKg,
    NutritionGoal? goal,
    String? homeCookingHabit,
    String? budgetLevel,
    int? householdSize,
    List<String>? healthConditions,
    String? medications,
    String? healthNotes,
  }) {
    return ProfileUpsertRequest(
      age: age ?? profile.age,
      gender: profile.gender,
      heightCm: heightCm ?? profile.heightCm,
      currentWeightKg: currentWeightKg ?? profile.currentWeightKg,
      targetWeightKg: targetWeightKg ?? profile.targetWeightKg,
      activityLevel: profile.activityLevel,
      goal: goal ?? profile.goal,
      mealsPerDay: profile.mealsPerDay,
      dietaryRestrictions: profile.dietaryRestrictions,
      allergies: profile.allergies,
      dislikedFoods: profile.dislikedFoods,
      homeCookingHabit: homeCookingHabit ?? profile.homeCookingHabit,
      budgetLevel: budgetLevel ?? profile.budgetLevel,
      householdSize: householdSize ?? profile.householdSize,
      deliveryZoneId: profile.deliveryZoneId,
      healthConditions: healthConditions ?? profile.healthConditions,
      medications: medications ?? profile.medications,
      healthNotes: healthNotes ?? profile.healthNotes,
    );
  }

  final int age;
  final Gender gender;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final NutritionGoal goal;
  final int mealsPerDay;
  final List<String> dietaryRestrictions;
  final List<String> allergies;
  final List<String> dislikedFoods;
  final String homeCookingHabit;
  final String budgetLevel;
  final int householdSize;
  final int? deliveryZoneId;
  final List<String> healthConditions;
  final String medications;
  final String healthNotes;

  Map<String, dynamic> toJson() => {
        'age': age,
        'gender': gender.wire,
        'height_cm': heightCm,
        'current_weight_kg': currentWeightKg,
        'target_weight_kg': targetWeightKg,
        'activity_level': activityLevel.wire,
        'goal': goal.wire,
        'meals_per_day': mealsPerDay,
        'dietary_restrictions': dietaryRestrictions,
        'allergies': allergies,
        'disliked_foods': dislikedFoods,
        'home_cooking_habit': homeCookingHabit,
        'budget_level': budgetLevel,
        'household_size': householdSize,
        'delivery_zone_id': deliveryZoneId,
        'health_conditions': healthConditions,
        'medications': medications,
        'health_notes': healthNotes,
      };
}

enum Gender {
  male('male'),
  female('female');

  const Gender(this.wire);
  final String wire;

  static Gender fromWire(String? value) {
    return Gender.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => Gender.female,
    );
  }
}

enum ActivityLevel {
  sedentary('sedentary'),
  light('light'),
  moderate('moderate'),
  active('active'),
  veryActive('very_active');

  const ActivityLevel(this.wire);
  final String wire;

  static ActivityLevel fromWire(String? value) {
    return ActivityLevel.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum NutritionGoal {
  lose('lose'),
  maintain('maintain'),
  gain('gain');

  const NutritionGoal(this.wire);
  final String wire;

  static NutritionGoal fromWire(String? value) {
    return NutritionGoal.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => NutritionGoal.maintain,
    );
  }
}

class TargetOverrideRequest {
  const TargetOverrideRequest({
    this.manualTargetKcal,
    this.manualProteinG,
    this.manualFatG,
    this.manualCarbsG,
    this.manualWaterMl,
    this.clearOverrides = false,
  });

  final int? manualTargetKcal;
  final int? manualProteinG;
  final int? manualFatG;
  final int? manualCarbsG;
  final int? manualWaterMl;
  final bool clearOverrides;

  Map<String, dynamic> toJson() => {
        'manual_target_kcal': clearOverrides ? null : manualTargetKcal,
        'manual_protein_g': clearOverrides ? null : manualProteinG,
        'manual_fat_g': clearOverrides ? null : manualFatG,
        'manual_carbs_g': clearOverrides ? null : manualCarbsG,
        'manual_water_ml': clearOverrides ? null : manualWaterMl,
        'clear_overrides': clearOverrides,
      };
}

class WeightLog {
  const WeightLog({
    required this.id,
    required this.weightKg,
    required this.loggedDate,
    this.note,
    this.createdAt,
  });

  factory WeightLog.fromJson(Map<String, dynamic> json) {
    return WeightLog(
      id: (json['id'] as num).toInt(),
      weightKg: (json['weight_kg'] as num).toDouble(),
      loggedDate: DateTime.parse(json['logged_date'] as String),
      note: json['note'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
    );
  }

  final int id;
  final double weightKg;
  final DateTime loggedDate;
  final String? note;
  final DateTime? createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'weight_kg': weightKg,
        'logged_date': loggedDate.toIso8601String().substring(0, 10),
        'note': note,
        'created_at': createdAt?.toIso8601String(),
      };
}

class WaterLogEntry {
  const WaterLogEntry({
    required this.id,
    required this.amountMl,
    required this.loggedDate,
    required this.loggedAt,
  });

  factory WaterLogEntry.fromJson(Map<String, dynamic> json) {
    return WaterLogEntry(
      id: (json['id'] as num).toInt(),
      amountMl: (json['amount_ml'] as num).toInt(),
      loggedDate: DateTime.parse(json['logged_date'] as String),
      loggedAt: DateTime.tryParse(json['logged_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final int id;
  final int amountMl;
  final DateTime loggedDate;
  final DateTime loggedAt;
}

class WaterSummary {
  const WaterSummary({
    required this.loggedDate,
    required this.totalMl,
    required this.targetMl,
    required this.remainingMl,
    required this.entries,
  });

  factory WaterSummary.fromJson(Map<String, dynamic> json) {
    return WaterSummary(
      loggedDate: DateTime.parse(json['logged_date'] as String),
      totalMl: (json['total_ml'] as num).toInt(),
      targetMl: (json['target_ml'] as num).toInt(),
      remainingMl: (json['remaining_ml'] as num).toInt(),
      entries: (json['entries'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WaterLogEntry.fromJson)
          .toList(),
    );
  }

  final DateTime loggedDate;
  final int totalMl;
  final int targetMl;
  final int remainingMl;
  final List<WaterLogEntry> entries;
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.userId,
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
    required this.mealsPerDay,
    required this.dietaryRestrictions,
    required this.allergies,
    required this.dislikedFoods,
    required this.homeCookingHabit,
    required this.budgetLevel,
    required this.householdSize,
    this.deliveryZoneId,
    this.healthConditions = const [],
    this.medications = '',
    this.healthNotes = '',
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.calculatedTargetKcal,
    required this.calculatedProteinG,
    required this.calculatedFatG,
    required this.calculatedCarbsG,
    required this.calculatedWaterMl,
    this.manualTargetKcal,
    this.manualProteinG,
    this.manualFatG,
    this.manualCarbsG,
    this.manualWaterMl,
    required this.effectiveTargetKcal,
    required this.effectiveProteinG,
    required this.effectiveFatG,
    required this.effectiveCarbsG,
    required this.effectiveWaterMl,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      age: (json['age'] as num).toInt(),
      gender: Gender.fromWire(json['gender'] as String?),
      heightCm: (json['height_cm'] as num).toDouble(),
      currentWeightKg: (json['current_weight_kg'] as num).toDouble(),
      targetWeightKg: (json['target_weight_kg'] as num).toDouble(),
      activityLevel: ActivityLevel.fromWire(json['activity_level'] as String?),
      goal: NutritionGoal.fromWire(json['goal'] as String?),
      mealsPerDay: (json['meals_per_day'] as num?)?.toInt() ?? 3,
      dietaryRestrictions: (json['dietary_restrictions'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      allergies:
          (json['allergies'] as List? ?? []).map((e) => e.toString()).toList(),
      dislikedFoods: (json['disliked_foods'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      homeCookingHabit: json['home_cooking_habit'] as String? ?? 'balanced',
      budgetLevel: json['budget_level'] as String? ?? 'standard',
      householdSize: (json['household_size'] as num?)?.toInt() ?? 1,
      deliveryZoneId: (json['delivery_zone_id'] as num?)?.toInt(),
      healthConditions: (json['health_conditions'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      medications: json['medications'] as String? ?? '',
      healthNotes: json['health_notes'] as String? ?? '',
      bmrKcal: (json['bmr_kcal'] as num).toInt(),
      tdeeKcal: (json['tdee_kcal'] as num).toInt(),
      calculatedTargetKcal: (json['calculated_target_kcal'] as num).toInt(),
      calculatedProteinG: (json['calculated_protein_g'] as num).toInt(),
      calculatedFatG: (json['calculated_fat_g'] as num).toInt(),
      calculatedCarbsG: (json['calculated_carbs_g'] as num).toInt(),
      calculatedWaterMl: (json['calculated_water_ml'] as num).toInt(),
      manualTargetKcal: (json['manual_target_kcal'] as num?)?.toInt(),
      manualProteinG: (json['manual_protein_g'] as num?)?.toInt(),
      manualFatG: (json['manual_fat_g'] as num?)?.toInt(),
      manualCarbsG: (json['manual_carbs_g'] as num?)?.toInt(),
      manualWaterMl: (json['manual_water_ml'] as num?)?.toInt(),
      effectiveTargetKcal: (json['effective_target_kcal'] as num).toInt(),
      effectiveProteinG: (json['effective_protein_g'] as num).toInt(),
      effectiveFatG: (json['effective_fat_g'] as num).toInt(),
      effectiveCarbsG: (json['effective_carbs_g'] as num).toInt(),
      effectiveWaterMl: (json['effective_water_ml'] as num).toInt(),
    );
  }

  final int id;
  final int userId;
  final int age;
  final Gender gender;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final NutritionGoal goal;
  final int mealsPerDay;
  final List<String> dietaryRestrictions;
  final List<String> allergies;
  final List<String> dislikedFoods;
  final String homeCookingHabit;
  final String budgetLevel;
  final int householdSize;
  final int? deliveryZoneId;
  final List<String> healthConditions;
  final String medications;
  final String healthNotes;
  final int bmrKcal;
  final int tdeeKcal;
  final int calculatedTargetKcal;
  final int calculatedProteinG;
  final int calculatedFatG;
  final int calculatedCarbsG;
  final int calculatedWaterMl;
  final int? manualTargetKcal;
  final int? manualProteinG;
  final int? manualFatG;
  final int? manualCarbsG;
  final int? manualWaterMl;
  final int effectiveTargetKcal;
  final int effectiveProteinG;
  final int effectiveFatG;
  final int effectiveCarbsG;
  final int effectiveWaterMl;

  bool get hasManualOverrides =>
      manualTargetKcal != null ||
      manualProteinG != null ||
      manualFatG != null ||
      manualCarbsG != null ||
      manualWaterMl != null;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'age': age,
        'gender': gender.wire,
        'height_cm': heightCm,
        'current_weight_kg': currentWeightKg,
        'target_weight_kg': targetWeightKg,
        'activity_level': activityLevel.wire,
        'goal': goal.wire,
        'meals_per_day': mealsPerDay,
        'dietary_restrictions': dietaryRestrictions,
        'allergies': allergies,
        'disliked_foods': dislikedFoods,
        'home_cooking_habit': homeCookingHabit,
        'budget_level': budgetLevel,
        'household_size': householdSize,
        'delivery_zone_id': deliveryZoneId,
        'health_conditions': healthConditions,
        'medications': medications,
        'health_notes': healthNotes,
        'bmr_kcal': bmrKcal,
        'tdee_kcal': tdeeKcal,
        'calculated_target_kcal': calculatedTargetKcal,
        'calculated_protein_g': calculatedProteinG,
        'calculated_fat_g': calculatedFatG,
        'calculated_carbs_g': calculatedCarbsG,
        'calculated_water_ml': calculatedWaterMl,
        'manual_target_kcal': manualTargetKcal,
        'manual_protein_g': manualProteinG,
        'manual_fat_g': manualFatG,
        'manual_carbs_g': manualCarbsG,
        'manual_water_ml': manualWaterMl,
        'effective_target_kcal': effectiveTargetKcal,
        'effective_protein_g': effectiveProteinG,
        'effective_fat_g': effectiveFatG,
        'effective_carbs_g': effectiveCarbsG,
        'effective_water_ml': effectiveWaterMl,
      };
}

class ProfileProgress {
  const ProfileProgress({
    required this.currentWeightKg,
    required this.startWeightKg,
    required this.targetWeightKg,
    required this.weightChangeKg,
    required this.remainingToGoalKg,
    required this.todayWaterMl,
    required this.targetWaterMl,
    required this.streakDays,
    required this.weightHistory,
  });

  factory ProfileProgress.fromJson(Map<String, dynamic> json) {
    return ProfileProgress(
      currentWeightKg: (json['current_weight_kg'] as num).toDouble(),
      startWeightKg: (json['start_weight_kg'] as num).toDouble(),
      targetWeightKg: (json['target_weight_kg'] as num).toDouble(),
      weightChangeKg: (json['weight_change_kg'] as num).toDouble(),
      remainingToGoalKg: (json['remaining_to_goal_kg'] as num).toDouble(),
      todayWaterMl: (json['today_water_ml'] as num).toInt(),
      targetWaterMl: (json['target_water_ml'] as num).toInt(),
      streakDays: (json['streak_days'] as num).toInt(),
      weightHistory: (json['weight_history'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(WeightLog.fromJson)
          .toList(),
    );
  }

  final double currentWeightKg;
  final double startWeightKg;
  final double targetWeightKg;
  final double weightChangeKg;
  final double remainingToGoalKg;
  final int todayWaterMl;
  final int targetWaterMl;
  final int streakDays;
  final List<WeightLog> weightHistory;

  Map<String, dynamic> toJson() => {
        'current_weight_kg': currentWeightKg,
        'start_weight_kg': startWeightKg,
        'target_weight_kg': targetWeightKg,
        'weight_change_kg': weightChangeKg,
        'remaining_to_goal_kg': remainingToGoalKg,
        'today_water_ml': todayWaterMl,
        'target_water_ml': targetWaterMl,
        'streak_days': streakDays,
        'weight_history': weightHistory.map((log) => log.toJson()).toList(),
      };
}

class NutritionEstimate {
  const NutritionEstimate({
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.targetKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
  });

  final int bmrKcal;
  final int tdeeKcal;
  final int targetKcal;
  final int proteinG;
  final int fatG;
  final int carbsG;
  final int waterMl;
}

class BodyMetricSnapshot {
  const BodyMetricSnapshot({
    required this.id,
    required this.loggedAt,
    this.weightKg,
    this.heightCm,
    this.age,
    this.goal,
    this.targetWeightKg,
    this.householdSize,
    this.calculatedTargetKcal,
    this.changedFields = const [],
    this.previous = const {},
  });

  factory BodyMetricSnapshot.fromJson(Map<String, dynamic> json) {
    return BodyMetricSnapshot(
      id: (json['id'] as num).toInt(),
      loggedAt: DateTime.tryParse(json['logged_at'] as String? ?? '') ??
          DateTime.now(),
      weightKg: (json['weight_kg'] as num?)?.toDouble(),
      heightCm: (json['height_cm'] as num?)?.toDouble(),
      age: (json['age'] as num?)?.toInt(),
      goal: json['goal'] as String?,
      targetWeightKg: (json['target_weight_kg'] as num?)?.toDouble(),
      householdSize: (json['household_size'] as num?)?.toInt(),
      calculatedTargetKcal: (json['calculated_target_kcal'] as num?)?.toInt(),
      changedFields: (json['changed_fields'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      previous: json['previous'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(json['previous'] as Map<String, dynamic>)
          : const {},
    );
  }

  final int id;
  final DateTime loggedAt;
  final double? weightKg;
  final double? heightCm;
  final int? age;
  final String? goal;
  final double? targetWeightKg;
  final int? householdSize;
  final int? calculatedTargetKcal;
  final List<String> changedFields;
  final Map<String, dynamic> previous;
}

class OnboardingConclusionRequest {
  const OnboardingConclusionRequest({
    required this.age,
    required this.gender,
    required this.heightCm,
    required this.currentWeightKg,
    required this.targetWeightKg,
    this.goal,
    this.healthConditions = const [],
    this.allergies = const [],
    this.dislikedFoods = const [],
    this.dietaryRestrictions = const [],
  });

  final int age;
  final Gender gender;
  final double heightCm;
  final double currentWeightKg;
  final double targetWeightKg;
  final NutritionGoal? goal;
  final List<String> healthConditions;
  final List<String> allergies;
  final List<String> dislikedFoods;
  final List<String> dietaryRestrictions;

  Map<String, dynamic> toJson() => {
        'age': age,
        'gender': gender.wire,
        'height_cm': heightCm,
        'current_weight_kg': currentWeightKg,
        'target_weight_kg': targetWeightKg,
        if (goal != null) 'goal': goal!.wire,
        'health_conditions': healthConditions,
        'allergies': allergies,
        'disliked_foods': dislikedFoods,
        'dietary_restrictions': dietaryRestrictions,
      };
}

class OnboardingConclusion {
  const OnboardingConclusion({
    required this.bmi,
    required this.bmiCategory,
    required this.inferredGoal,
    required this.recommendedTableId,
    required this.recommendedTableCode,
    required this.recommendedTableTitleUz,
    required this.targetKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
    required this.needsDietitianReview,
    required this.reviewReasons,
    required this.conclusionText,
    required this.keyFocusPoints,
    required this.provider,
    required this.fallbackUsed,
  });

  factory OnboardingConclusion.fromJson(Map<String, dynamic> json) {
    return OnboardingConclusion(
      bmi: (json['bmi'] as num).toDouble(),
      bmiCategory: json['bmi_category'] as String? ?? 'normal',
      inferredGoal: NutritionGoal.fromWire(json['inferred_goal'] as String?),
      recommendedTableId: (json['recommended_table_id'] as num).toInt(),
      recommendedTableCode: json['recommended_table_code'] as String? ?? '№15',
      recommendedTableTitleUz:
          json['recommended_table_title_uz'] as String? ?? '',
      targetKcal: (json['target_kcal'] as num).toInt(),
      proteinG: (json['protein_g'] as num).toInt(),
      fatG: (json['fat_g'] as num).toInt(),
      carbsG: (json['carbs_g'] as num).toInt(),
      waterMl: (json['water_ml'] as num).toInt(),
      needsDietitianReview: json['needs_dietitian_review'] as bool? ?? false,
      reviewReasons: (json['review_reasons'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      conclusionText: json['conclusion_text'] as String? ?? '',
      keyFocusPoints: (json['key_focus_points'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      provider: json['provider'] as String? ?? 'mock',
      fallbackUsed: json['fallback_used'] as bool? ?? false,
    );
  }

  final double bmi;
  final String bmiCategory;
  final NutritionGoal inferredGoal;
  final int recommendedTableId;
  final String recommendedTableCode;
  final String recommendedTableTitleUz;
  final int targetKcal;
  final int proteinG;
  final int fatG;
  final int carbsG;
  final int waterMl;
  final bool needsDietitianReview;
  final List<String> reviewReasons;
  final String conclusionText;
  final List<String> keyFocusPoints;
  final String provider;
  final bool fallbackUsed;
}
