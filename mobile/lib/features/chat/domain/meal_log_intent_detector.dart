import '../../../core/l10n/food_text_normalizer.dart';
import '../../diary/models/diary_models.dart';
import '../../dishes/data/dish_intent_catalog.dart';
import '../../dishes/models/dish_models.dart';
import '../../ingredients/domain/ingredient_catalog.dart';
import 'ai_action.dart';

abstract final class MealLogIntentDetector {
  static final RegExp _question = RegExp(
    r"\?|nima|qanday|qancha|mumkinmi|kerakmi|bo['’ʻ]?ladimi|qaysi|как|что|сколько|можно ли|стоит ли|какой|какая|какие|what|how|should|can i|which|do i",
    caseSensitive: false,
  );
  static final RegExp _hypothetical = RegExp(
    r'agar|deylik|masalan|faraz|taxminan|если|например|допустим|(?:^|\s)if(?=\s|$)|suppose|maybe|would|could',
    caseSensitive: false,
  );
  static final RegExp _negation = RegExp(
    r"yemadim|ichmadim|yemayman|ichmayman|yemaganman|ichmaganman|yo['’ʻ]?q|emas|не ел|не ела|не пил|не пила|не буду|не ем|не пью|didn['’]?t|did not|haven['’]?t|hasn['’]?t|not eaten|not drink|no food",
    caseSensitive: false,
  );
  static final RegExp _waterWord = RegExp(
    r'вод|water|suv',
    caseSensitive: false,
  );
  static final RegExp _waterTrigger = RegExp(
    r'ichdim|ichdik|ichdi|ichganman|выпил|выпила|выпили|drank|drink|log',
    caseSensitive: false,
  );
  static final RegExp _mealTrigger = RegExp(
    r"yedim|yedi|yeganman|iste'mol qildim|nonushta qildim|tushlik qildim|kechki ovqat qildim|tamaddi qildim|съел|съела|поел|поела|(?:^|\s)(?:ел|ела)(?=\s|$)|i ate|i had|i've eaten|ate|log",
    caseSensitive: false,
  );

  static bool allowsExplicitConsumption(String message) {
    final lower = message.toLowerCase().trim();
    if (lower.isEmpty) return false;
    if (_question.hasMatch(lower)) return false;
    if (_hypothetical.hasMatch(lower)) return false;
    if (_negation.hasMatch(lower)) return false;
    return true;
  }

