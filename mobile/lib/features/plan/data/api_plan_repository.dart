import '../../../core/network/api_exception.dart';
import '../../diary/models/diary_models.dart';
import '../models/plan_models.dart';
import 'plan_repository.dart';

class ApiPlanRepository implements PlanRepository {
  ApiPlanRepository(this._client);

  final ApiClient _client;
  final Map<String, Map<String, int>> _groceryItemIds = {};

  @override
  Future<MealPlan?> getActivePlan() async {
    try {
      final json = await _client.get('/api/v1/meal-plans/active');
      return _parsePlan(json as Map<String, dynamic>);
    } on ApiException catch (error) {
      if (error.isNotFound) return null;
      rethrow;
    }
  }

  @override
  Future<MealPlan> generatePlan({
    required int daysCount,
    required int targetKcalPerDay,
  }) async {
    final json = await _client.post(
      '/api/v1/meal-plans/generate',
      body: {'days': daysCount == 7 ? 7 : 1},
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  @override
  Future<MealPlan> swapItem({
    required MealPlan plan,
    required String itemId,
  }) async {
    final json = await _client.post(
      '/api/v1/meal-plans/${plan.id}/items/$itemId/swap',
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  @override
  Future<MealPlan> swapItemTo({
    required MealPlan plan,
    required String itemId,
    required PlannedMealItem template,
  }) async {
    final json = await _client.post(
      '/api/v1/meal-plans/${plan.id}/items/$itemId/swap',
      body: template.dishId == null
          ? null
          : {'preferred_dish_id': template.dishId},
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  @override
  List<PlannedMealItem> alternativesFor(MealSlot slot) {
    return List.unmodifiable(_defaultAlternatives[slot] ?? const []);
  }

  @override
  Future<MealPlan> regenerateDay({
    required MealPlan plan,
    required int dayIndex,
  }) async {
    final json = await _client.post(
      '/api/v1/meal-plans/${plan.id}/days/$dayIndex/regenerate',
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  @override
  Future<MealPlan> toggleSource({
    required MealPlan plan,
    required String itemId,
  }) async {
    PlanMealSource? current;
    for (final day in plan.days) {
      for (final item in day.items) {
        if (item.id == itemId) {
          current = item.source;
          break;
        }
      }
      if (current != null) break;
    }
    final nextWire =
        current == PlanMealSource.home ? 'partner_order' : 'home_cook';
    final json = await _client.patch(
      '/api/v1/meal-plans/${plan.id}/items/$itemId/mode',
      body: {'fulfillment_mode': nextWire},
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  @override
  Future<MealPlan> markChecked({
    required MealPlan plan,
    required String itemId,
    required bool checked,
  }) async {
    if (checked) {
      try {
        await _client.post('/api/v1/logs/from-plan/$itemId');
      } on ApiException catch (error) {
        if (error.statusCode != 409 && error.code != 'CONFLICT') rethrow;
      }
    }
    return (await getActivePlan()) ?? plan;
  }

  @override
  Future<MealPlan> toggleGrocery({
    required MealPlan plan,
    required String groceryName,
  }) async {
    var idMap = _groceryItemIds[plan.id];
    if (idMap == null || !idMap.containsKey(groceryName)) {
      await getActivePlan();
      idMap = _groceryItemIds[plan.id];
    }
    final itemId = idMap?[groceryName];
    if (itemId == null) return plan;

    final existing = plan.groceries.where((g) => g.nameUz == groceryName);
    final currentlyChecked = existing.isNotEmpty && existing.first.checked;

    await _client.patch(
      '/api/v1/meal-plans/${plan.id}/grocery-list/$itemId',
      body: {'is_checked': !currentlyChecked},
    );
    return (await getActivePlan()) ?? plan;
  }

  @override
  Future<MealPlan> setFamilySize({
    required MealPlan plan,
    required int familySize,
  }) async {
    final json = await _client.patch(
      '/api/v1/meal-plans/${plan.id}/family-mode',
      body: {'household_multiplier': familySize.clamp(1, 10).toDouble()},
    );
    return _parsePlan(json as Map<String, dynamic>);
  }

  MealPlan _parsePlan(Map<String, dynamic> json) {
    final planId = json['id'].toString();
    final rawDays = (json['days'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    final days = rawDays.map((dayJson) {
      final dayIndex = (dayJson['day_index'] as num).toInt();
      final rawItems = (dayJson['items'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      final items = rawItems.map((itemJson) {
        final rawIngs = (itemJson['scaled_ingredients'] as List? ?? const [])
            .whereType<Map<String, dynamic>>();
        final ings = rawIngs
            .map(
              (ing) => PlanIngredient(
                nameUz: ing['ingredient_name_uz'] as String? ?? '',
                nameRu: ing['ingredient_name_ru'] as String?,
                nameEn: ing['ingredient_name_en'] as String?,
                amountG: (ing['single_portion_weight_g'] as num?)?.toDouble() ??
                    0,
              ),
            )
            .toList();
        final mode = itemJson['fulfillment_mode'] as String? ?? 'home_cook';
        return PlannedMealItem(
          id: itemJson['id'].toString(),
          dayIndex: dayIndex,
          slot: MealSlot.fromWire(itemJson['meal_slot'] as String?),
          dishId: (itemJson['dish_id'] as num?)?.toInt(),
          nameUz: itemJson['dish_name_uz'] as String? ?? 'Taom',
          nameRu: itemJson['dish_name_ru'] as String?,
          nameEn: itemJson['dish_name_en'] as String?,
          weightG: (itemJson['weight_g'] as num?)?.toDouble() ?? 0,
          kcal: (itemJson['kcal'] as num?)?.toDouble() ?? 0,
          proteinG: (itemJson['protein_g'] as num?)?.toDouble() ?? 0,
          fatG: (itemJson['fat_g'] as num?)?.toDouble() ?? 0,
          carbsG: (itemJson['carbs_g'] as num?)?.toDouble() ?? 0,
          source: mode == 'partner_order'
              ? PlanMealSource.order
              : PlanMealSource.home,
          estimatedPriceUzs: mode == 'partner_order' ? 28000 : 0,
          checked: itemJson['is_logged'] as bool? ?? false,
          ingredients: ings,
        );
      }).toList();
      return MealPlanDay(dayIndex: dayIndex, items: items);
    }).toList();

    final groceryIdMap = <String, int>{};
    final rawGroceries = (json['grocery_items'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    final groceries = rawGroceries.map((g) {
      final name = g['ingredient_name_uz'] as String? ?? '';
      final gId = (g['id'] as num?)?.toInt();
      if (gId != null) groceryIdMap[name] = gId;
      final unit = g['unit'] as String? ?? 'g';
      final baseQty = (g['base_quantity'] as num?)?.toDouble() ?? 0;
      final amountInBaseUnit = unit == 'kg' ? baseQty * 1000.0 : baseQty;
      return GroceryItem(
        nameUz: name,
        nameRu: g['ingredient_name_ru'] as String?,
        nameEn: g['ingredient_name_en'] as String?,
        amountG: amountInBaseUnit,
        unit: unit == 'ml' ? 'ml' : 'g',
        checked: g['is_checked'] as bool? ?? false,
        imageUrl: g['image_url'] as String?,
      );
    }).toList();
    _groceryItemIds[planId] = groceryIdMap;

    return MealPlan(
      id: planId,
      daysCount: (json['days_count'] as num?)?.toInt() ?? days.length,
      targetKcalPerDay: (json['target_kcal'] as num?)?.toInt() ?? 2000,
      days: days,
      groceries: groceries,
      familySize:
          ((json['household_multiplier'] as num?)?.round() ?? 1).clamp(1, 10),
    );
  }

  static const Map<MealSlot, List<PlannedMealItem>> _defaultAlternatives = {
    MealSlot.breakfast: [
      PlannedMealItem(
        id: 'alt-b-1',
        dayIndex: 0,
        slot: MealSlot.breakfast,
        dishId: 37,
        nameUz: "Sutli guruch bo'tqa",
        weightG: 280,
        kcal: 297,
        proteinG: 9.0,
        fatG: 6.2,
        carbsG: 51.0,
        source: PlanMealSource.home,
      ),
      PlannedMealItem(
        id: 'alt-b-2',
        dayIndex: 0,
        slot: MealSlot.breakfast,
        dishId: 38,
        nameUz: "Suli yormasi bo'tqasi",
        weightG: 280,
        kcal: 330,
        proteinG: 12.3,
        fatG: 7.3,
        carbsG: 53.8,
        source: PlanMealSource.home,
      ),
    ],
    MealSlot.lunch: [
      PlannedMealItem(
        id: 'alt-l-1',
        dayIndex: 0,
        slot: MealSlot.lunch,
        dishId: 2,
        nameUz: 'Tovuq palov (yengil)',
        weightG: 320,
        kcal: 531,
        proteinG: 30.1,
        fatG: 14.7,
        carbsG: 69.8,
        source: PlanMealSource.home,
      ),
      PlannedMealItem(
        id: 'alt-l-2',
        dayIndex: 0,
        slot: MealSlot.lunch,
        dishId: 15,
        nameUz: 'Shivit oshi (Xorazmcha)',
        weightG: 340,
        kcal: 558,
        proteinG: 25.8,
        fatG: 17.7,
        carbsG: 74.1,
        source: PlanMealSource.home,
      ),
    ],
    MealSlot.dinner: [
      PlannedMealItem(
        id: 'alt-d-1',
        dayIndex: 0,
        slot: MealSlot.dinner,
        dishId: 24,
        nameUz: "Tovuq sho'rva",
        weightG: 400,
        kcal: 264,
        proteinG: 27.2,
        fatG: 8.0,
        carbsG: 20.8,
        source: PlanMealSource.home,
      ),
      PlannedMealItem(
        id: 'alt-d-2',
        dayIndex: 0,
        slot: MealSlot.dinner,
        dishId: 8,
        nameUz: 'Tovuq shashlik',
        weightG: 200,
        kcal: 284,
        proteinG: 43.0,
        fatG: 10.4,
        carbsG: 3.6,
        source: PlanMealSource.home,
      ),
    ],
    MealSlot.snack: [
      PlannedMealItem(
        id: 'alt-s-1',
        dayIndex: 0,
        slot: MealSlot.snack,
        dishId: 42,
        nameUz: "Suzma va ko'katlar",
        weightG: 150,
        kcal: 138,
        proteinG: 15.9,
        fatG: 5.4,
        carbsG: 6.3,
        source: PlanMealSource.home,
      ),
    ],
  };
}
