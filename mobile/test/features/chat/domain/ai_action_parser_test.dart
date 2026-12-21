import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/chat/domain/ai_action.dart';
import 'package:nutri_ai/features/chat/domain/ai_action_parser.dart';

void main() {
  test('parses meal and water blocks and strips them from visible text', () {
    const raw = '''
I noted your meal.
```nutriai_action
{"version":1,"type":"log_meal","date":"2026-12-21","meal_slot":"tushlik","items":[{"ingredient_slug":"pomidor","title_latin":"Pomidor","weight_g":150,"kcal":27,"protein_g":1.35,"fat_g":0.3,"carbs_g":5.85}]}
```
```nutriai_action
{"version":1,"type":"log_water","date":"2026-12-21","amount_ml":300}
```
''';
    final result = AiActionParser.parse(raw, now: DateTime(2026, 12, 21));
    expect(result.cleanText, 'I noted your meal.');
    expect(result.actions.length, 2);
    expect(result.actions.first.type, AiActionType.logMeal);
    expect(result.actions.first.items.first.weightG, 150);
    expect(result.actions.last.type, AiActionType.logWater);
    expect(result.actions.last.amountMl, 300);
  });

  test('parses suggest_ingredients with catalog matching', () {
    const raw = '''
Try these.
```nutriai_action
{"version":1,"type":"suggest_ingredients","ingredients":["pomidor","tuxum","made-up"],"unmatched":["ananas"]}
```
''';
    final result = AiActionParser.parse(raw, now: DateTime(2026, 12, 21));
    expect(result.actions.single.type, AiActionType.suggestIngredients);
    expect(result.actions.single.ingredientIds, containsAll(['pomidor', 'tuxum']));
    expect(result.actions.single.unmatched, containsAll(['made-up', 'ananas']));
  });

  test('drops malformed envelope without exposing raw JSON', () {
    const raw = '''
Text.
```nutriai_action
{"version":1,"type":"log_water","amount_ml":999999}
```
''';
    final result = AiActionParser.parse(raw, now: DateTime(2026, 12, 21));
    expect(result.cleanText, 'Text.');
    expect(result.actions, isEmpty);
    expect(result.malformedEnvelope, isTrue);
    expect(result.cleanText.contains('nutriai_action'), isFalse);
  });

  test('strips legacy dish/ingredient tags', () {
    final result = AiActionParser.parse(
      'Eat Choyxona palov [dish:1] with tomato [ing:18].',
      now: DateTime(2026, 12, 21),
    );
    expect(result.cleanText, 'Eat Choyxona palov with tomato.');
  });
}
