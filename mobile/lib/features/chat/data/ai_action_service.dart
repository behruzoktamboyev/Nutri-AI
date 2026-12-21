import '../../../app/session_controller.dart';
import '../../../core/storage/app_data_cache.dart';
import '../../diary/data/diary_repository.dart';
import '../../diary/models/diary_models.dart';
import '../domain/ai_action.dart';

abstract final class AiActionService {
  static Future<AiAction> confirmMeal({
    required AiAction action,
    required DiaryRepository diaryRepository,
    required AppDataCache cache,
    required int? userId,
  }) async {
    final date = DateTime(action.date.year, action.date.month, action.date.day);
    final created = <FoodLogEntry>[];
    try {
      for (final item in action.items) {
        final entry = await diaryRepository.addEntry(
          nameUz: item.titleLatin,
          slot: action.mealSlot ?? MealSlot.lunch,
          weightG: item.weightG,
          kcal: item.kcal,
          proteinG: item.proteinG,
          fatG: item.fatG,
          carbsG: item.carbsG,
          source: FoodSource.manual,
          dishId: item.dishId,
          date: date,
        );
        created.add(entry);
      }
    } catch (_) {
      for (final entry in created) {
        try {
          await diaryRepository.removeEntry(entry.id, date: date);
        } catch (_) {
          // Best-effort rollback; the original error remains the source of truth.
        }
      }
      rethrow;
    }

    if (userId != null) {
      final cached =
          cache.readDiary(userId, date) ?? DailyDiary(date: date, entries: const []);
      final existingIds = cached.entries.map((e) => e.id).toSet();
      final merged = [
        ...cached.entries,
        ...created.where((entry) => existingIds.add(entry.id)),
      ];
      await cache.writeDiary(
        userId,
        DailyDiary(date: date, entries: merged),
      );
    }

    return action.copyWith(
      status: AiActionStatus.logged,
      createdEntryIds: created.map((e) => e.id).toList(),
      failed: false,
    );
  }

  static Future<AiAction> confirmWater({
    required AiAction action,
    required SessionController session,
  }) async {
    final amount = action.amountMl;
    if (amount == null || amount <= 0) {
      throw const FormatException('Invalid water amount');
    }
    await session.logWater(amount, date: action.date);
    return action.copyWith(status: AiActionStatus.logged, failed: false);
  }

  static Future<AiAction> undoMeal({
    required AiAction action,
    required DiaryRepository diaryRepository,
    required AppDataCache cache,
    required int? userId,
  }) async {
    final date = DateTime(action.date.year, action.date.month, action.date.day);
    for (final id in action.createdEntryIds) {
      await diaryRepository.removeEntry(id, date: date);
    }
    if (userId != null) {
      final cached = cache.readDiary(userId, date);
      if (cached != null) {
        final ids = action.createdEntryIds.toSet();
        final remaining =
            cached.entries.where((entry) => !ids.contains(entry.id)).toList();
        await cache.writeDiary(
          userId,
          DailyDiary(date: cached.date, entries: remaining),
        );
      }
    }
    return action.copyWith(
      status: AiActionStatus.pending,
      createdEntryIds: const [],
      failed: false,
    );
  }
}
