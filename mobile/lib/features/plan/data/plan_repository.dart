import 'dart:math';

import '../../../core/mock/mock_store.dart';
import '../../diary/models/diary_models.dart';
import '../models/plan_models.dart';

abstract class PlanRepository {
  Future<MealPlan?> getActivePlan();
  Future<MealPlan> generatePlan({
    required int daysCount,
    required int targetKcalPerDay,
  });
  Future<MealPlan> swapItem({
    required MealPlan plan,
    required String itemId,
  });
  Future<MealPlan> swapItemTo({
    required MealPlan plan,
    required String itemId,
    required PlannedMealItem template,
  });
  List<PlannedMealItem> alternativesFor(MealSlot slot);
  Future<MealPlan> regenerateDay({
    required MealPlan plan,
    required int dayIndex,
  });
  Future<MealPlan> toggleSource({
    required MealPlan plan,
    required String itemId,
  });
  Future<MealPlan> markChecked({
    required MealPlan plan,
    required String itemId,
    required bool checked,
  });
  Future<MealPlan> toggleGrocery({
    required MealPlan plan,
    required String groceryName,
  });
  Future<MealPlan> setFamilySize({
    required MealPlan plan,
    required int familySize,
  });
}

/// Mock planner until PLAN-01 endpoints exist. All items reference canonical
/// Uzbek dish names and metric gram weights.
class MockPlanRepository implements PlanRepository {
  MockPlanRepository(this._store);

  final MockStore _store;
  final Random _random = Random();

  int get _userId => _store.activeUserId;

