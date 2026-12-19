import '../../../l10n/generated/app_localizations.dart';
import '../../profile/models/profile_models.dart';
import '../models/diet_table.dart';

const List<String> healthConditionIds = [
  'diabetes',
  'hypertension',
  'ulcer',
  'gastritis',
  'liver',
  'kidney',
  'kidneyFailure',
  'kidneyStones',
  'constipation',
  'diarrhea',
  'respiratory',
  'nervous',
  'infection',
  'obesity',
  'other',
];

String healthConditionLabel(AppLocalizations l10n, String id) {
  return switch (id) {
    'diabetes' => l10n.healthConditionDiabetes,
    'hypertension' => l10n.healthConditionHypertension,
    'ulcer' => l10n.healthConditionUlcer,
    'gastritis' => l10n.healthConditionGastritis,
    'liver' => l10n.healthConditionLiver,
    'kidney' => l10n.healthConditionKidney,
    'kidneyFailure' => l10n.healthConditionKidneyFailure,
    'kidneyStones' => l10n.healthConditionKidneyStones,
    'constipation' => l10n.healthConditionConstipation,
    'diarrhea' => l10n.healthConditionDiarrhea,
    'respiratory' => l10n.healthConditionRespiratory,
    'nervous' => l10n.healthConditionNervous,
    'infection' => l10n.healthConditionInfection,
    'obesity' => l10n.healthConditionObesity,
    'other' => l10n.healthConditionOther,
    _ => id,
  };
}

List<DietTable> buildDietTableCatalog(AppLocalizations l10n) {
  return [
    DietTable(
      number: 1,
      title: l10n.dietTable1Title,
      description: l10n.dietTable1Desc,
      indications: l10n.dietTable1Indications,
      allowed: l10n.dietTable1Allowed,
      avoid: l10n.dietTable1Avoid,
      sampleMenu: l10n.dietTable1SampleMenu,
    ),
    DietTable(
      number: 2,
      title: l10n.dietTable2Title,
      description: l10n.dietTable2Desc,
      indications: l10n.dietTable2Indications,
      allowed: l10n.dietTable2Allowed,
      avoid: l10n.dietTable2Avoid,
      sampleMenu: l10n.dietTable2SampleMenu,
    ),
    DietTable(
      number: 3,
      title: l10n.dietTable3Title,
      description: l10n.dietTable3Desc,
      indications: l10n.dietTable3Indications,
      allowed: l10n.dietTable3Allowed,
      avoid: l10n.dietTable3Avoid,
      sampleMenu: l10n.dietTable3SampleMenu,
    ),
    DietTable(
      number: 4,
      title: l10n.dietTable4Title,
      description: l10n.dietTable4Desc,
      indications: l10n.dietTable4Indications,
      allowed: l10n.dietTable4Allowed,
      avoid: l10n.dietTable4Avoid,
      sampleMenu: l10n.dietTable4SampleMenu,
    ),
    DietTable(
      number: 5,
      title: l10n.dietTable5Title,
      description: l10n.dietTable5Desc,
      indications: l10n.dietTable5Indications,
      allowed: l10n.dietTable5Allowed,
      avoid: l10n.dietTable5Avoid,
      sampleMenu: l10n.dietTable5SampleMenu,
    ),
    DietTable(
      number: 6,
      title: l10n.dietTable6Title,
      description: l10n.dietTable6Desc,
      indications: l10n.dietTable6Indications,
      allowed: l10n.dietTable6Allowed,
      avoid: l10n.dietTable6Avoid,
      sampleMenu: l10n.dietTable6SampleMenu,
    ),
    DietTable(
      number: 7,
      title: l10n.dietTable7Title,
      description: l10n.dietTable7Desc,
      indications: l10n.dietTable7Indications,
      allowed: l10n.dietTable7Allowed,
      avoid: l10n.dietTable7Avoid,
      sampleMenu: l10n.dietTable7SampleMenu,
    ),
    DietTable(
      number: 8,
      title: l10n.dietTable8Title,
      description: l10n.dietTable8Desc,
      indications: l10n.dietTable8Indications,
      allowed: l10n.dietTable8Allowed,
      avoid: l10n.dietTable8Avoid,
      sampleMenu: l10n.dietTable8SampleMenu,
    ),
    DietTable(
      number: 9,
      title: l10n.dietTable9Title,
      description: l10n.dietTable9Desc,
      indications: l10n.dietTable9Indications,
      allowed: l10n.dietTable9Allowed,
      avoid: l10n.dietTable9Avoid,
      sampleMenu: l10n.dietTable9SampleMenu,
    ),
    DietTable(
      number: 10,
      title: l10n.dietTable10Title,
      description: l10n.dietTable10Desc,
      indications: l10n.dietTable10Indications,
      allowed: l10n.dietTable10Allowed,
      avoid: l10n.dietTable10Avoid,
      sampleMenu: l10n.dietTable10SampleMenu,
    ),
    DietTable(
      number: 11,
      title: l10n.dietTable11Title,
      description: l10n.dietTable11Desc,
      indications: l10n.dietTable11Indications,
      allowed: l10n.dietTable11Allowed,
      avoid: l10n.dietTable11Avoid,
      sampleMenu: l10n.dietTable11SampleMenu,
    ),
    DietTable(
      number: 12,
      title: l10n.dietTable12Title,
      description: l10n.dietTable12Desc,
      indications: l10n.dietTable12Indications,
      allowed: l10n.dietTable12Allowed,
      avoid: l10n.dietTable12Avoid,
      sampleMenu: l10n.dietTable12SampleMenu,
    ),
    DietTable(
      number: 13,
      title: l10n.dietTable13Title,
      description: l10n.dietTable13Desc,
      indications: l10n.dietTable13Indications,
      allowed: l10n.dietTable13Allowed,
      avoid: l10n.dietTable13Avoid,
      sampleMenu: l10n.dietTable13SampleMenu,
    ),
    DietTable(
      number: 14,
      title: l10n.dietTable14Title,
      description: l10n.dietTable14Desc,
      indications: l10n.dietTable14Indications,
      allowed: l10n.dietTable14Allowed,
      avoid: l10n.dietTable14Avoid,
      sampleMenu: l10n.dietTable14SampleMenu,
    ),
    DietTable(
      number: 15,
      title: l10n.dietTable15Title,
      description: l10n.dietTable15Desc,
      indications: l10n.dietTable15Indications,
      allowed: l10n.dietTable15Allowed,
      avoid: l10n.dietTable15Avoid,
      sampleMenu: l10n.dietTable15SampleMenu,
    ),
  ];
}

