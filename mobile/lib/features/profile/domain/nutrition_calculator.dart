import '../models/profile_models.dart';

/// Local preview of Mifflin-St Jeor targets. The backend remains the source
/// of truth; this is used for onboarding preview and mock mode.
abstract final class NutritionCalculator {
  static NutritionEstimate calculate({
    required int age,
    required Gender gender,
    required double heightCm,
    required double currentWeightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required NutritionGoal goal,
  }) {
    final base = 10 * currentWeightKg + 6.25 * heightCm - 5 * age;
    final bmr = gender == Gender.male ? base + 5 : base - 161;

    final factor = switch (activityLevel) {
      ActivityLevel.sedentary => 1.2,
      ActivityLevel.light => 1.375,
      ActivityLevel.moderate => 1.55,
      ActivityLevel.active => 1.725,
      ActivityLevel.veryActive => 1.9,
    };
    final tdee = bmr * factor;

    final rawTarget = switch (goal) {
      NutritionGoal.lose => tdee * 0.85,
      NutritionGoal.maintain => tdee,
      NutritionGoal.gain => tdee * 1.10,
    };
    final target = rawTarget.clamp(1200, 4500).round();

    final proteinPerKg = goal == NutritionGoal.lose ? 1.8 : 1.6;
    var protein = (currentWeightKg * proteinPerKg).round();
    var fat = (target * 0.25 / 9).round();
    final remainingKcal = target - protein * 4 - fat * 9;
    var carbs = (remainingKcal / 4).round();
    if (carbs < 50) {
      carbs = 50;
      final remaining = target - carbs * 4 - protein * 4;
      fat = (remaining / 9).clamp(30, 200).round();
    }

    final water = ((currentWeightKg * 30) / 50).round() * 50;

    return NutritionEstimate(
      bmrKcal: bmr.round(),
      tdeeKcal: tdee.round(),
      targetKcal: target,
      proteinG: protein,
      fatG: fat,
      carbsG: carbs,
      waterMl: water.clamp(1500, 5000),
    );
  }

  /// Used by onboarding header copy (target weight may differ from current).
  static int estimatedWeeklyPaceKg({
    required double currentWeightKg,
    required double targetWeightKg,
    required int targetKcal,
    required int tdeeKcal,
  }) {
    final diff = (currentWeightKg - targetWeightKg).abs();
    if (diff < 0.5) return 0;
    final dailyDelta = (tdeeKcal - targetKcal).abs();
    if (dailyDelta < 100) return 0;
    return ((dailyDelta * 7) / 7700).round().clamp(0, 2);
  }

  static double calculateBmi({
    required double heightCm,
    required double currentWeightKg,
  }) {
    if (heightCm <= 0) return 0.0;
    final hMeters = heightCm / 100.0;
    return double.parse((currentWeightKg / (hMeters * hMeters)).toStringAsFixed(1));
  }

  static String bmiCategory(double bmi) {
    if (bmi < 18.5) return 'underweight';
    if (bmi < 25.0) return 'normal';
    if (bmi < 30.0) return 'overweight';
    return 'obese';
  }

  static double suggestedTargetWeight({
    required double heightCm,
    required double currentWeightKg,
  }) {
    if (heightCm <= 0) return currentWeightKg;
    final hMeters = heightCm / 100.0;
    final bmi = calculateBmi(heightCm: heightCm, currentWeightKg: currentWeightKg);
    double raw;
    if (bmi < 18.5) {
      raw = 20.5 * hMeters * hMeters;
    } else if (bmi >= 25.0) {
      raw = 22.8 * hMeters * hMeters;
    } else {
      raw = currentWeightKg;
    }
    return ((raw * 2).round() / 2.0).clamp(35.0, 250.0);
  }

  static NutritionGoal inferGoal({
    required double currentWeightKg,
    required double targetWeightKg,
    required double bmi,
  }) {
    final delta = targetWeightKg - currentWeightKg;
    if (delta < -0.5) return NutritionGoal.lose;
    if (delta > 0.5) return NutritionGoal.gain;
    if (bmi < 18.5) return NutritionGoal.gain;
    if (bmi >= 25.0) return NutritionGoal.lose;
    return NutritionGoal.maintain;
  }
}
