import 'dart:convert';

import '../../diary/models/diary_models.dart';
import '../../ingredients/domain/ingredient_catalog.dart';
import 'ai_action.dart';
import 'ai_chat_error.dart';

class ParsedAiReply {
  const ParsedAiReply({
    required this.cleanText,
    required this.actions,
    this.malformedEnvelope = false,
  });

  final String cleanText;
  final List<AiAction> actions;
  final bool malformedEnvelope;
}

abstract final class AiActionParser {
  static final RegExp _fence = RegExp(
    r'```nutriai_action\b[\s\S]*?(?:```|$)',
    caseSensitive: false,
  );
  static final RegExp _fenceBody = RegExp(
    r'```nutriai_action\b\s*([\s\S]*?)```',
    caseSensitive: false,
  );

  static ParsedAiReply parse(String raw, {DateTime? now}) {
    final matches = _fenceBody.allMatches(raw).toList();
    var malformed = false;
    final actions = <AiAction>[];
    var index = 0;
    for (final match in matches) {
      final body = (match.group(1) ?? '').trim();
      index++;
      final decoded = _tryDecode(body);
      if (decoded == null) {
        malformed = true;
        continue;
      }
      final parsed = _parseAction(
        decoded,
        fallbackId: 'action-${(now ?? DateTime.now()).microsecondsSinceEpoch}-$index',
        now: now ?? DateTime.now(),
      );
      if (parsed == null) {
        malformed = true;
      } else {
        actions.add(parsed);
      }
    }
    var clean = raw.replaceAll(_fence, '').replaceAll(_fenceBody, '');
    clean = sanitizeAiReplyTags(clean);
    clean = clean.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
    return ParsedAiReply(
      cleanText: clean,
      actions: actions,
      malformedEnvelope: malformed,
    );
  }

  static Map<String, dynamic>? _tryDecode(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
    return null;
  }

  static AiAction? _parseAction(
    Map<String, dynamic> json, {
    required String fallbackId,
    required DateTime now,
  }) {
    if ((json['version'] as num?)?.toInt() != 1) return null;
    final typeName = json['type'] as String? ?? '';
    final today = DateTime(now.year, now.month, now.day);
    DateTime? parseDate(String? raw) {
      if (raw == null || raw.trim().isEmpty) return today;
      final parsed = DateTime.tryParse(raw.trim());
      if (parsed == null) return null;
      final date = DateTime(parsed.year, parsed.month, parsed.day);
      if (date.isAfter(today)) return null;
      return date;
    }

    final date = parseDate(json['date'] as String?);
    if (date == null) return null;

    switch (typeName) {
      case 'log_water':
        final amount = (json['amount_ml'] as num?)?.round();
        if (amount == null || amount < 1 || amount > 5000) return null;
        return AiAction(
          id: '${fallbackId}-water',
          type: AiActionType.logWater,
          date: date,
          amountMl: amount,
        );
      case 'log_meal':
        final slotValue = json['meal_slot'] as String?;
        final slot = MealSlot.values
            .where((item) => item.wire == slotValue)
            .firstOrNull;
        if (slot == null) return null;
        final rawItems = json['items'];
        if (rawItems is! List || rawItems.isEmpty || rawItems.length > 8) {
          return null;
        }
        final items = <AiMealItem>[];
        for (final raw in rawItems) {
          if (raw is! Map) return null;
          final item = _parseMealItem(
            Map<String, dynamic>.from(raw),
            fallbackWeight: null,
          );
          if (item == null) return null;
          items.add(item);
        }
        return AiAction(
          id: '${fallbackId}-meal',
          type: AiActionType.logMeal,
          date: date,
          mealSlot: slot,
          items: items,
        );
      case 'suggest_ingredients':
        final rawIds = (json['ingredients'] as List? ?? const [])
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty);
        final matched = <String>[];
        final unmatched = <String>[
          ...(json['unmatched'] as List? ?? const [])
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty),
        ];
        for (final raw in rawIds) {
          final ingredient = IngredientCatalog.findByNameOrSlug(raw);
          if (ingredient != null) {
            if (!matched.contains(ingredient.id)) matched.add(ingredient.id);
          } else if (!unmatched.contains(raw)) {
            unmatched.add(raw);
          }
        }
        if (matched.isEmpty && unmatched.isEmpty) return null;
        return AiAction(
          id: '${fallbackId}-ingredients',
          type: AiActionType.suggestIngredients,
          date: date,
          ingredientIds: matched,
          unmatched: unmatched,
        );
    }
    return null;
  }

  static AiMealItem? _parseMealItem(
    Map<String, dynamic> json, {
    required double? fallbackWeight,
  }) {
    final dishId = (json['dish_id'] as num?)?.toInt();
    final ingredientSlug = (json['ingredient_slug'] as String?)?.trim();
    final title = (json['title_latin'] as String?)?.trim() ?? '';
    if (dishId == null && (ingredientSlug == null || ingredientSlug.isEmpty)) {
      if (title.length < 2) return null;
    }
    var weight = (json['weight_g'] as num?)?.toDouble() ?? fallbackWeight;
    final multiplier = (json['portion_multiplier'] as num?)?.toDouble();
    if (weight != null && (weight < 1 || weight > 5000)) return null;
    if (multiplier != null && (multiplier < 0.1 || multiplier > 10)) {
      return null;
    }
    final kcal = (json['kcal'] as num?)?.toDouble();
    final protein = (json['protein_g'] as num?)?.toDouble() ?? 0;
    final fat = (json['fat_g'] as num?)?.toDouble() ?? 0;
    final carbs = (json['carbs_g'] as num?)?.toDouble() ?? 0;
    if (kcal == null || kcal < 0 || kcal > 5000) return null;
    if (protein < 0 || protein > 300 || fat < 0 || fat > 300) return null;
    if (carbs < 0 || carbs > 500) return null;

    String resolvedTitle = title;
    double resolvedWeight = weight ?? 100;
    double resolvedKcal = kcal;
    double resolvedProtein = protein;
    double resolvedFat = fat;
    double resolvedCarbs = carbs;
    if (ingredientSlug != null && ingredientSlug.isNotEmpty) {
      final ingredient = IngredientCatalog.bySlug(ingredientSlug) ??
          IngredientCatalog.findByNameOrSlug(ingredientSlug);
      if (ingredient == null) return null;
      resolvedTitle = ingredient.nameUz;
      resolvedWeight = weight ?? ingredient.defaultGrams;
      if (kcal == 0) {
        resolvedKcal = ingredient.kcalForGrams(resolvedWeight);
        resolvedProtein = ingredient.proteinForGrams(resolvedWeight);
        resolvedFat = ingredient.fatForGrams(resolvedWeight);
        resolvedCarbs = ingredient.carbsForGrams(resolvedWeight);
      }
    }
    if (resolvedWeight < 1 || resolvedWeight > 5000) return null;
    return AiMealItem(
      dishId: dishId,
      ingredientSlug: ingredientSlug,
      titleLatin: resolvedTitle,
      weightG: resolvedWeight,
      portionMultiplier: multiplier ?? 1,
      kcal: resolvedKcal,
      proteinG: resolvedProtein,
      fatG: resolvedFat,
      carbsG: resolvedCarbs,
    );
  }

  static AiMealItem? buildMealItemFromIngredient({
    required String slug,
    double? grams,
  }) {
    return _parseMealItem(
      {
        'ingredient_slug': slug,
        'weight_g': grams,
        'kcal': 0,
        'protein_g': 0,
        'fat_g': 0,
        'carbs_g': 0,
      },
      fallbackWeight: grams,
    );
  }
}
