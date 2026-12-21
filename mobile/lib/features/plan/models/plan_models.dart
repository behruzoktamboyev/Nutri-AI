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
    this.nameRu,
    this.nameEn,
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
  final String? nameRu;
  final String? nameEn;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final PlanMealSource source;
  final int estimatedPriceUzs;
  final bool checked;
  final List<PlanIngredient> ingredients;

  factory PlannedMealItem.fromJson(Map<String, dynamic> json) {
    final sourceWire = json['source'] as String? ?? 'home';
    final source = PlanMealSource.values.firstWhere(
      (item) => item.wire == sourceWire,
      orElse: () => PlanMealSource.home,
    );
    return PlannedMealItem(
      id: json['id']?.toString() ?? '',
      dayIndex: (json['day_index'] as num?)?.toInt() ?? 0,
      slot: MealSlot.fromWire(json['slot'] as String?),
      dishId: (json['dish_id'] as num?)?.toInt(),
      nameUz: json['name_uz'] as String? ?? '',
      nameRu: json['name_ru'] as String?,
      nameEn: json['name_en'] as String?,
      weightG: (json['weight_g'] as num?)?.toDouble() ?? 0,
      kcal: (json['kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      source: source,
      estimatedPriceUzs: (json['estimated_price_uzs'] as num?)?.toInt() ?? 0,
      checked: json['checked'] as bool? ?? false,
      ingredients: (json['ingredients'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => PlanIngredient.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'day_index': dayIndex,
        'slot': slot.wire,
        'dish_id': dishId,
        'name_uz': nameUz,
        'weight_g': weightG,
        'kcal': kcal,
        'protein_g': proteinG,
        'fat_g': fatG,
        'carbs_g': carbsG,
        'source': source.wire,
        'estimated_price_uzs': estimatedPriceUzs,
        'checked': checked,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
      };

  PlannedMealItem copyWith({
    String? nameUz,
    String? nameRu,
    String? nameEn,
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
      nameRu: nameRu ?? this.nameRu,
      nameEn: nameEn ?? this.nameEn,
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
    this.nameRu,
    this.nameEn,
    required this.amountG,
  });

  final String nameUz;
  final String? nameRu;
  final String? nameEn;
  final double amountG;

  factory PlanIngredient.fromJson(Map<String, dynamic> json) {
    return PlanIngredient(
      nameUz: json['name_uz'] as String? ?? '',
      nameRu: json['name_ru'] as String?,
      nameEn: json['name_en'] as String?,
      amountG: (json['amount_g'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name_uz': nameUz,
        'amount_g': amountG,
      };
}

class MealPlanDay {
  const MealPlanDay({
    required this.dayIndex,
    required this.items,
  });

  final int dayIndex;
  final List<PlannedMealItem> items;

  factory MealPlanDay.fromJson(Map<String, dynamic> json) {
    return MealPlanDay(
      dayIndex: (json['day_index'] as num?)?.toInt() ?? 0,
      items: (json['items'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) => PlannedMealItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'day_index': dayIndex,
        'items': items.map((item) => item.toJson()).toList(),
      };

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
    this.nameRu,
    this.nameEn,
    required this.amountG,
    this.isCountable = false,
    this.unit = 'g',
    this.checked = false,
    this.imageUrl,
  });

  final String nameUz;
  final String? nameRu;
  final String? nameEn;
  final double amountG;
  final bool isCountable;
  final String unit;
  final bool checked;
  final String? imageUrl;

  factory GroceryItem.fromJson(Map<String, dynamic> json) {
    return GroceryItem(
      nameUz: json['name_uz'] as String? ?? '',
      nameRu: json['name_ru'] as String?,
      nameEn: json['name_en'] as String?,
      amountG: (json['amount_g'] as num?)?.toDouble() ?? 0,
      isCountable: json['is_countable'] as bool? ?? false,
      unit: json['unit'] as String? ?? 'g',
      checked: json['checked'] as bool? ?? false,
      imageUrl: json['image_url'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'name_uz': nameUz,
        'amount_g': amountG,
        'is_countable': isCountable,
        'unit': unit,
        'checked': checked,
        'image_url': imageUrl,
      };

  GroceryItem copyWith({double? amountG, bool? checked}) {
    return GroceryItem(
      nameUz: nameUz,
      nameRu: nameRu,
      nameEn: nameEn,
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

  factory MealPlan.fromJson(Map<String, dynamic> json) {
    return MealPlan(
      id: json['id']?.toString() ?? '',
      daysCount: (json['days_count'] as num?)?.toInt() ?? 0,
      targetKcalPerDay: (json['target_kcal_per_day'] as num?)?.toInt() ?? 2000,
      days: (json['days'] as List? ?? const [])
          .whereType<Map>()
          .map((day) => MealPlanDay.fromJson(Map<String, dynamic>.from(day)))
          .toList(),
      groceries: (json['groceries'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => GroceryItem.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
      familySize: (json['family_size'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'days_count': daysCount,
        'target_kcal_per_day': targetKcalPerDay,
        'days': days.map((day) => day.toJson()).toList(),
        'groceries': groceries.map((item) => item.toJson()).toList(),
        'family_size': familySize,
      };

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
