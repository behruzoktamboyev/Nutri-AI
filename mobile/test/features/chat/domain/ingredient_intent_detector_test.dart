import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/chat/domain/ai_action.dart';
import 'package:nutri_ai/features/chat/domain/ai_action_parser.dart';
import 'package:nutri_ai/features/chat/domain/ingredient_intent_detector.dart';

void main() {
  test('detects trilingual ingredient requests', () {
    expect(
      IngredientIntentDetector.isIngredientRequest(
        'What can I cook with tomato and egg?',
      ),
      isTrue,
    );
    expect(
      IngredientIntentDetector.isIngredientRequest('Из чего приготовить ужин?'),
      isTrue,
    );
    expect(
      IngredientIntentDetector.isIngredientRequest('Masalliqlardan taom g\'oyasi'),
      isTrue,
    );
    expect(IngredientIntentDetector.isIngredientRequest('Salom'), isFalse);
  });

  test('fallback returns matched catalog IDs', () {
    final actions = IngredientIntentDetector.detectFallback(
      userMessage: 'What can I cook with tomato and egg?',
      assistantReply: 'Make an omelet with tomato and egg.',
      now: DateTime(2026, 12, 21),
    );
    final action = actions.single;
    expect(action.type, AiActionType.suggestIngredients);
    expect(action.ingredientIds, containsAll(['pomidor', 'tuxum']));
  });

  test('envelope parser rejects fabricated IDs into unmatched', () {
    final parsed = AiActionParser.parse(
      'Try this.\n```nutriai_action\n{"version":1,"type":"suggest_ingredients","ingredients":["pomidor","fake-id"]}\n```',
      now: DateTime(2026, 12, 21),
    );
    expect(parsed.actions.single.ingredientIds, ['pomidor']);
    expect(parsed.actions.single.unmatched, contains('fake-id'));
  });
}
