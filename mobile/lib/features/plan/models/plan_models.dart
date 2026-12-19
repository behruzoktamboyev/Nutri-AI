import '../../diary/models/diary_models.dart';

enum PlanMealSource {
  home('home'),
  order('order');

  const PlanMealSource(this.wire);
  final String wire;
}

class PlannedMealItem {
  const PlannedMealItem({
    required this.id,
    required this.dayIndex,
    required this.slot,
    required this.dishId,
    required this.nameUz,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.source,
    this.estimatedPriceUzs = 0,
    this.checked = false,
    this.ingredients = const [],
  });

  final String id;
  final int dayIndex;
  final MealSlot slot;
  final int? dishId;
  final String nameUz;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final PlanMealSource source;
  final int estimatedPriceUzs;
  final bool checked;
  final List<PlanIngredient> ingredients;

  PlannedMealItem copyWith({
    String? nameUz,
    int? dishId,
    double? weightG,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    PlanMealSource? source,
    int? estimatedPriceUzs,
    bool? checked,
    List<PlanIngredient>? ingredients,
  }) {
    return PlannedMealItem(
      id: id,
      dayIndex: dayIndex,
      slot: slot,
      dishId: dishId ?? this.dishId,
      nameUz: nameUz ?? this.nameUz,
      weightG: weightG ?? this.weightG,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      source: source ?? this.source,
      estimatedPriceUzs: estimatedPriceUzs ?? this.estimatedPriceUzs,
      checked: checked ?? this.checked,
      ingredients: ingredients ?? this.ingredients,
    );
  }
}

class PlanIngredient {
  const PlanIngredient({
    required this.nameUz,
    required this.amountG,
  });

  final String nameUz;
  final double amountG;
}

class MealPlanDay {
  const MealPlanDay({
    required this.dayIndex,
    required this.items,
  });

  final int dayIndex;
  final List<PlannedMealItem> items;

  double get totalKcal => items.fold(0, (sum, item) => sum + item.kcal);
  double get totalProtein => items.fold(0, (sum, item) => sum + item.proteinG);
  double get totalFat => items.fold(0, (sum, item) => sum + item.fatG);
  double get totalCarbs => items.fold(0, (sum, item) => sum + item.carbsG);

  int get estimatedOrderTotalUzs => items
      .where((item) => item.source == PlanMealSource.order)
      .fold(0, (sum, item) => sum + item.estimatedPriceUzs);
}

class GroceryItem {
  const GroceryItem({
    required this.nameUz,
    required this.amountG,
    this.isCountable = false,
    this.unit = 'g',
    this.checked = false,
    this.imageUrl,
  });

  final String nameUz;
  final double amountG;
  final bool isCountable;
  final String unit;
  final bool checked;
  final String? imageUrl;

  GroceryItem copyWith({double? amountG, bool? checked}) {
    return GroceryItem(
      nameUz: nameUz,
      amountG: amountG ?? this.amountG,
      isCountable: isCountable,
      unit: unit,
      checked: checked ?? this.checked,
      imageUrl: imageUrl,
    );
  }
}

class MealPlan {
  const MealPlan({
    required this.id,
    required this.daysCount,
    required this.targetKcalPerDay,
    required this.days,
    required this.groceries,
    required this.familySize,
  });

  final String id;
  final int daysCount;
  final int targetKcalPerDay;
  final List<MealPlanDay> days;
  final List<GroceryItem> groceries;
  final int familySize;

  MealPlan copyWith({
    int? daysCount,
    List<MealPlanDay>? days,
    List<GroceryItem>? groceries,
    int? familySize,
  }) {
    return MealPlan(
      id: id,
      daysCount: daysCount ?? this.daysCount,
      targetKcalPerDay: targetKcalPerDay,
      days: days ?? this.days,
      groceries: groceries ?? this.groceries,
      familySize: familySize ?? this.familySize,
    );
  }
}