/// Picks one primary Pevzner table from the collected health intake.
/// Multiple conditions use clinical priority: diabetes, kidney failure,
/// peptic ulcer, liver, kidney stones, kidney disease, cardiovascular,
/// gastritis, bowel disorders, respiratory, nervous, infection, obesity.
int classifyDietTable({
  required List<String> healthConditions,
  required int age,
  required Gender gender,
  required double heightCm,
  required double currentWeightKg,
  required double targetWeightKg,
  required NutritionGoal goal,
}) {
  final selected = healthConditions.toSet();
  if (selected.contains('diabetes')) return 9;
  if (selected.contains('kidneyFailure')) return 6;
  if (selected.contains('ulcer')) return 1;
  if (selected.contains('liver')) return 5;
  if (selected.contains('kidneyStones')) return 14;
  if (selected.contains('kidney')) return 7;
  if (selected.contains('hypertension')) return 10;
  if (selected.contains('gastritis')) return 2;
  if (selected.contains('constipation')) return 3;
  if (selected.contains('diarrhea')) return 4;
  if (selected.contains('respiratory')) return 11;
  if (selected.contains('nervous')) return 12;
  if (selected.contains('infection')) return 13;
  if (selected.contains('obesity')) return 8;
  if (selected.contains('other')) return 15;

  final heightM = heightCm / 100;
  final bmi = heightM <= 0 ? 0.0 : currentWeightKg / (heightM * heightM);
  if (goal == NutritionGoal.lose && bmi >= 25) return 8;
  if (goal == NutritionGoal.lose) return 8;
  return 15;
}

int recommendedDietTableForProfile(UserProfile? profile) {
  if (profile == null) return 15;
  return classifyDietTable(
    healthConditions: profile.healthConditions,
    age: profile.age,
    gender: profile.gender,
    heightCm: profile.heightCm,
    currentWeightKg: profile.currentWeightKg,
    targetWeightKg: profile.targetWeightKg,
    goal: profile.goal,
  );
}
