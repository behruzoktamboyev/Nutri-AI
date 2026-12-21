import 'ingredient.dart';
import 'ingredient_image_assets.dart';

/// Resolves every catalog ingredient to its explicit bundled WebP asset.
///
/// There is intentionally no slug guessing and no network fallback.
abstract final class IngredientImageResolver {
  static String? resolveBundledAsset(Ingredient ingredient) {
    return IngredientImageAssets.forId(ingredient.id);
  }

  static bool isCatalogSlug(String slug) {
    return IngredientImageAssets.byId.containsKey(slug);
  }
}
