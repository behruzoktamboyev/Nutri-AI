import '../../../core/l10n/food_text_normalizer.dart';
import '../../ingredients/domain/ingredient_catalog.dart';
import 'ai_action.dart';

abstract final class IngredientIntentDetector {
  static final RegExp _request = RegExp(
    r"(masalliq|ingredient|retsept|recipe|nima tayyorla|nimadan tayyorla|taom g['’ʻ]?oyasi|что приготовить|из чего приготовить|ингредиент|рецепт|what can i cook|what to cook|what can i make)",
    caseSensitive: false,
  );

  static bool isIngredientRequest(String message) {
    return _request.hasMatch(message.toLowerCase());
  }

  static List<AiAction> detectFallback({
    required String userMessage,
    required String assistantReply,
    required DateTime now,
  }) {
    if (!isIngredientRequest(userMessage) &&
        !isIngredientRequest(assistantReply)) {
      return const [];
    }
    final combined = '$userMessage\n$assistantReply';
    final matches = IngredientCatalog.matchText(combined);
    final ids = matches.map((e) => e.id).toSet().toList();
    final unmatched = _unmatchedTerms(userMessage, ids);
    if (ids.isEmpty && unmatched.isEmpty) return const [];
    final today = DateTime(now.year, now.month, now.day);
    return [
      AiAction(
        id: 'fallback-${now.microsecondsSinceEpoch}-ingredients',
        type: AiActionType.suggestIngredients,
        date: today,
        ingredientIds: ids,
        unmatched: unmatched,
      ),
    ];
  }

  static List<String> _unmatchedTerms(String message, List<String> matched) {
    final results = <String>[];
    final parts = message.split(RegExp(r'[,;\n]+|(?:\s+(?:and|va|и)\s+)'));
    final stopWords = RegExp(
      r"\b(masalliq|ingredient|ingredients|retsept|recipe|what|can|i|cook|make|with|from|nima|tayyorla|nimadan|taom|g['’ʻ]?oyasi|что|приготовить|из|чего|ингредиент\w*|рецепт\w*)\b",
      caseSensitive: false,
    );
    for (final raw in parts) {
      var value = raw
          .replaceAll(RegExp(r'[?!.]+'), ' ')
          .replaceAll(stopWords, ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      value = FoodTextNormalizer.display(value);
      if (value.length < 2 || value.length > 50) continue;
      if (IngredientCatalog.findByNameOrSlug(value) != null) continue;
      if (FoodTextNormalizer.lookupKey(value).isEmpty) continue;
      if (results.any(
        (item) => FoodTextNormalizer.lookupKey(item) ==
            FoodTextNormalizer.lookupKey(value),
      )) {
        continue;
      }
      results.add(value);
      if (results.length >= 5) break;
    }
    return results;
  }
}
