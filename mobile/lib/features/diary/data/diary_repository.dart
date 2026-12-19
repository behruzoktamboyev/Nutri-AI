import '../../../core/mock/mock_store.dart';
import '../../../core/utils/formatters.dart';
import '../../dishes/models/dish_models.dart';
import '../models/diary_models.dart';

abstract class DiaryRepository {
  Future<DailyDiary> getDiary(DateTime date);
  Future<FoodLogEntry> addEntry({
    required String nameUz,
    required MealSlot slot,
    required double weightG,
    required double kcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    FoodSource source = FoodSource.manual,
    int? dishId,
    DateTime? date,
  });
  Future<FoodLogEntry> addDish({
    required DishSummary dish,
    required double weightG,
    required MealSlot slot,
    DateTime? date,
  });
  Future<void> updateEntry(FoodLogEntry entry, {DateTime? date});
  Future<void> removeEntry(String entryId, {DateTime? date});
  Future<List<RecentFood>> getRecentFoods();
  Future<List<DiaryHistoryPoint>> getHistory({
    required int days,
    required int targetKcal,
  });
}

/// Mock diary until LOG-01 is backend-ready. Swap with `ApiDiaryRepository`
/// once `/api/v1/logs/*` is published in contracts.
class MockDiaryRepository implements DiaryRepository {
  MockDiaryRepository(this._store);

  final MockStore _store;

  int get _userId => _store.activeUserId;

  @override
  Future<DailyDiary> getDiary(DateTime date) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    return _store.diaryFor(_userId, date);
  }

  @override
  Future<FoodLogEntry> addEntry({
    required String nameUz,
    required MealSlot slot,
    required double weightG,
    required double kcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    FoodSource source = FoodSource.manual,
    int? dishId,
    DateTime? date,
  }) async {
    final entry = _store.newFoodLog(
      nameUz: nameUz,
      slot: slot,
      weightG: weightG,
      kcal: kcal,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      source: source,
      dishId: dishId,
    );
    _store.addFoodLog(_userId, entry, date ?? DateTime.now());
    return entry;
  }

  @override
  Future<FoodLogEntry> addDish({
    required DishSummary dish,
    required double weightG,
    required MealSlot slot,
    DateTime? date,
  }) {
    return addEntry(
      nameUz: dish.nameUz,
      slot: slot,
      weightG: weightG,
      kcal: dish.kcalForGrams(weightG),
      proteinG: dish.proteinForGrams(weightG),
      fatG: dish.fatForGrams(weightG),
      carbsG: dish.carbsForGrams(weightG),
      source: FoodSource.manual,
      dishId: dish.id,
      date: date,
    );
  }

  @override
  Future<void> updateEntry(FoodLogEntry entry, {DateTime? date}) async {
    _store.updateFoodLog(_userId, date ?? DateTime.now(), entry);
  }

  @override
  Future<void> removeEntry(String entryId, {DateTime? date}) async {
    _store.removeFoodLog(_userId, date ?? DateTime.now(), entryId);
  }

  @override
  Future<List<RecentFood>> getRecentFoods() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return List.unmodifiable(_store.recentFoods[_userId] ?? const []);
  }

  @override
  Future<List<DiaryHistoryPoint>> getHistory({
    required int days,
    required int targetKcal,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return List.unmodifiable(_store.diaryHistory(_userId, days, targetKcal));
  }
}

String diaryDateKey(DateTime date) => isoDate(date);
