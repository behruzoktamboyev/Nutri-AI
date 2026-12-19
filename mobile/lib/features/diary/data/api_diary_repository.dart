import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../dishes/models/dish_models.dart';
import '../../photo/data/api_photo_repository.dart';
import '../models/diary_models.dart';
import 'diary_repository.dart';

class ApiDiaryRepository implements DiaryRepository {
  ApiDiaryRepository(this._client, {ApiPhotoRepository? photoRepository})
      : _photoRepository = photoRepository;

  final ApiClient _client;
  final ApiPhotoRepository? _photoRepository;

  @override
  Future<DailyDiary> getDiary(DateTime date) async {
    final json = await _client.get(
      '/api/v1/logs/daily',
      query: {'date': isoDate(date)},
    ) as Map<String, dynamic>;

    final slots = (json['slots'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    final entries = <FoodLogEntry>[];
    for (final slotJson in slots) {
      final rawEntries = (slotJson['entries'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      entries.addAll(rawEntries.map(_parseLogEntry));
    }
    return DailyDiary(date: dateOnly(date), entries: entries);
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
    // HomeScreen calls `markChecked` right after `addEntry(source: FoodSource.plan)`,
    // which invokes `POST /api/v1/logs/from-plan/{item_id}` on the backend.
    if (source == FoodSource.plan) {
      return FoodLogEntry(
        id: 'pending-plan-${DateTime.now().millisecondsSinceEpoch}',
        nameUz: nameUz,
        mealSlot: slot,
        weightG: weightG,
        kcal: kcal,
        proteinG: proteinG,
        fatG: fatG,
        carbsG: carbsG,
        source: FoodSource.plan,
        consumedAt: DateTime.now(),
        dishId: dishId,
      );
    }

    // PhotoReviewScreen calls `photoRepository.saveCorrection` (which invokes
    // `POST /api/v1/photo-analyses/{id}/confirm` and writes `food_logs` on the server)
    // right before calling `diaryRepository.addEntry(source: FoodSource.photo)`.
    if (source == FoodSource.photo && _photoRepository != null) {
      final confirmed = _photoRepository.consumeLastConfirmedLog(
        nameUz: nameUz,
        slot: slot,
      );
      if (confirmed != null) return confirmed;
    }

    final body = <String, dynamic>{
      'logged_date': isoDate(date ?? DateTime.now()),
      'meal_slot': slot.wire,
      'weight_g': weightG > 0 ? weightG : 100.0,
      if (dishId != null)
        'dish_id': dishId
      else ...{
        'title_uz': nameUz.trim().length >= 2 ? nameUz.trim() : 'Taom',
        'kcal': kcal.round().clamp(0, 5000),
        'protein_g': proteinG,
        'fat_g': fatG,
        'carbs_g': carbsG,
      },
    };

    final json = await _client.post('/api/v1/logs/manual', body: body);
    return _parseLogEntry(json as Map<String, dynamic>);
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
    await _client.patch(
      '/api/v1/logs/${entry.id}',
      body: {
        'weight_g': entry.weightG,
        'kcal': entry.kcal.round(),
        'protein_g': entry.proteinG,
        'fat_g': entry.fatG,
        'carbs_g': entry.carbsG,
        'meal_slot': entry.mealSlot.wire,
      },
    );
  }

  @override
  Future<void> removeEntry(String entryId, {DateTime? date}) async {
    await _client.delete('/api/v1/logs/$entryId');
  }

  @override
  Future<List<RecentFood>> getRecentFoods() async {
    final json =
        await _client.get('/api/v1/logs/recents-favorites') as Map<String, dynamic>;
    final favs = (json['favorites'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    final recents = (json['recents'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();

    final seen = <String>{};
    final result = <RecentFood>[];
    for (final item in [...favs, ...recents]) {
      final name = item['title_uz'] as String? ?? '';
      if (name.isEmpty || !seen.add(name)) continue;
      result.add(
        RecentFood(
          nameUz: name,
          dishId: (item['dish_id'] as num?)?.toInt(),
          weightG: (item['weight_g'] as num?)?.toDouble() ?? 100,
          kcal: (item['kcal'] as num?)?.toDouble() ?? 0,
          proteinG: (item['protein_g'] as num?)?.toDouble() ?? 0,
          fatG: (item['fat_g'] as num?)?.toDouble() ?? 0,
          carbsG: (item['carbs_g'] as num?)?.toDouble() ?? 0,
        ),
      );
    }
    return result;
  }

  @override
  Future<List<DiaryHistoryPoint>> getHistory({
    required int days,
    required int targetKcal,
  }) async {
    final end = dateOnly(DateTime.now());
    final start = end.subtract(Duration(days: days - 1));
    final months = <String>{
      '${start.year}-${start.month.toString().padLeft(2, '0')}',
      '${end.year}-${end.month.toString().padLeft(2, '0')}',
    };

    final byDate = <String, Map<String, dynamic>>{};
    for (final m in months) {
      final cal = await _client.get(
        '/api/v1/logs/calendar',
        query: {'month': m},
      ) as Map<String, dynamic>;
      final calDays = (cal['days'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      for (final d in calDays) {
        final key = d['logged_date'] as String? ?? '';
        if (key.isNotEmpty) byDate[key] = d;
      }
    }

    final points = <DiaryHistoryPoint>[];
    for (var i = 0; i < days; i++) {
      final day = start.add(Duration(days: i));
      final row = byDate[isoDate(day)];
      points.add(
        DiaryHistoryPoint(
          date: day,
          kcal: (row?['consumed_kcal'] as num?)?.toDouble() ?? 0,
          targetKcal: (row?['target_kcal'] as num?)?.toDouble() ??
              targetKcal.toDouble(),
          proteinG: (row?['protein_g'] as num?)?.toDouble() ?? 0,
          fatG: (row?['fat_g'] as num?)?.toDouble() ?? 0,
          carbsG: (row?['carbs_g'] as num?)?.toDouble() ?? 0,
          waterMl: 0,
        ),
      );
    }
    return points;
  }

  FoodLogEntry _parseLogEntry(Map<String, dynamic> json) {
    final sourceWire = json['source_type'] as String? ?? 'manual_dish';
    final source = switch (sourceWire) {
      'planned' => FoodSource.plan,
      'photo_ai' => FoodSource.photo,
      'partner_order' => FoodSource.order,
      _ => FoodSource.manual,
    };
    return FoodLogEntry(
      id: json['id'].toString(),
      nameUz: json['title_uz'] as String? ?? 'Taom',
      mealSlot: MealSlot.fromWire(json['meal_slot'] as String?),
      weightG: (json['weight_g'] as num?)?.toDouble() ?? 100,
      kcal: (json['kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      source: source,
      consumedAt: DateTime.tryParse(json['logged_at'] as String? ?? '') ??
          DateTime.now(),
      dishId: (json['dish_id'] as num?)?.toInt(),
      sourceNote: json['notes'] as String?,
    );
  }
}
