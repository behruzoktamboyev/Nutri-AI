import '../../../core/l10n/food_text_normalizer.dart';
import '../models/dish_models.dart';
import 'dish_repository.dart';

/// Lazy in-memory dish lookup used by deterministic logging fallback. Dish IDs
/// come only from the real/mock repository; nothing is fabricated.
abstract final class DishIntentCatalog {
  static List<DishSummary> _dishes = const [];
  static bool _loaded = false;
  static Future<void>? _loading;

  static Future<void> ensureLoaded(DishRepository repository) {
    if (_loaded) return Future<void>.value();
    return _loading ??= _load(repository);
  }

  static Future<void> _load(DishRepository repository) async {
    try {
      final result = await repository.searchDishes(limit: 100);
      _dishes = result.items;
      _loaded = true;
    } catch (_) {
      // Keep empty; ingredient and water fallbacks still work.
    } finally {
      _loading = null;
    }
  }

  static void setForTest(List<DishSummary> dishes) {
    _dishes = dishes;
    _loaded = true;
  }

  static List<DishSummary> get all => List.unmodifiable(_dishes);

  static List<DishSummary> matchText(String text) {
    final haystack = ' ${FoodTextNormalizer.lookupKey(text)} ';
    final matches = <int, DishSummary>{};
    for (final dish in _dishes) {
      final candidates = [dish.nameUz, dish.slug, ...dish.synonyms];
      for (final candidate in candidates) {
        final key = FoodTextNormalizer.lookupKey(candidate);
        if (key.length < 3) continue;
        if (haystack.contains(' $key ')) {
          matches[dish.id] = dish;
          break;
        }
      }
    }
    return matches.values.toList()
      ..sort((a, b) => b.nameUz.length.compareTo(a.nameUz.length));
  }
}
