import '../../diary/models/diary_models.dart';

enum AiActionType { logMeal, logWater, suggestIngredients }

enum AiActionStatus { pending, logged, dismissed }

class AiMealItem {
  const AiMealItem({
    this.dishId,
    this.ingredientSlug,
    required this.titleLatin,
    required this.weightG,
    this.portionMultiplier = 1,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
  });

  final int? dishId;
  final String? ingredientSlug;
  final String titleLatin;
  final double weightG;
  final double portionMultiplier;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;

  factory AiMealItem.fromJson(Map<String, dynamic> json) {
    return AiMealItem(
      dishId: (json['dish_id'] as num?)?.toInt(),
      ingredientSlug: json['ingredient_slug'] as String?,
      titleLatin: json['title_latin'] as String? ?? '',
      weightG: (json['weight_g'] as num?)?.toDouble() ?? 0,
      portionMultiplier:
          (json['portion_multiplier'] as num?)?.toDouble() ?? 1,
      kcal: (json['kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'dish_id': dishId,
        'ingredient_slug': ingredientSlug,
        'title_latin': titleLatin,
        'weight_g': weightG,
        'portion_multiplier': portionMultiplier,
        'kcal': kcal,
        'protein_g': proteinG,
        'fat_g': fatG,
        'carbs_g': carbsG,
      };

  AiMealItem copyWith({
    double? weightG,
    double? portionMultiplier,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
  }) {
    return AiMealItem(
      dishId: dishId,
      ingredientSlug: ingredientSlug,
      titleLatin: titleLatin,
      weightG: weightG ?? this.weightG,
      portionMultiplier: portionMultiplier ?? this.portionMultiplier,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
    );
  }
}

class AiAction {
  const AiAction({
    required this.id,
    required this.type,
    required this.date,
    this.mealSlot,
    this.items = const [],
    this.amountMl,
    this.ingredientIds = const [],
    this.unmatched = const [],
    this.status = AiActionStatus.pending,
    this.createdEntryIds = const [],
    this.failed = false,
  });

  final String id;
  final AiActionType type;
  final DateTime date;
  final MealSlot? mealSlot;
  final List<AiMealItem> items;
  final int? amountMl;
  final List<String> ingredientIds;
  final List<String> unmatched;
  final AiActionStatus status;
  final List<String> createdEntryIds;
  final bool failed;

  bool get isLogAction =>
      type == AiActionType.logMeal || type == AiActionType.logWater;

  AiAction copyWith({
    AiActionStatus? status,
    MealSlot? mealSlot,
    List<AiMealItem>? items,
    int? amountMl,
    List<String>? createdEntryIds,
    bool? failed,
  }) {
    return AiAction(
      id: id,
      type: type,
      date: date,
      mealSlot: mealSlot ?? this.mealSlot,
      items: items ?? this.items,
      amountMl: amountMl ?? this.amountMl,
      ingredientIds: ingredientIds,
      unmatched: unmatched,
      status: status ?? this.status,
      createdEntryIds: createdEntryIds ?? this.createdEntryIds,
      failed: failed ?? this.failed,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'date': date.toIso8601String(),
        'meal_slot': mealSlot?.wire,
        'items': items.map((e) => e.toJson()).toList(),
        'amount_ml': amountMl,
        'ingredient_ids': ingredientIds,
        'unmatched': unmatched,
        'status': status.name,
        'created_entry_ids': createdEntryIds,
        'failed': failed,
      };

  static AiAction? fromJson(Map<String, dynamic> json) {
    final id = (json['id'] as String?)?.trim() ?? '';
    final typeName = json['type'] as String? ?? '';
    if (id.isEmpty) return null;
    final type = AiActionType.values
        .where((value) => value.name == typeName)
        .firstOrNull;
    if (type == null) return null;
    final status = AiActionStatus.values
            .where((value) => value.name == (json['status'] as String?))
            .firstOrNull ??
        AiActionStatus.pending;
    final rawItems = json['items'] as List? ?? const [];
    return AiAction(
      id: id,
      type: type,
      date: DateTime.tryParse(json['date'] as String? ?? '') ??
          DateTime.now(),
      mealSlot: json['meal_slot'] == null
          ? null
          : MealSlot.fromWire(json['meal_slot'] as String?),
      items: rawItems
          .whereType<Map>()
          .map((e) => AiMealItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      amountMl: (json['amount_ml'] as num?)?.toInt(),
      ingredientIds: (json['ingredient_ids'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      unmatched: (json['unmatched'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      status: status,
      createdEntryIds: (json['created_entry_ids'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      failed: json['failed'] == true,
    );
  }
}
