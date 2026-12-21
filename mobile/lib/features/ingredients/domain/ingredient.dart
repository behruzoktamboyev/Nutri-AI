import '../../../core/l10n/food_localization.dart';
import '../../../core/l10n/food_text_normalizer.dart';
import '../../../l10n/generated/app_localizations.dart';

enum IngredientCategory {
  meatFish,
  eggsDairy,
  grains,
  legumes,
  vegetables,
  greens,
  fruits,
  oilsFats,
  nuts,
  beverages,
  spicesSweets,
  other;

  String label(AppLocalizations l10n) {
    return switch (this) {
      IngredientCategory.meatFish => l10n.ingredientCatMeatFish,
      IngredientCategory.eggsDairy => l10n.ingredientCatEggsDairy,
      IngredientCategory.grains => l10n.ingredientCatGrains,
      IngredientCategory.legumes => l10n.ingredientCatLegumes,
      IngredientCategory.vegetables => l10n.ingredientCatVegetables,
      IngredientCategory.greens => l10n.ingredientCatGreens,
      IngredientCategory.fruits => l10n.ingredientCatFruits,
      IngredientCategory.oilsFats => l10n.ingredientCatOilsFats,
      IngredientCategory.nuts => l10n.ingredientCatNuts,
      IngredientCategory.beverages => l10n.ingredientCatBeverages,
      IngredientCategory.spicesSweets => l10n.ingredientCatSpicesSweets,
      IngredientCategory.other => l10n.ingredientCatOther,
    };
  }
}

class Ingredient {
  const Ingredient({
    required this.id,
    this.backendId,
    required this.slug,
    required this.category,
    required this.nameUz,
    required this.nameRu,
    required this.nameEn,
    required this.aliases,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.fatPer100g,
    required this.carbsPer100g,
    required this.fiberPer100g,
    required this.defaultGrams,
    this.allergenTag,
  });

  final String id;
  final int? backendId;
  final String slug;
  final IngredientCategory category;
  final String nameUz;
  final String nameRu;
  final String nameEn;
  final List<String> aliases;
  final double kcalPer100g;
  final double proteinPer100g;
  final double fatPer100g;
  final double carbsPer100g;
  final double fiberPer100g;
  final double defaultGrams;
  final String? allergenTag;

  String name(String languageCode) {
    return FoodLocalization.resolve(
      raw: nameUz,
      languageCode: languageCode,
      slug: slug,
      uz: nameUz,
      ru: nameRu,
      en: nameEn,
    );
  }

  String get normalizedName => FoodTextNormalizer.lookupKey(nameUz);

  List<String> get searchTokens => [
        nameUz,
        nameRu,
        nameEn,
        slug,
        ...aliases,
      ].map(FoodTextNormalizer.lookupKey).where((e) => e.isNotEmpty).toList();

  double kcalForGrams(double grams) => kcalPer100g * grams / 100;
  double proteinForGrams(double grams) => proteinPer100g * grams / 100;
  double fatForGrams(double grams) => fatPer100g * grams / 100;
  double carbsForGrams(double grams) => carbsPer100g * grams / 100;
  double fiberForGrams(double grams) => fiberPer100g * grams / 100;
}