  @override
  Future<MealPlan?> getActivePlan() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return _store.plans[_userId];
  }

  @override
  Future<MealPlan> generatePlan({
    required int daysCount,
    required int targetKcalPerDay,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final plan = _store.buildPlanForUser(_userId, daysCount: daysCount);
    return plan;
  }

  @override
  Future<MealPlan> swapItem({
    required MealPlan plan,
    required String itemId,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final target = _findItem(plan, itemId);
    if (target == null) return plan;
    final options = _alternatives[target.slot] ?? const [];
    if (options.isEmpty) return plan;
    final candidates =
        options.where((option) => option.nameUz != target.nameUz).toList();
    final pool = candidates.isEmpty ? options : candidates;
    final template = pool[_random.nextInt(pool.length)];
    return _applySwap(plan, itemId, template);
  }

  @override
  Future<MealPlan> swapItemTo({
    required MealPlan plan,
    required String itemId,
    required PlannedMealItem template,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _applySwap(plan, itemId, template);
  }

  @override
  List<PlannedMealItem> alternativesFor(MealSlot slot) {
    return List.unmodifiable(_alternatives[slot] ?? const []);
  }

  @override
  Future<MealPlan> regenerateDay({
    required MealPlan plan,
    required int dayIndex,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final updatedDays = plan.days.map((day) {
      if (day.dayIndex != dayIndex) return day;
      final items = day.items.map((item) {
        final options = _alternatives[item.slot] ?? const [];
        if (options.isEmpty) return item;
        final candidates =
            options.where((option) => option.nameUz != item.nameUz).toList();
        final pool = candidates.isEmpty ? options : candidates;
        final template = pool[_random.nextInt(pool.length)];
        return PlannedMealItem(
          id: item.id,
          dayIndex: item.dayIndex,
          slot: item.slot,
          dishId: template.dishId,
          nameUz: template.nameUz,
          weightG: template.weightG,
          kcal: template.kcal,
          proteinG: template.proteinG,
          fatG: template.fatG,
          carbsG: template.carbsG,
          source: item.source,
          estimatedPriceUzs: item.source == PlanMealSource.order
              ? _estimatedOrderPrice(template.nameUz)
              : 0,
          checked: false,
          ingredients: template.ingredients,
        );
      }).toList();
      return MealPlanDay(dayIndex: day.dayIndex, items: items);
    }).toList();
    final updated = _withRegeneratedGroceries(plan.copyWith(days: updatedDays));
    _store.plans[_userId] = updated;
    return updated;
  }

  PlannedMealItem? _findItem(MealPlan plan, String itemId) {
    for (final day in plan.days) {
      for (final item in day.items) {
        if (item.id == itemId) return item;
      }
    }
    return null;
  }

  MealPlan _applySwap(
    MealPlan plan,
    String itemId,
    PlannedMealItem template,
  ) {
    final updatedDays = plan.days.map((day) {
      final updatedItems = day.items.map((item) {
        if (item.id != itemId) return item;
        return PlannedMealItem(
          id: item.id,
          dayIndex: item.dayIndex,
          slot: item.slot,
          dishId: template.dishId,
          nameUz: template.nameUz,
          weightG: template.weightG,
          kcal: template.kcal,
          proteinG: template.proteinG,
          fatG: template.fatG,
          carbsG: template.carbsG,
          source: item.source,
          estimatedPriceUzs: item.source == PlanMealSource.order
              ? _estimatedOrderPrice(template.nameUz)
              : 0,
          checked: false,
          ingredients: template.ingredients,
        );
      }).toList();
      return MealPlanDay(dayIndex: day.dayIndex, items: updatedItems);
    }).toList();
    final updated = _withRegeneratedGroceries(plan.copyWith(days: updatedDays));
    _store.plans[_userId] = updated;
    return updated;
  }

  @override
  Future<MealPlan> toggleSource({
    required MealPlan plan,
    required String itemId,
  }) async {
    final updatedDays = plan.days.map((day) {
      final items = day.items.map((item) {
        if (item.id != itemId) return item;
        final nextSource = item.source == PlanMealSource.home
            ? PlanMealSource.order
            : PlanMealSource.home;
        return item.copyWith(
          source: nextSource,
          estimatedPriceUzs: nextSource == PlanMealSource.order
              ? _estimatedOrderPrice(item.nameUz)
              : 0,
        );
      }).toList();
      return MealPlanDay(dayIndex: day.dayIndex, items: items);
    }).toList();
    final updated = _withRegeneratedGroceries(plan.copyWith(days: updatedDays));
    _store.plans[_userId] = updated;
    return updated;
  }

  @override
  Future<MealPlan> markChecked({
    required MealPlan plan,
    required String itemId,
    required bool checked,
  }) async {
    final updatedDays = plan.days.map((day) {
      final items = day.items
          .map((item) =>
              item.id == itemId ? item.copyWith(checked: checked) : item)
          .toList();
      return MealPlanDay(dayIndex: day.dayIndex, items: items);
    }).toList();
    final updated = plan.copyWith(days: updatedDays);
    _store.plans[_userId] = updated;
    return updated;
  }

  @override
  Future<MealPlan> toggleGrocery({
    required MealPlan plan,
    required String groceryName,
  }) async {
    final groceries = plan.groceries
        .map(
          (item) => item.nameUz == groceryName
              ? item.copyWith(checked: !item.checked)
              : item,
        )
        .toList();
    final updated = plan.copyWith(groceries: groceries);
    _store.plans[_userId] = updated;
    return updated;
  }

  @override
  Future<MealPlan> setFamilySize({
    required MealPlan plan,
    required int familySize,
  }) async {
    final updated = plan.copyWith(familySize: familySize.clamp(1, 10));
    _store.plans[_userId] = updated;
    return updated;
  }

  MealPlan _withRegeneratedGroceries(MealPlan plan) {
    final checkedNames = plan.groceries
        .where((item) => item.checked)
        .map((item) => item.nameUz)
        .toSet();
    final totals = <String, GroceryItem>{};
    for (final day in plan.days) {
      for (final meal in day.items) {
        if (meal.source != PlanMealSource.home) continue;
        for (final ingredient in meal.ingredients) {
          final existing = totals[ingredient.nameUz];
          if (existing == null) {
            totals[ingredient.nameUz] = GroceryItem(
              nameUz: ingredient.nameUz,
              amountG: ingredient.amountG,
              unit: ingredient.nameUz == 'Sut' ? 'ml' : 'g',
              checked: checkedNames.contains(ingredient.nameUz),
            );
          } else {
            totals[ingredient.nameUz] = existing.copyWith(
              amountG: existing.amountG + ingredient.amountG,
            );
          }
        }
      }
    }
    final list = totals.values.toList()
      ..sort((a, b) => a.nameUz.compareTo(b.nameUz));
    return plan.copyWith(groceries: list);
  }

  int _estimatedOrderPrice(String name) {
    final map = {
      'Osh (Palov)': 28000,
      'Sho\'rva': 18000,
      'Lag\'mon': 22000,
      'Manti': 26000,
      'Tovuq gril': 32000,
      'Bug\'doyli salat': 16000,
      'Sutli bo\'tqa': 12000,
      'Tuxum va non': 14000,
      'Achichuk': 9000,
      'Qatiq': 8000,
      'Non': 3000,
      'Olma': 5000,
      'Somsa': 10000,
    };
    return map[name] ?? 18000;
  }

  PlannedMealItem _template({
    required MealSlot slot,
    required int? dishId,
    required String name,
    required double weightG,
    required double kcal,
    required double protein,
    required double fat,
    required double carbs,
    required int price,
    List<PlanIngredient> ingredients = const [],
  }) {
    return PlannedMealItem(
      id: 'swap-template-${slot.wire}-$name',
      dayIndex: 0,
      slot: slot,
      dishId: dishId,
      nameUz: name,
      weightG: weightG,
      kcal: kcal,
      proteinG: protein,
      fatG: fat,
      carbsG: carbs,
      source: PlanMealSource.home,
      estimatedPriceUzs: price,
      ingredients: ingredients,
    );
  }

  late final Map<MealSlot, List<PlannedMealItem>> _alternatives = {
    MealSlot.breakfast: [
      _template(
        slot: MealSlot.breakfast,
        dishId: 4,
        name: 'Sutli bo\'tqa',
        weightG: 320,
        kcal: 356,
        protein: 16,
        fat: 10,
        carbs: 50,
        price: 12000,
        ingredients: const [
          PlanIngredient(nameUz: 'Guruch', amountG: 50),
          PlanIngredient(nameUz: 'Sut', amountG: 250),
        ],
      ),
      _template(
        slot: MealSlot.breakfast,
        dishId: 5,
        name: 'Tuxum va non',
        weightG: 250,
        kcal: 330,
        protein: 18,
        fat: 12,
        carbs: 34,
        price: 14000,
        ingredients: const [
          PlanIngredient(nameUz: 'Tuxum', amountG: 110),
          PlanIngredient(nameUz: 'Non', amountG: 70),
        ],
      ),
      _template(
        slot: MealSlot.breakfast,
        dishId: 8,
        name: 'Qatiq va non',
        weightG: 270,
        kcal: 302,
        protein: 14,
        fat: 7.5,
        carbs: 44,
        price: 10000,
        ingredients: const [
          PlanIngredient(nameUz: 'Qatiq', amountG: 200),
          PlanIngredient(nameUz: 'Non', amountG: 70),
        ],
      ),
    ],
    MealSlot.lunch: [
      _template(
        slot: MealSlot.lunch,
        dishId: 1,
        name: 'Osh (Palov)',
        weightG: 280,
        kcal: 700,
        protein: 32,
        fat: 28,
        carbs: 78,
        price: 28000,
        ingredients: const [
          PlanIngredient(nameUz: 'Guruch', amountG: 120),
          PlanIngredient(nameUz: 'Go\'sht', amountG: 90),
          PlanIngredient(nameUz: 'Sabzi', amountG: 60),
        ],
      ),
      _template(
        slot: MealSlot.lunch,
        dishId: 2,
        name: 'Sho\'rva',
        weightG: 350,
        kcal: 260,
        protein: 16,
        fat: 9,
        carbs: 28,
        price: 18000,
        ingredients: const [
          PlanIngredient(nameUz: 'Go\'sht', amountG: 90),
          PlanIngredient(nameUz: 'Kartoshka', amountG: 120),
          PlanIngredient(nameUz: 'Sabzi', amountG: 50),
        ],
      ),
      _template(
        slot: MealSlot.lunch,
        dishId: 3,
        name: 'Lag\'mon',
        weightG: 320,
        kcal: 528,
        protein: 22,
        fat: 18,
        carbs: 70,
        price: 22000,
        ingredients: const [
          PlanIngredient(nameUz: 'Ugra', amountG: 180),
          PlanIngredient(nameUz: 'Go\'sht', amountG: 70),
          PlanIngredient(nameUz: 'Sabzi', amountG: 30),
        ],
      ),
      _template(
        slot: MealSlot.lunch,
        dishId: 7,
        name: 'Manti',
        weightG: 300,
        kcal: 520,
        protein: 25,
        fat: 20,
        carbs: 60,
        price: 26000,
        ingredients: const [
          PlanIngredient(nameUz: 'Un', amountG: 100),
          PlanIngredient(nameUz: 'Go\'sht', amountG: 100),
          PlanIngredient(nameUz: 'Piyoz', amountG: 50),
        ],
      ),
    ],
    MealSlot.dinner: [
      _template(
        slot: MealSlot.dinner,
        dishId: 9,
        name: 'Tovuq gril',
        weightG: 250,
        kcal: 480,
        protein: 52,
        fat: 24,
        carbs: 6,
        price: 32000,
        ingredients: const [
          PlanIngredient(nameUz: 'Tovuq filesi', amountG: 220),
          PlanIngredient(nameUz: 'Ziravorlar', amountG: 5),
        ],
      ),
      _template(
        slot: MealSlot.dinner,
        dishId: 7,
        name: 'Manti',
        weightG: 300,
        kcal: 520,
        protein: 25,
        fat: 20,
        carbs: 60,
        price: 26000,
        ingredients: const [
          PlanIngredient(nameUz: 'Un', amountG: 100),
          PlanIngredient(nameUz: 'Go\'sht', amountG: 100),
        ],
      ),
      _template(
        slot: MealSlot.dinner,
        dishId: 2,
        name: 'Sho\'rva',
        weightG: 350,
        kcal: 210,
        protein: 14,
        fat: 7,
        carbs: 24,
        price: 18000,
        ingredients: const [
          PlanIngredient(nameUz: 'Go\'sht', amountG: 80),
          PlanIngredient(nameUz: 'Kartoshka', amountG: 120),
        ],
      ),
    ],
    MealSlot.snack: [
      _template(
        slot: MealSlot.snack,
        dishId: 8,
        name: 'Qatiq',
        weightG: 200,
        kcal: 120,
        protein: 8,
        fat: 6,
        carbs: 9,
        price: 8000,
        ingredients: const [PlanIngredient(nameUz: 'Qatiq', amountG: 200)],
      ),
      _template(
        slot: MealSlot.snack,
        dishId: 10,
        name: 'Olma',
        weightG: 150,
        kcal: 80,
        protein: 1,
        fat: 0.5,
        carbs: 21,
        price: 5000,
        ingredients: const [PlanIngredient(nameUz: 'Olma', amountG: 150)],
      ),
      _template(
        slot: MealSlot.snack,
        dishId: 5,
        name: 'Non',
        weightG: 70,
        kcal: 182,
        protein: 6,
        fat: 1.5,
        carbs: 35,
        price: 3000,
        ingredients: const [PlanIngredient(nameUz: 'Non', amountG: 70)],
      ),
    ],
  };
}
