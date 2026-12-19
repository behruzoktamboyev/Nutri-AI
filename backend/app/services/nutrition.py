from dataclasses import dataclass
from enum import Enum


class Gender(str, Enum):
    MALE = "male"
    FEMALE = "female"


class ActivityLevel(str, Enum):
    SEDENTARY = "sedentary"
    LIGHT = "light"
    MODERATE = "moderate"
    ACTIVE = "active"
    VERY_ACTIVE = "very_active"


class NutritionGoal(str, Enum):
    LOSE = "lose"
    MAINTAIN = "maintain"
    GAIN = "gain"


ACTIVITY_MULTIPLIERS: dict[ActivityLevel, float] = {
    ActivityLevel.SEDENTARY: 1.2,
    ActivityLevel.LIGHT: 1.375,
    ActivityLevel.MODERATE: 1.55,
    ActivityLevel.ACTIVE: 1.725,
    ActivityLevel.VERY_ACTIVE: 1.9,
}


@dataclass(frozen=True, slots=True)
class BiometricTargets:
    """Calculated Mifflin-St Jeor daily energy, macro, and metric water targets."""

    bmr_kcal: int
    tdee_kcal: int
    target_kcal: int
    protein_g: int
    fat_g: int
    carbs_g: int
    water_ml: int


def calculate_mifflin_st_jeor_targets(
    *,
    age: int,
    gender: Gender,
    height_cm: float,
    weight_kg: float,
    activity_level: ActivityLevel,
    goal: NutritionGoal,
) -> BiometricTargets:
    """Compute BMR, TDEE, daily kcal, P/F/C (g), and water (ml) using Mifflin-St Jeor."""
    gender_offset = 5.0 if gender == Gender.MALE else -161.0
    raw_bmr = 10.0 * weight_kg + 6.25 * height_cm - 5.0 * age + gender_offset
    bmr_kcal = max(800, round(raw_bmr))

    tdee_kcal = max(bmr_kcal, round(raw_bmr * ACTIVITY_MULTIPLIERS[activity_level]))

    if goal == NutritionGoal.LOSE:
        min_safe_kcal = 1500 if gender == Gender.MALE else 1200
        target_kcal = max(min_safe_kcal, tdee_kcal - 450)
        protein_per_kg = 1.8
    elif goal == NutritionGoal.GAIN:
        target_kcal = tdee_kcal + 350
        protein_per_kg = 1.9
    else:
        target_kcal = tdee_kcal
        protein_per_kg = 1.6

    # Cap protein calories at 35% of total target kcal to preserve balanced macros
    protein_g = min(round(weight_kg * protein_per_kg), round((target_kcal * 0.35) / 4))
    fat_g = max(30, round((target_kcal * 0.25) / 9))
    remaining_kcal = max(200, target_kcal - (protein_g * 4 + fat_g * 9))
    carbs_g = max(50, round(remaining_kcal / 4))

    base_water = weight_kg * 35.0
    if activity_level in (ActivityLevel.ACTIVE, ActivityLevel.VERY_ACTIVE):
        base_water += 300.0
    water_ml = max(1500, int(round(base_water / 50.0) * 50))

    return BiometricTargets(
        bmr_kcal=bmr_kcal,
        tdee_kcal=tdee_kcal,
        target_kcal=target_kcal,
        protein_g=protein_g,
        fat_g=fat_g,
        carbs_g=carbs_g,
        water_ml=water_ml,
    )