  static List<AiAction> detectAll({
    required String message,
    required DateTime now,
    List<DishSummary>? dishes,
  }) {
    final lower = message.toLowerCase().trim();
    if (lower.isEmpty || !allowsExplicitConsumption(message)) return const [];
    final actions = <AiAction>[];
    final date = _extractDate(lower, now);
    final stamp = now.microsecondsSinceEpoch;

    if (_waterTrigger.hasMatch(lower) && _waterWord.hasMatch(lower)) {
      final amount = _parseWaterMl(lower);
      if (amount != null && amount >= 1 && amount <= 5000) {
        actions.add(
          AiAction(
            id: 'fallback-$stamp-water',
            type: AiActionType.logWater,
            date: date,
            amountMl: amount,
          ),
        );
      }
    }

    if (_mealTrigger.hasMatch(lower)) {
      final dishMatches = dishes == null
          ? DishIntentCatalog.matchText(message)
          : _matchDishes(dishes, message);
      final ingredientMatches = IngredientCatalog.matchText(message);
      final items = <AiMealItem>[];
      final seen = <String>{};

      for (final dish in dishMatches) {
        if (items.length >= 8) break;
        if (!seen.add('dish-${dish.id}')) continue;
        final qty = _extractQuantity(
          lower,
          [dish.nameUz, dish.slug, ...dish.synonyms],
          baseGrams: dish.defaultPortionG.toDouble(),
        );
        final weight = qty.grams;
        items.add(
          AiMealItem(
            dishId: dish.id,
            titleLatin: dish.nameUz,
            weightG: weight,
            portionMultiplier: qty.multiplier,
            kcal: dish.kcalForGrams(weight),
            proteinG: dish.proteinForGrams(weight),
            fatG: dish.fatForGrams(weight),
            carbsG: dish.carbsForGrams(weight),
          ),
        );
      }

      final dishHaystack = dishMatches
          .map((d) => FoodTextNormalizer.lookupKey(d.nameUz))
          .join(' ');
      for (final ingredient in ingredientMatches) {
        if (items.length >= 8) break;
        final key = FoodTextNormalizer.lookupKey(ingredient.nameUz);
        if (dishHaystack.contains(key)) continue;
        if (!seen.add('ing-${ingredient.id}')) continue;
        final qty = _extractQuantity(
          lower,
          [ingredient.nameUz, ingredient.slug, ...ingredient.aliases],
          baseGrams: ingredient.defaultGrams,
        );
        final weight = qty.grams;
        items.add(
          AiMealItem(
            ingredientSlug: ingredient.id,
            titleLatin: ingredient.nameUz,
            weightG: weight,
            portionMultiplier: qty.multiplier,
            kcal: ingredient.kcalForGrams(weight),
            proteinG: ingredient.proteinForGrams(weight),
            fatG: ingredient.fatForGrams(weight),
            carbsG: ingredient.carbsForGrams(weight),
          ),
        );
      }

      if (items.isNotEmpty) {
        actions.add(
          AiAction(
            id: 'fallback-$stamp-meal',
            type: AiActionType.logMeal,
            date: date,
            mealSlot: _detectSlot(lower, now),
            items: items,
          ),
        );
      }
    }
    return actions;
  }

  static List<DishSummary> _matchDishes(
    List<DishSummary> dishes,
    String text,
  ) {
    final haystack = ' ${FoodTextNormalizer.lookupKey(text)} ';
    final matches = <int, DishSummary>{};
    for (final dish in dishes) {
      for (final candidate in [dish.nameUz, dish.slug, ...dish.synonyms]) {
        final key = FoodTextNormalizer.lookupKey(candidate);
        if (key.length >= 3 && haystack.contains(' $key ')) {
          matches[dish.id] = dish;
          break;
        }
      }
    }
    return matches.values.toList()
      ..sort((a, b) => b.nameUz.length.compareTo(a.nameUz.length));
  }

