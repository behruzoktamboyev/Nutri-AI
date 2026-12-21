class DishSummary {
  const DishSummary({
    required this.id,
    required this.slug,
    required this.nameUz,
    this.nameRu,
    this.nameEn,
    required this.synonyms,
    required this.category,
    required this.mealSlots,
    required this.prepTimeMin,
    required this.kcalPer100g,
    required this.proteinGPer100g,
    required this.fatGPer100g,
    required this.carbsGPer100g,
    required this.fiberGPer100g,
    required this.defaultPortionUnit,
    required this.defaultPortionG,
    required this.defaultPortionKcal,
    required this.allergens,
    required this.seasonalityTag,
    required this.estimatedCostUzs,
    required this.imageUrl,
    required this.verifiedByDietitian,
  });

  factory DishSummary.fromJson(Map<String, dynamic> json) {
    return DishSummary(
      id: (json['id'] as num).toInt(),
      slug: json['slug'] as String,
      nameUz: json['name_uz'] as String,
      nameRu: json['name_ru'] as String? ?? json['title_ru'] as String?,
      nameEn: json['name_en'] as String? ?? json['title_en'] as String?,
      synonyms: (json['synonyms'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      category: json['category'] as String? ?? '',
      mealSlots:
          (json['meal_slots'] as List? ?? []).map((e) => e.toString()).toList(),
      prepTimeMin: (json['prep_time_min'] as num?)?.toInt() ?? 0,
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinGPer100g: (json['protein_g_per_100g'] as num).toDouble(),
      fatGPer100g: (json['fat_g_per_100g'] as num).toDouble(),
      carbsGPer100g: (json['carbs_g_per_100g'] as num).toDouble(),
      fiberGPer100g: (json['fiber_g_per_100g'] as num?)?.toDouble() ?? 0,
      defaultPortionUnit: json['default_portion_unit'] as String? ?? 'porsiya',
      defaultPortionG: (json['default_portion_g'] as num).toInt(),
      defaultPortionKcal: (json['default_portion_kcal'] as num).toInt(),
      allergens:
          (json['allergens'] as List? ?? []).map((e) => e.toString()).toList(),
      seasonalityTag: json['seasonality_tag'] as String? ?? '',
      estimatedCostUzs: (json['estimated_cost_uzs'] as num?)?.toInt() ?? 0,
      imageUrl: json['image_url'] as String?,
      verifiedByDietitian: json['verified_by_dietitian'] as bool? ?? false,
    );
  }

  final int id;
  final String slug;
  final String nameUz;
  final String? nameRu;
  final String? nameEn;
  final List<String> synonyms;
  final String category;
  final List<String> mealSlots;
  final int prepTimeMin;
  final double kcalPer100g;
  final double proteinGPer100g;
  final double fatGPer100g;
  final double carbsGPer100g;
  final double fiberGPer100g;
  final String defaultPortionUnit;
  final int defaultPortionG;
  final int defaultPortionKcal;
  final List<String> allergens;
  final String seasonalityTag;
  final int estimatedCostUzs;
  final String? imageUrl;
  final bool verifiedByDietitian;

  double kcalForGrams(double grams) => kcalPer100g * grams / 100;
  double proteinForGrams(double grams) => proteinGPer100g * grams / 100;
  double fatForGrams(double grams) => fatGPer100g * grams / 100;
  double carbsForGrams(double grams) => carbsGPer100g * grams / 100;
}

class DishListResult {
  const DishListResult({
    required this.items,
    required this.total,
    required this.limit,
    required this.offset,
  });

  factory DishListResult.fromJson(Map<String, dynamic> json) {
    return DishListResult(
      items: (json['items'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DishSummary.fromJson)
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? 0,
      limit: (json['limit'] as num?)?.toInt() ?? 0,
      offset: (json['offset'] as num?)?.toInt() ?? 0,
    );
  }

  final List<DishSummary> items;
  final int total;
  final int limit;
  final int offset;
}

class DishVariant {
  const DishVariant({
    required this.id,
    required this.nameUz,
    required this.contextType,
    required this.fatProfile,
    required this.meatType,
    required this.portionUnit,
    required this.portionWeightG,
    required this.kcalPer100g,
    required this.proteinGPer100g,
    required this.fatGPer100g,
    required this.carbsGPer100g,
    required this.fiberGPer100g,
    required this.portionKcal,
    required this.portionProteinG,
    required this.portionFatG,
    required this.portionCarbsG,
    required this.portionFiberG,
    required this.estimatedPriceUzs,
  });

  factory DishVariant.fromJson(Map<String, dynamic> json) {
    return DishVariant(
      id: (json['id'] as num).toInt(),
      nameUz: json['name_uz'] as String,
      contextType: json['context_type'] as String? ?? 'home',
      fatProfile: json['fat_profile'] as String? ?? 'standard',
      meatType: json['meat_type'] as String? ?? '',
      portionUnit: json['portion_unit'] as String? ?? 'porsiya',
      portionWeightG: (json['portion_weight_g'] as num).toInt(),
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinGPer100g: (json['protein_g_per_100g'] as num).toDouble(),
      fatGPer100g: (json['fat_g_per_100g'] as num).toDouble(),
      carbsGPer100g: (json['carbs_g_per_100g'] as num).toDouble(),
      fiberGPer100g: (json['fiber_g_per_100g'] as num?)?.toDouble() ?? 0,
      portionKcal: (json['portion_kcal'] as num).toInt(),
      portionProteinG: (json['portion_protein_g'] as num).toDouble(),
      portionFatG: (json['portion_fat_g'] as num).toDouble(),
      portionCarbsG: (json['portion_carbs_g'] as num).toDouble(),
      portionFiberG: (json['portion_fiber_g'] as num?)?.toDouble() ?? 0,
      estimatedPriceUzs: (json['estimated_price_uzs'] as num?)?.toInt() ?? 0,
    );
  }

  final int id;
  final String nameUz;
  final String contextType;
  final String fatProfile;
  final String meatType;
  final String portionUnit;
  final int portionWeightG;
  final double kcalPer100g;
  final double proteinGPer100g;
  final double fatGPer100g;
  final double carbsGPer100g;
  final double fiberGPer100g;
  final int portionKcal;
  final double portionProteinG;
  final double portionFatG;
  final double portionCarbsG;
  final double portionFiberG;
  final int estimatedPriceUzs;
}

class DishIngredient {
  const DishIngredient({
    required this.id,
    this.ingredientId,
    required this.ingredientNameUz,
    required this.weightG,
  });

  factory DishIngredient.fromJson(Map<String, dynamic> json) {
    return DishIngredient(
      id: (json['id'] as num).toInt(),
      ingredientId: (json['ingredient_id'] as num?)?.toInt(),
      ingredientNameUz: json['ingredient_name_uz'] as String,
      weightG: (json['weight_g'] as num).toDouble(),
    );
  }

  final int id;
  final int? ingredientId;
  final String ingredientNameUz;
  final double weightG;
}

class DishDetail {
  const DishDetail({
    required this.id,
    required this.slug,
    required this.nameUz,
    this.nameRu,
    this.nameEn,
    required this.synonyms,
    required this.category,
    required this.mealSlots,
    required this.prepTimeMin,
    required this.kcalPer100g,
    required this.proteinGPer100g,
    required this.fatGPer100g,
    required this.carbsGPer100g,
    required this.fiberGPer100g,
    required this.defaultPortionUnit,
    required this.defaultPortionG,
    required this.defaultPortionKcal,
    required this.allergens,
    required this.seasonalityTag,
    required this.estimatedCostUzs,
    required this.imageUrl,
    required this.verifiedByDietitian,
    required this.descriptionUz,
    required this.localAvailability,
    required this.recipeStepsUz,
    required this.variants,
    required this.ingredients,
  });

  factory DishDetail.fromJson(Map<String, dynamic> json) {
    return DishDetail(
      id: (json['id'] as num).toInt(),
      slug: json['slug'] as String,
      nameUz: json['name_uz'] as String,
      nameRu: json['name_ru'] as String? ?? json['title_ru'] as String?,
      nameEn: json['name_en'] as String? ?? json['title_en'] as String?,
      synonyms: (json['synonyms'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      category: json['category'] as String? ?? '',
      mealSlots:
          (json['meal_slots'] as List? ?? []).map((e) => e.toString()).toList(),
      prepTimeMin: (json['prep_time_min'] as num?)?.toInt() ?? 0,
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinGPer100g: (json['protein_g_per_100g'] as num).toDouble(),
      fatGPer100g: (json['fat_g_per_100g'] as num).toDouble(),
      carbsGPer100g: (json['carbs_g_per_100g'] as num).toDouble(),
      fiberGPer100g: (json['fiber_g_per_100g'] as num?)?.toDouble() ?? 0,
      defaultPortionUnit: json['default_portion_unit'] as String? ?? 'porsiya',
      defaultPortionG: (json['default_portion_g'] as num).toInt(),
      defaultPortionKcal: (json['default_portion_kcal'] as num).toInt(),
      allergens:
          (json['allergens'] as List? ?? []).map((e) => e.toString()).toList(),
      seasonalityTag: json['seasonality_tag'] as String? ?? '',
      estimatedCostUzs: (json['estimated_cost_uzs'] as num?)?.toInt() ?? 0,
      imageUrl: json['image_url'] as String?,
      verifiedByDietitian: json['verified_by_dietitian'] as bool? ?? false,
      descriptionUz: json['description_uz'] as String? ?? '',
      localAvailability: json['local_availability'] as String? ?? '',
      recipeStepsUz: (json['recipe_steps_uz'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      variants: (json['variants'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DishVariant.fromJson)
          .toList(),
      ingredients: (json['ingredients'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(DishIngredient.fromJson)
          .toList(),
    );
  }

  final int id;
  final String slug;
  final String nameUz;
  final String? nameRu;
  final String? nameEn;
  final List<String> synonyms;
  final String category;
  final List<String> mealSlots;
  final int prepTimeMin;
  final double kcalPer100g;
  final double proteinGPer100g;
  final double fatGPer100g;
  final double carbsGPer100g;
  final double fiberGPer100g;
  final String defaultPortionUnit;
  final int defaultPortionG;
  final int defaultPortionKcal;
  final List<String> allergens;
  final String seasonalityTag;
  final int estimatedCostUzs;
  final String? imageUrl;
  final bool verifiedByDietitian;
  final String descriptionUz;
  final String localAvailability;
  final List<String> recipeStepsUz;
  final List<DishVariant> variants;
  final List<DishIngredient> ingredients;

  DishSummary toSummary() {
    return DishSummary(
      id: id,
      slug: slug,
      nameUz: nameUz,
      nameRu: nameRu,
      nameEn: nameEn,
      synonyms: synonyms,
      category: category,
      mealSlots: mealSlots,
      prepTimeMin: prepTimeMin,
      kcalPer100g: kcalPer100g,
      proteinGPer100g: proteinGPer100g,
      fatGPer100g: fatGPer100g,
      carbsGPer100g: carbsGPer100g,
      fiberGPer100g: fiberGPer100g,
      defaultPortionUnit: defaultPortionUnit,
      defaultPortionG: defaultPortionG,
      defaultPortionKcal: defaultPortionKcal,
      allergens: allergens,
      seasonalityTag: seasonalityTag,
      estimatedCostUzs: estimatedCostUzs,
      imageUrl: imageUrl,
      verifiedByDietitian: verifiedByDietitian,
    );
  }
}

class IngredientSummary {
  const IngredientSummary({
    required this.id,
    required this.nameUz,
    this.nameRu,
    this.nameEn,
    this.imageUrl,
    required this.kcalPer100g,
    required this.proteinPer100g,
    required this.fatPer100g,
    required this.carbsPer100g,
    required this.fiberPer100g,
    this.allergenTag,
    required this.isLocallyAvailable,
    required this.seasonalityTag,
    required this.estimatedPricePerKgUzs,
  });

  factory IngredientSummary.fromJson(Map<String, dynamic> json) {
    return IngredientSummary(
      id: (json['id'] as num).toInt(),
      nameUz: json['name_uz'] as String,
      nameRu: json['name_ru'] as String?,
      nameEn: json['name_en'] as String?,
      imageUrl: json['image_url'] as String?,
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinPer100g: (json['protein_per_100g'] as num).toDouble(),
      fatPer100g: (json['fat_per_100g'] as num).toDouble(),
      carbsPer100g: (json['carbs_per_100g'] as num).toDouble(),
      fiberPer100g: (json['fiber_per_100g'] as num?)?.toDouble() ?? 0,
      allergenTag: json['allergen_tag'] as String?,
      isLocallyAvailable: json['is_locally_available'] as bool? ?? true,
      seasonalityTag: json['seasonality_tag'] as String? ?? '',
      estimatedPricePerKgUzs:
          (json['estimated_price_per_kg_uzs'] as num?)?.toInt() ?? 0,
    );
  }

  final int id;
  final String nameUz;
  final String? nameRu;
  final String? nameEn;
  final String? imageUrl;
  final double kcalPer100g;
  final double proteinPer100g;
  final double fatPer100g;
  final double carbsPer100g;
  final double fiberPer100g;
  final String? allergenTag;
  final bool isLocallyAvailable;
  final String seasonalityTag;
  final int estimatedPricePerKgUzs;
}

class RecipeIngredientInput {
  const RecipeIngredientInput({
    required this.ingredientId,
    required this.weightG,
  });

  final int ingredientId;
  final double weightG;

  Map<String, dynamic> toJson() => {
        'ingredient_id': ingredientId,
        'weight_g': weightG,
      };
}

class RecipeNutritionSummary {
  const RecipeNutritionSummary({
    required this.servingsCount,
    required this.totalWeightG,
    required this.kcalPer100g,
    required this.proteinGPer100g,
    required this.fatGPer100g,
    required this.carbsGPer100g,
    required this.fiberGPer100g,
    required this.perServingWeightG,
    required this.perServingKcal,
    required this.perServingProteinG,
    required this.perServingFatG,
    required this.perServingCarbsG,
    required this.perServingFiberG,
  });

  factory RecipeNutritionSummary.fromJson(Map<String, dynamic> json) {
    return RecipeNutritionSummary(
      servingsCount: (json['servings_count'] as num).toInt(),
      totalWeightG: (json['total_weight_g'] as num).toDouble(),
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinGPer100g: (json['protein_g_per_100g'] as num).toDouble(),
      fatGPer100g: (json['fat_g_per_100g'] as num).toDouble(),
      carbsGPer100g: (json['carbs_g_per_100g'] as num).toDouble(),
      fiberGPer100g: (json['fiber_g_per_100g'] as num).toDouble(),
      perServingWeightG: (json['per_serving_weight_g'] as num).toDouble(),
      perServingKcal: (json['per_serving_kcal'] as num).toDouble(),
      perServingProteinG: (json['per_serving_protein_g'] as num).toDouble(),
      perServingFatG: (json['per_serving_fat_g'] as num).toDouble(),
      perServingCarbsG: (json['per_serving_carbs_g'] as num).toDouble(),
      perServingFiberG: (json['per_serving_fiber_g'] as num).toDouble(),
    );
  }

  final int servingsCount;
  final double totalWeightG;
  final double kcalPer100g;
  final double proteinGPer100g;
  final double fatGPer100g;
  final double carbsGPer100g;
  final double fiberGPer100g;
  final double perServingWeightG;
  final double perServingKcal;
  final double perServingProteinG;
  final double perServingFatG;
  final double perServingCarbsG;
  final double perServingFiberG;
}

class CustomRecipe {
  const CustomRecipe({
    required this.id,
    required this.userId,
    required this.nameUz,
    required this.portionUnit,
    required this.servingsCount,
    required this.totalWeightG,
    required this.kcalPer100g,
    required this.proteinGPer100g,
    required this.fatGPer100g,
    required this.carbsGPer100g,
    required this.fiberGPer100g,
    required this.perServingWeightG,
    required this.perServingKcal,
    required this.perServingProteinG,
    required this.perServingFatG,
    required this.perServingCarbsG,
    required this.perServingFiberG,
    required this.recipeStepsUz,
    required this.ingredients,
    required this.createdAt,
  });

  factory CustomRecipe.fromJson(Map<String, dynamic> json) {
    return CustomRecipe(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      nameUz: json['name_uz'] as String,
      portionUnit: json['portion_unit'] as String? ?? 'porsiya',
      servingsCount: (json['servings_count'] as num).toInt(),
      totalWeightG: (json['total_weight_g'] as num).toDouble(),
      kcalPer100g: (json['kcal_per_100g'] as num).toDouble(),
      proteinGPer100g: (json['protein_g_per_100g'] as num).toDouble(),
      fatGPer100g: (json['fat_g_per_100g'] as num).toDouble(),
      carbsGPer100g: (json['carbs_g_per_100g'] as num).toDouble(),
      fiberGPer100g: (json['fiber_g_per_100g'] as num).toDouble(),
      perServingWeightG: (json['per_serving_weight_g'] as num).toDouble(),
      perServingKcal: (json['per_serving_kcal'] as num).toDouble(),
      perServingProteinG: (json['per_serving_protein_g'] as num).toDouble(),
      perServingFatG: (json['per_serving_fat_g'] as num).toDouble(),
      perServingCarbsG: (json['per_serving_carbs_g'] as num).toDouble(),
      perServingFiberG: (json['per_serving_fiber_g'] as num).toDouble(),
      recipeStepsUz: (json['recipe_steps_uz'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      ingredients: (json['ingredients'] as List? ?? [])
          .map((e) => DishIngredient.fromJson(e as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  final int id;
  final int userId;
  final String nameUz;
  final String portionUnit;
  final int servingsCount;
  final double totalWeightG;
  final double kcalPer100g;
  final double proteinGPer100g;
  final double fatGPer100g;
  final double carbsGPer100g;
  final double fiberGPer100g;
  final double perServingWeightG;
  final double perServingKcal;
  final double perServingProteinG;
  final double perServingFatG;
  final double perServingCarbsG;
  final double perServingFiberG;
  final List<String> recipeStepsUz;
  final List<DishIngredient> ingredients;
  final DateTime createdAt;
}
