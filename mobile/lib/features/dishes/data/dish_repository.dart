import '../../../core/network/api_exception.dart';
import '../models/dish_models.dart';

abstract class DishRepository {
  Future<DishListResult> searchDishes({
    String? query,
    String? category,
    String? mealSlot,
    List<String> excludeAllergens = const [],
    bool verifiedOnly = false,
    double? maxKcalPer100g,
    int limit = 20,
    int offset = 0,
  });
  Future<DishDetail> getDish(int dishId);
  Future<List<IngredientSummary>> listIngredients({
    String? query,
    int limit = 50,
  });
  Future<RecipeNutritionSummary> previewRecipeNutrition({
    required List<RecipeIngredientInput> ingredients,
    required int servingsCount,
  });
  Future<CustomRecipe> createCustomRecipe({
    required String nameUz,
    required String portionUnit,
    required int servingsCount,
    required List<RecipeIngredientInput> ingredients,
    required List<String> recipeStepsUz,
  });
  Future<List<CustomRecipe>> listCustomRecipes();
  Future<void> archiveCustomRecipe(int recipeId);
}

class ApiDishRepository implements DishRepository {
  ApiDishRepository(this._client);

  final ApiClient _client;

  @override
  Future<DishListResult> searchDishes({
    String? query,
    String? category,
    String? mealSlot,
    List<String> excludeAllergens = const [],
    bool verifiedOnly = false,
    double? maxKcalPer100g,
    int limit = 20,
    int offset = 0,
  }) async {
    final json = await _client.get(
      '/api/v1/dishes',
      authenticated: false,
      query: {
        'q': query,
        'category': category,
        'meal_slot': mealSlot,
        'exclude_allergen':
            excludeAllergens.isEmpty ? null : excludeAllergens,
        'verified_only': verifiedOnly,
        'max_kcal_per_100g': maxKcalPer100g,
        'limit': limit,
        'offset': offset,
      },
    );
    return DishListResult.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<DishDetail> getDish(int dishId) async {
    final json = await _client.get(
      '/api/v1/dishes/$dishId',
      authenticated: false,
    );
    return DishDetail.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<List<IngredientSummary>> listIngredients({
    String? query,
    int limit = 50,
  }) async {
    final json = await _client.get(
      '/api/v1/ingredients',
      authenticated: false,
      query: {
        'q': query,
        'limit': limit,
      },
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(IngredientSummary.fromJson)
        .toList();
  }

  @override
  Future<RecipeNutritionSummary> previewRecipeNutrition({
    required List<RecipeIngredientInput> ingredients,
    required int servingsCount,
  }) async {
    final json = await _client.post(
      '/api/v1/recipes/preview-nutrition',
      body: {
        'servings_count': servingsCount,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
      },
    );
    return RecipeNutritionSummary.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<CustomRecipe> createCustomRecipe({
    required String nameUz,
    required String portionUnit,
    required int servingsCount,
    required List<RecipeIngredientInput> ingredients,
    required List<String> recipeStepsUz,
  }) async {
    final json = await _client.post(
      '/api/v1/recipes',
      body: {
        'name_uz': nameUz,
        'portion_unit': portionUnit,
        'servings_count': servingsCount,
        'ingredients': ingredients.map((e) => e.toJson()).toList(),
        'recipe_steps_uz': recipeStepsUz,
      },
    );
    return CustomRecipe.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<List<CustomRecipe>> listCustomRecipes() async {
    final json = await _client.get('/api/v1/recipes');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(CustomRecipe.fromJson)
        .toList();
  }

  @override
  Future<void> archiveCustomRecipe(int recipeId) async {
    await _client.delete('/api/v1/recipes/$recipeId');
  }
}
