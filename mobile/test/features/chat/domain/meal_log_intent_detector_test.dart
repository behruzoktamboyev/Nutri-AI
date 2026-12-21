import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/chat/domain/ai_action.dart';
import 'package:nutri_ai/features/chat/domain/meal_log_intent_detector.dart';
import 'package:nutri_ai/features/diary/models/diary_models.dart';

void main() {
  test('logs ingredient with grams and computes macros', () {
    final actions = MealLogIntentDetector.detectAll(
      message: "Men 300 g tovuq ko'kragi yedim",
      now: DateTime(2026, 12, 21, 13),
    );
    final meal = actions.where((a) => a.type == AiActionType.logMeal).single;
    expect(meal.mealSlot, MealSlot.lunch);
    final item = meal.items.single;
    expect(item.ingredientSlug, 'tovuq-kokragi');
    expect(item.weightG, 300);
    expect(item.kcal, closeTo(345, 0.1));
  });

  test('parses water volume units and multipliers', () {
    final actions = MealLogIntentDetector.detectAll(
      message: 'Men 1.5 l suv ichdim',
      now: DateTime(2026, 12, 21, 9),
    );
    expect(actions.single.type, AiActionType.logWater);
    expect(actions.single.amountMl, 1500);

    final glasses = MealLogIntentDetector.detectAll(
      message: '2 stakan suv ichdim',
      now: DateTime(2026, 12, 21, 9),
    );
    expect(glasses.single.amountMl, 500);
  });

  test('defaults meal slot from local hour', () {
    final breakfast = MealLogIntentDetector.detectAll(
      message: 'non yedim',
      now: DateTime(2026, 12, 21, 8),
    );
    expect(breakfast.single.mealSlot, MealSlot.breakfast);
    final dinner = MealLogIntentDetector.detectAll(
      message: 'non yedim',
      now: DateTime(2026, 12, 21, 19),
    );
    expect(dinner.single.mealSlot, MealSlot.dinner);
  });

  test('rejects questions, hypotheticals and negations', () {
    final now = DateTime(2026, 12, 21, 12);
    for (final message in [
      'Non yedimmi?',
      'Agar non yedim desam?',
      'Men non yemadim',
      'What did I eat?',
      'Should I drink water?',
      'I did not drink water',
      'Если я съел хлеб?',
      'Я не пил воду',
    ]) {
      expect(
        MealLogIntentDetector.detectAll(message: message, now: now),
        isEmpty,
        reason: message,
      );
    }
  });
}