  static int? _parseWaterMl(String lower) {
    double? amount;
    final ml = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(ml|мл|milliliter|millilitr|миллилитр)',
      caseSensitive: false,
    ).firstMatch(lower);
    if (ml != null) {
      amount = double.tryParse(ml.group(1)!.replaceAll(',', '.'));
    }
    if (amount == null) {
      final liters = RegExp(
        r'(?<![a-zа-я])(\d+(?:[.,]\d+)?)\s*(l|л|litr|литр)(?![a-zа-я])',
        caseSensitive: false,
      ).firstMatch(lower);
      if (liters != null) {
        final value = double.tryParse(liters.group(1)!.replaceAll(',', '.'));
        if (value != null) amount = value * 1000;
      }
    }
    if (amount == null) {
      final countMatch = RegExp(
        r'(\d+(?:[.,]\d+)?)\s*(?:dona|stakan|стакан|бутылк\w*|shisha|piala|kosa|glass|cup|bottle)',
        caseSensitive: false,
      ).firstMatch(lower);
      double count = 1;
      if (countMatch != null) {
        count = double.tryParse(countMatch.group(1)!.replaceAll(',', '.')) ?? 1;
      } else if (RegExp(
        r'\b(bir yarim|полтора|half)\b',
        caseSensitive: false,
      ).hasMatch(lower)) {
        count = RegExp(r'\bhalf\b', caseSensitive: false).hasMatch(lower)
            ? 0.5
            : 1.5;
      }
      final unit = RegExp(
        r'(бутылк|bottle|shisha)',
        caseSensitive: false,
      ).hasMatch(lower)
          ? 500.0
          : RegExp(r'\b(cup|kosa|piala)\b', caseSensitive: false)
                  .hasMatch(lower)
              ? 240.0
              : 250.0;
      amount = count * unit;
    }
    return amount.round();
  }

  static MealSlot _detectSlot(String lower, DateTime now) {
    if (RegExp(r'nonushta|завтрак|breakfast', caseSensitive: false)
        .hasMatch(lower)) {
      return MealSlot.breakfast;
    }
    if (RegExp(r'tushlik|обед|lunch', caseSensitive: false).hasMatch(lower)) {
      return MealSlot.lunch;
    }
    if (RegExp(r'kechki|ужин|dinner|supper', caseSensitive: false)
        .hasMatch(lower)) {
      return MealSlot.dinner;
    }
    if (RegExp(r'tamaddi|перекус|snack', caseSensitive: false)
        .hasMatch(lower)) {
      return MealSlot.snack;
    }
    final hour = now.hour;
    if (hour >= 5 && hour <= 10) return MealSlot.breakfast;
    if (hour >= 11 && hour <= 15) return MealSlot.lunch;
    if (hour >= 16 && hour <= 21) return MealSlot.dinner;
    return MealSlot.snack;
  }

  static DateTime _extractDate(String lower, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (RegExp(r'kecha|вчера|yesterday', caseSensitive: false)
        .hasMatch(lower)) {
      return today.subtract(const Duration(days: 1));
    }
    return today;
  }

  static _Quantity _extractQuantity(
    String lower,
    List<String> names, {
    required double baseGrams,
  }) {
    final candidates = names
        .map((name) => FoodTextNormalizer.lookupKey(name))
        .where((name) => name.length >= 3)
        .toList();
    // Try the normalized display form against a lightly normalized lower
    // message for apostrophe-insensitive matching.
    final normalizedMessage = FoodTextNormalizer.lookupKey(lower);
    var position = -1;
    var matchedLength = 0;
    for (final name in candidates) {
      final idx = normalizedMessage.indexOf(name);
      if (idx >= 0) {
        position = idx;
        matchedLength = name.length;
        break;
      }
    }
    if (position < 0) {
      return _Quantity(baseGrams, 1);
    }
    final start = (position - 20).clamp(0, normalizedMessage.length);
    final end = (position + matchedLength + 30)
        .clamp(0, normalizedMessage.length);
    final window = normalizedMessage.substring(start, end);

    final kg = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|кг|kilogram|килограмм)',
      caseSensitive: false,
    ).firstMatch(window);
    if (kg != null) {
      final value = double.tryParse(kg.group(1)!.replaceAll(',', '.'));
      if (value != null && value > 0) return _Quantity(value * 1000, 1);
    }
    final grams = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(g|г|gr|gram|грамм|граммов)',
      caseSensitive: false,
    ).firstMatch(window);
    if (grams != null) {
      final value = double.tryParse(grams.group(1)!.replaceAll(',', '.'));
      if (value != null && value > 0) return _Quantity(value, 1);
    }
    final pieces = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(dona|donalar|шт|porsiya|порци\w*|piece|pieces|pcs)',
      caseSensitive: false,
    ).firstMatch(window);
    if (pieces != null) {
      final count = double.tryParse(pieces.group(1)!.replaceAll(',', '.'));
      if (count != null && count > 0) {
        return _Quantity(baseGrams * count, count);
      }
    }
    if (RegExp(r'\b(bir yarim|полтора)\b', caseSensitive: false)
        .hasMatch(window)) {
      return _Quantity(baseGrams * 1.5, 1.5);
    }
    if (RegExp(r'\bhalf\b', caseSensitive: false).hasMatch(window)) {
      return _Quantity(baseGrams * 0.5, 0.5);
    }
    return _Quantity(baseGrams, 1);
  }
}

class _Quantity {
  const _Quantity(this.grams, this.multiplier);

  final double grams;
  final double multiplier;
}
