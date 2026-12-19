import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../models/dish_models.dart';
import 'dish_repository.dart';

/// Deterministic local Uzbek dish catalog for mock mode and offline demos.
/// Backend seeds 48 canonical dishes when `USE_MOCK_API=false`.
class MockDishRepository implements DishRepository {
  MockDishRepository(this._store) {
    _dishes = _seedDishes();
    _ingredients = _seedIngredients();
  }

  final MockStore _store;
  late final List<DishDetail> _dishes;
  late final List<IngredientSummary> _ingredients;
  final List<CustomRecipe> _customRecipes = [];

  static const List<String> _categoryOrder = [
    'nonushta',
    'asosiy_taom',
    'shorva',
    'salat',
    'pishiriq',
    'ichimlik',
    'tamaddi',
  ];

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
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final normalizedQuery = query == null ? '' : _normalize(query);
    final excluded = excludeAllergens
        .map((e) => _normalize(e))
        .where((e) => e.isNotEmpty)
        .toList();

    final filtered = _dishes.where((dish) {
      if (category != null && category.isNotEmpty && dish.category != category) {
        return false;
      }
      if (mealSlot != null && mealSlot.isNotEmpty) {
        if (!dish.mealSlots.contains(mealSlot)) return false;
      }
      if (verifiedOnly && !dish.verifiedByDietitian) return false;
      if (maxKcalPer100g != null && dish.kcalPer100g > maxKcalPer100g) {
        return false;
      }
      if (excluded.isNotEmpty) {
        final hasExcluded = dish.allergens.any(
          (allergen) => excluded.any(
            (item) => _normalize(allergen).contains(item),
          ),
        );
        if (hasExcluded) return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final haystack = _normalize(
          '${dish.nameUz} ${dish.synonyms.join(' ')} ${dish.category}',
        );
        if (!haystack.contains(normalizedQuery)) return false;
      }
      return true;
    }).toList()
      ..sort((a, b) {
        final catA = _categoryOrder.indexOf(a.category);
        final catB = _categoryOrder.indexOf(b.category);
        if (normalizedQuery.isNotEmpty) {
          final startsA = _normalize(a.nameUz).startsWith(normalizedQuery);
          final startsB = _normalize(b.nameUz).startsWith(normalizedQuery);
          if (startsA != startsB) return startsA ? -1 : 1;
        }
        return catA.compareTo(catB);
      });

    final slice = filtered.skip(offset).take(limit).map((e) => e.toSummary()).toList();
    return DishListResult(
      items: slice,
      total: filtered.length,
      limit: limit,
      offset: offset,
    );
  }

  @override
  Future<DishDetail> getDish(int dishId) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final dish = _dishes.where((item) => item.id == dishId).firstOrNull;
    if (dish == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Taom topilmadi.',
        statusCode: 404,
      );
    }
    return dish;
  }

  @override
  Future<List<IngredientSummary>> listIngredients({
    String? query,
    int limit = 50,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final normalizedQuery = query == null ? '' : _normalize(query);
    final filtered = _ingredients.where((ingredient) {
      if (normalizedQuery.isEmpty) return true;
      return _normalize(ingredient.nameUz).contains(normalizedQuery);
    }).take(limit).toList();
    return filtered;
  }

  @override
  Future<RecipeNutritionSummary> previewRecipeNutrition({
    required List<RecipeIngredientInput> ingredients,
    required int servingsCount,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    return _calculateRecipe(ingredients, servingsCount);
  }

  @override
  Future<CustomRecipe> createCustomRecipe({
    required String nameUz,
    required String portionUnit,
    required int servingsCount,
    required List<RecipeIngredientInput> ingredients,
    required List<String> recipeStepsUz,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final summary = _calculateRecipe(ingredients, servingsCount);
    final lines = ingredients.map((input) {
      final ingredient = _ingredients.firstWhere(
        (item) => item.id == input.ingredientId,
        orElse: () => _ingredients.first,
      );
      return DishIngredient(
        id: _customRecipes.length * 100 + input.ingredientId,
        ingredientId: input.ingredientId,
        ingredientNameUz: ingredient.nameUz,
        weightG: input.weightG,
      );
    }).toList();

    final recipe = CustomRecipe(
      id: 5000 + _customRecipes.length,
      userId: _store.activeUserId,
      nameUz: nameUz,
      portionUnit: portionUnit,
      servingsCount: servingsCount,
      totalWeightG: summary.totalWeightG,
      kcalPer100g: summary.kcalPer100g,
      proteinGPer100g: summary.proteinGPer100g,
      fatGPer100g: summary.fatGPer100g,
      carbsGPer100g: summary.carbsGPer100g,
      fiberGPer100g: summary.fiberGPer100g,
      perServingWeightG: summary.perServingWeightG,
      perServingKcal: summary.perServingKcal,
      perServingProteinG: summary.perServingProteinG,
      perServingFatG: summary.perServingFatG,
      perServingCarbsG: summary.perServingCarbsG,
      perServingFiberG: summary.perServingFiberG,
      recipeStepsUz: recipeStepsUz,
      ingredients: lines,
      createdAt: DateTime.now(),
    );
    _customRecipes.insert(0, recipe);
    return recipe;
  }

  @override
  Future<List<CustomRecipe>> listCustomRecipes() async {
    return List.unmodifiable(_customRecipes);
  }

  @override
  Future<void> archiveCustomRecipe(int recipeId) async {
    _customRecipes.removeWhere((item) => item.id == recipeId);
  }

  RecipeNutritionSummary _calculateRecipe(
    List<RecipeIngredientInput> inputs,
    int servingsCount,
  ) {
    var totalWeight = 0.0;
    var kcal = 0.0;
    var protein = 0.0;
    var fat = 0.0;
    var carbs = 0.0;
    var fiber = 0.0;
    for (final input in inputs) {
      final ingredient = _ingredients.firstWhere(
        (item) => item.id == input.ingredientId,
        orElse: () => _ingredients.first,
      );
      final factor = input.weightG / 100;
      totalWeight += input.weightG;
      kcal += ingredient.kcalPer100g * factor;
      protein += ingredient.proteinPer100g * factor;
      fat += ingredient.fatPer100g * factor;
      carbs += ingredient.carbsPer100g * factor;
      fiber += ingredient.fiberPer100g * factor;
    }
    final safeWeight = totalWeight <= 0 ? 1.0 : totalWeight;
    final safeServings = servingsCount <= 0 ? 1 : servingsCount;
    final perServingWeight = safeWeight / safeServings;
    return RecipeNutritionSummary(
      servingsCount: safeServings,
      totalWeightG: totalWeight,
      kcalPer100g: kcal / safeWeight * 100,
      proteinGPer100g: protein / safeWeight * 100,
      fatGPer100g: fat / safeWeight * 100,
      carbsGPer100g: carbs / safeWeight * 100,
      fiberGPer100g: fiber / safeWeight * 100,
      perServingWeightG: perServingWeight,
      perServingKcal: kcal / safeServings,
      perServingProteinG: protein / safeServings,
      perServingFatG: fat / safeServings,
      perServingCarbsG: carbs / safeServings,
      perServingFiberG: fiber / safeServings,
    );
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('ʻ', "'")
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('`', "'")
        .replaceAll('’', "'")
        .replaceAll("'", '')
        .replaceAll('o‘', "o'")
        .replaceAll('g‘', "g'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<DishDetail> _seedDishes() {
    DishDetail dish({
      required int id,
      required String slug,
      required String name,
      required List<String> synonyms,
      required String category,
      required List<String> slots,
      required int prep,
      required double kcal100,
      required double protein100,
      required double fat100,
      required double carbs100,
      required double fiber100,
      required String portionUnit,
      required int portionG,
      required List<String> allergens,
      required int cost,
      required bool verified,
      required String description,
      required List<DishVariant> variants,
      required List<DishIngredient> ingredients,
      required List<String> steps,
    }) {
      final portionKcal = (kcal100 * portionG / 100).round();
      return DishDetail(
        id: id,
        slug: slug,
        nameUz: name,
        synonyms: synonyms,
        category: category,
        mealSlots: slots,
        prepTimeMin: prep,
        kcalPer100g: kcal100,
        proteinGPer100g: protein100,
        fatGPer100g: fat100,
        carbsGPer100g: carbs100,
        fiberGPer100g: fiber100,
        defaultPortionUnit: portionUnit,
        defaultPortionG: portionG,
        defaultPortionKcal: portionKcal,
        allergens: allergens,
        seasonalityTag: 'yil_boyi',
        estimatedCostUzs: cost,
        imageUrl: null,
        verifiedByDietitian: verified,
        descriptionUz: description,
        localAvailability: 'har_yerda',
        recipeStepsUz: steps,
        variants: variants,
        ingredients: ingredients,
      );
    }

    DishVariant variant({
      required int id,
      required String name,
      required String context,
      required int portionG,
      required double kcal100,
      required double protein100,
      required double fat100,
      required double carbs100,
      required int price,
    }) {
      return DishVariant(
        id: id,
        nameUz: name,
        contextType: context,
        fatProfile: context == 'restaurant' ? 'rich' : 'standard',
        meatType: 'beef',
        portionUnit: 'porsiya',
        portionWeightG: portionG,
        kcalPer100g: kcal100,
        proteinGPer100g: protein100,
        fatGPer100g: fat100,
        carbsGPer100g: carbs100,
        fiberGPer100g: 1.2,
        portionKcal: (kcal100 * portionG / 100).round(),
        portionProteinG: protein100 * portionG / 100,
        portionFatG: fat100 * portionG / 100,
        portionCarbsG: carbs100 * portionG / 100,
        portionFiberG: 1.2 * portionG / 100,
        estimatedPriceUzs: price,
      );
    }

    return [
      dish(
        id: 1,
        slug: 'osh-palov',
        name: 'Osh (Palov)',
        synonyms: ['palov', 'osh', 'plov'],
        category: 'asosiy_taom',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 90,
        kcal100: 250,
        protein100: 11.5,
        fat100: 10.0,
        carbs100: 29.0,
        fiber100: 1.2,
        portionUnit: 'porsiya',
        portionG: 250,
        allergens: ["Yo'ng'oq izlari"],
        cost: 26000,
        verified: true,
        description:
            'Devzira guruch, mol go\'shti, sabzi va ziravorlar bilan tayyorlangan an\'anaviy osh.',
        variants: [
          variant(
            id: 11,
            name: 'Uyda tayyorlangan osh',
            context: 'home',
            portionG: 250,
            kcal100: 230,
            protein100: 11,
            fat100: 8.5,
            carbs100: 28.5,
            price: 24000,
          ),
          variant(
            id: 12,
            name: 'Restoran oshi',
            context: 'restaurant',
            portionG: 280,
            kcal100: 250,
            protein100: 11.5,
            fat100: 10,
            carbs100: 29,
            price: 28000,
          ),
        ],
        ingredients: [
          const DishIngredient(
            id: 111,
            ingredientId: 1,
            ingredientNameUz: 'Devzira guruch',
            weightG: 120,
          ),
          const DishIngredient(
            id: 112,
            ingredientId: 2,
            ingredientNameUz: "Mol go'shti",
            weightG: 90,
          ),
          const DishIngredient(
            id: 113,
            ingredientId: 3,
            ingredientNameUz: 'Sabzi',
            weightG: 60,
          ),
          const DishIngredient(
            id: 114,
            ingredientId: 4,
            ingredientNameUz: 'Piyoz',
            weightG: 25,
          ),
          const DishIngredient(
            id: 115,
            ingredientId: 5,
            ingredientNameUz: "Paxta yog'i",
            weightG: 25,
          ),
        ],
        steps: [
          'Guruchni tuzli suvda 1 soat ivitib oling.',
          "Go'shtni qozonda qovurib, piyoz va sabzini qo'shing.",
          'Suv va ziravorlar qo\'shib, past olovda damlang.',
        ],
      ),
      dish(
        id: 2,
        slug: 'shorva',
        name: "Sho'rva",
        synonyms: ['shorva', 'shurpa', 'soup'],
        category: 'shorva',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 60,
        kcal100: 60,
        protein100: 4.0,
        fat100: 2.3,
        carbs100: 6.0,
        fiber100: 0.8,
        portionUnit: 'kosa',
        portionG: 300,
        allergens: [],
        cost: 18000,
        verified: true,
        description: "Mol go'shti va sabzavotlardan tayyorlangan tiniq sho'rva.",
        variants: [
          variant(
            id: 21,
            name: "Uy sho'rvasi",
            context: 'home',
            portionG: 300,
            kcal100: 55,
            protein100: 4,
            fat100: 2,
            carbs100: 5.5,
            price: 16000,
          ),
        ],
        ingredients: [
          const DishIngredient(
            id: 211,
            ingredientId: 2,
            ingredientNameUz: "Mol go'shti",
            weightG: 80,
          ),
          const DishIngredient(
            id: 212,
            ingredientId: 6,
            ingredientNameUz: 'Kartoshka',
            weightG: 100,
          ),
          const DishIngredient(
            id: 213,
            ingredientId: 3,
            ingredientNameUz: 'Sabzi',
            weightG: 50,
          ),
          const DishIngredient(
            id: 214,
            ingredientId: 4,
            ingredientNameUz: 'Piyoz',
            weightG: 30,
          ),
        ],
        steps: [
          "Go'shtni sovuq suv bilan qaynatib, ko'pikni oling.",
          "Sabzavotlarni qo'shib, o'rtacha olovda pishiring.",
          'Tuz va ko\'kat bilan bezang.',
        ],
      ),
      dish(
        id: 3,
        slug: 'lagmon',
        name: "Lag'mon",
        synonyms: ['lagmon', 'lagman'],
        category: 'asosiy_taom',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 70,
        kcal100: 165,
        protein100: 7.0,
        fat100: 5.5,
        carbs100: 22.0,
        fiber100: 1.5,
        portionUnit: 'porsiya',
        portionG: 320,
        allergens: ['Gluten'],
        cost: 22000,
        verified: true,
        description: 'Qo\'lda cho\'zilgan ugra, sabzavotli qayla va mol go\'shti.',
        variants: [
          variant(
            id: 31,
            name: "Uy lag'moni",
            context: 'home',
            portionG: 320,
            kcal100: 165,
            protein100: 7,
            fat100: 5.5,
            carbs100: 22,
            price: 21000,
          ),
        ],
        ingredients: [
          const DishIngredient(
            id: 311,
            ingredientId: 7,
            ingredientNameUz: 'Ugra',
            weightG: 180,
          ),
          const DishIngredient(
            id: 312,
            ingredientId: 2,
            ingredientNameUz: "Mol go'shti",
            weightG: 70,
          ),
          const DishIngredient(
            id: 313,
            ingredientId: 3,
            ingredientNameUz: 'Sabzi',
            weightG: 30,
          ),
          const DishIngredient(
            id: 314,
            ingredientId: 8,
            ingredientNameUz: 'Bulg\'or qalampir',
            weightG: 30,
          ),
        ],
        steps: [
          'Xamirni tayyorlab, ingichka ugra shaklida cho\'zing.',
          "Go'sht va sabzavotlardan qayla qiling.",
          'Ugralarni qaynatib, qayla bilan aralashtiring.',
        ],
      ),
      dish(
        id: 4,
        slug: 'sutli-botqa',
        name: "Sutli bo'tqa",
        synonyms: ['botqa', 'porridge', 'sutli botqa'],
        category: 'nonushta',
        slots: ['nonushta'],
        prep: 25,
        kcal100: 110,
        protein100: 5.0,
        fat100: 3.2,
        carbs100: 15.5,
        fiber100: 0.5,
        portionUnit: 'kosa',
        portionG: 300,
        allergens: ['Sut'],
        cost: 9000,
        verified: true,
        description: 'Sutda pishirilgan yumshoq guruchli bo\'tqa.',
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 411,
            ingredientId: 1,
            ingredientNameUz: 'Guruch',
            weightG: 50,
          ),
          const DishIngredient(
            id: 412,
            ingredientId: 9,
            ingredientNameUz: 'Sut',
            weightG: 250,
          ),
        ],
        steps: [
          'Guruchni yuvib, sut bilan qaynatib oling.',
          "Past olovda 15 daqiqa pishiring.",
        ],
      ),
      dish(
        id: 5,
        slug: 'non',
        name: 'Non',
        synonyms: ['patir', 'tandir non', 'bread'],
        category: 'nonushta',
        slots: ['nonushta', 'tushlik', 'kechki_ovqat', 'tamaddi'],
        prep: 120,
        kcal100: 260,
        protein100: 8.0,
        fat100: 2.0,
        carbs100: 50.0,
        fiber100: 2.0,
        portionUnit: "bo'lak",
        portionG: 70,
        allergens: ['Gluten'],
        cost: 3000,
        verified: true,
        description: 'Tandirda pishirilgan an\'anaviy o\'zbek noni.',
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 511,
            ingredientId: 10,
            ingredientNameUz: 'Un',
            weightG: 70,
          ),
          const DishIngredient(
            id: 512,
            ingredientId: 11,
            ingredientNameUz: 'Suv',
            weightG: 40,
          ),
        ],
        steps: ['Xamirni yug\'ing va ko\'pirtiring.', 'Tandirda pishiring.'],
      ),
      dish(
        id: 6,
        slug: 'achichuk',
        name: 'Achichuk',
        synonyms: ['salat', 'achchiq-chuchuk'],
        category: 'salat',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 10,
        kcal100: 40,
        protein100: 1.4,
        fat100: 0.4,
        carbs100: 8.0,
        fiber100: 1.6,
        portionUnit: 'porsiya',
        portionG: 150,
        allergens: [],
        cost: 7000,
        verified: true,
        description: 'Pomidor, piyoz va ko\'katdan yengil salat.',
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 611,
            ingredientId: 12,
            ingredientNameUz: 'Pomidor',
            weightG: 100,
          ),
          const DishIngredient(
            id: 612,
            ingredientId: 4,
            ingredientNameUz: 'Piyoz',
            weightG: 30,
          ),
          const DishIngredient(
            id: 613,
            ingredientId: 13,
            ingredientNameUz: "Ko'kat",
            weightG: 20,
          ),
        ],
        steps: [
          'Sabzavotlarni ingichka to\'g\'rang.',
          "Tuz va ko'kat qo'shib aralashtiring.",
        ],
      ),
      dish(
        id: 7,
        slug: 'manti',
        name: 'Manti',
        synonyms: ['mantu'],
        category: 'asosiy_taom',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 80,
        kcal100: 173,
        protein100: 8.5,
        fat100: 6.5,
        carbs100: 20.0,
        fiber100: 0.8,
        portionUnit: 'dona',
        portionG: 300,
        allergens: ['Gluten'],
        cost: 24000,
        verified: true,
        description: "Bug'da pishirilgan mol go'shtili manti (6 dona).",
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 711,
            ingredientId: 10,
            ingredientNameUz: 'Un',
            weightG: 120,
          ),
          const DishIngredient(
            id: 712,
            ingredientId: 2,
            ingredientNameUz: "Mol go'shti",
            weightG: 120,
          ),
          const DishIngredient(
            id: 713,
            ingredientId: 4,
            ingredientNameUz: 'Piyoz',
            weightG: 60,
          ),
        ],
        steps: ['Xamir va go\'shtli qiymani tayyorlang.', 'Bug\'da 35 daqiqa pishiring.'],
      ),
      dish(
        id: 8,
        slug: 'qatiq',
        name: 'Qatiq',
        synonyms: ['yogurt', 'suzma'],
        category: 'tamaddi',
        slots: ['nonushta', 'tamaddi'],
        prep: 5,
        kcal100: 60,
        protein100: 4.0,
        fat100: 3.0,
        carbs100: 4.5,
        fiber100: 0,
        portionUnit: 'kosa',
        portionG: 200,
        allergens: ['Sut'],
        cost: 7000,
        verified: false,
        description: "Uy qatig'i.",
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 811,
            ingredientId: 9,
            ingredientNameUz: 'Sut',
            weightG: 200,
          ),
        ],
        steps: ['Sutni ivitib, qatiq tayyorlang.'],
      ),
      dish(
        id: 9,
        slug: 'tovuq-gril',
        name: 'Tovuq gril',
        synonyms: ['tovuq', 'chicken', 'gril'],
        category: 'asosiy_taom',
        slots: ['tushlik', 'kechki_ovqat'],
        prep: 25,
        kcal100: 192,
        protein100: 20.8,
        fat100: 9.6,
        carbs100: 2.4,
        fiber100: 0,
        portionUnit: 'porsiya',
        portionG: 250,
        allergens: [],
        cost: 28000,
        verified: true,
        description: "Ziravorlangan tovuq filesi, grilda pishirilgan.",
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 911,
            ingredientId: 14,
            ingredientNameUz: 'Tovuq filesi',
            weightG: 220,
          ),
          const DishIngredient(
            id: 912,
            ingredientId: 15,
            ingredientNameUz: 'Zaytun moyi',
            weightG: 10,
          ),
        ],
        steps: ['Tovuqni ziravorlab, grilda pishiring.'],
      ),
      dish(
        id: 10,
        slug: 'somsa',
        name: 'Somsa',
        synonyms: ['samsa'],
        category: 'pishiriq',
        slots: ['nonushta', 'tamaddi'],
        prep: 45,
        kcal100: 260,
        protein100: 10.0,
        fat100: 13.3,
        carbs100: 25.3,
        fiber100: 1.0,
        portionUnit: 'dona',
        portionG: 150,
        allergens: ['Gluten'],
        cost: 10000,
        verified: false,
        description: "Tandirda pishirilgan go'shtli somsa.",
        variants: [],
        ingredients: [
          const DishIngredient(
            id: 1011,
            ingredientId: 10,
            ingredientNameUz: 'Un',
            weightG: 70,
          ),
          const DishIngredient(
            id: 1012,
            ingredientId: 2,
            ingredientNameUz: "Mol go'shti",
            weightG: 50,
          ),
        ],
        steps: ['Xamirni yupqa yoying.', "Go'shtli qiyma bilan o'rab, tandirda pishiring."],
      ),
    ];
  }

  List<IngredientSummary> _seedIngredients() {
    return const [
      IngredientSummary(
        id: 1,
        nameUz: 'Devzira guruch',
        kcalPer100g: 345,
        proteinPer100g: 7.4,
        fatPer100g: 0.6,
        carbsPer100g: 78,
        fiberPer100g: 1.3,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 22000,
      ),
      IngredientSummary(
        id: 2,
        nameUz: "Mol go'shti",
        kcalPer100g: 190,
        proteinPer100g: 20,
        fatPer100g: 12,
        carbsPer100g: 0,
        fiberPer100g: 0,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 95000,
      ),
      IngredientSummary(
        id: 3,
        nameUz: 'Sabzi',
        kcalPer100g: 41,
        proteinPer100g: 0.9,
        fatPer100g: 0.2,
        carbsPer100g: 9.6,
        fiberPer100g: 2.8,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 6000,
      ),
      IngredientSummary(
        id: 4,
        nameUz: 'Piyoz',
        kcalPer100g: 40,
        proteinPer100g: 1.1,
        fatPer100g: 0.1,
        carbsPer100g: 9.3,
        fiberPer100g: 1.7,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 5000,
      ),
      IngredientSummary(
        id: 5,
        nameUz: "Paxta yog'i",
        kcalPer100g: 899,
        proteinPer100g: 0,
        fatPer100g: 99.9,
        carbsPer100g: 0,
        fiberPer100g: 0,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 28000,
      ),
      IngredientSummary(
        id: 6,
        nameUz: 'Kartoshka',
        kcalPer100g: 77,
        proteinPer100g: 2,
        fatPer100g: 0.1,
        carbsPer100g: 17,
        fiberPer100g: 2.2,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 6000,
      ),
      IngredientSummary(
        id: 7,
        nameUz: 'Ugra',
        kcalPer100g: 350,
        proteinPer100g: 12,
        fatPer100g: 1.5,
        carbsPer100g: 70,
        fiberPer100g: 3,
        allergenTag: 'Gluten',
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 16000,
      ),
      IngredientSummary(
        id: 8,
        nameUz: "Bul'g'or qalampir",
        kcalPer100g: 27,
        proteinPer100g: 1,
        fatPer100g: 0.2,
        carbsPer100g: 6,
        fiberPer100g: 2.1,
        isLocallyAvailable: true,
        seasonalityTag: 'yoz',
        estimatedPricePerKgUzs: 18000,
      ),
      IngredientSummary(
        id: 9,
        nameUz: 'Sut',
        kcalPer100g: 64,
        proteinPer100g: 3.2,
        fatPer100g: 3.5,
        carbsPer100g: 4.8,
        fiberPer100g: 0,
        allergenTag: 'Sut',
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 12000,
      ),
      IngredientSummary(
        id: 10,
        nameUz: 'Un',
        kcalPer100g: 364,
        proteinPer100g: 10.3,
        fatPer100g: 1,
        carbsPer100g: 76,
        fiberPer100g: 2.7,
        allergenTag: 'Gluten',
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 8000,
      ),
      IngredientSummary(
        id: 11,
        nameUz: 'Suv',
        kcalPer100g: 0,
        proteinPer100g: 0,
        fatPer100g: 0,
        carbsPer100g: 0,
        fiberPer100g: 0,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 0,
      ),
      IngredientSummary(
        id: 12,
        nameUz: 'Pomidor',
        kcalPer100g: 18,
        proteinPer100g: 0.9,
        fatPer100g: 0.2,
        carbsPer100g: 3.9,
        fiberPer100g: 1.2,
        isLocallyAvailable: true,
        seasonalityTag: 'yoz',
        estimatedPricePerKgUzs: 10000,
      ),
      IngredientSummary(
        id: 13,
        nameUz: "Ko'kat",
        kcalPer100g: 23,
        proteinPer100g: 2.1,
        fatPer100g: 0.4,
        carbsPer100g: 3.7,
        fiberPer100g: 2.1,
        isLocallyAvailable: true,
        seasonalityTag: 'bahor',
        estimatedPricePerKgUzs: 8000,
      ),
      IngredientSummary(
        id: 14,
        nameUz: 'Tovuq filesi',
        kcalPer100g: 165,
        proteinPer100g: 31,
        fatPer100g: 3.6,
        carbsPer100g: 0,
        fiberPer100g: 0,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 42000,
      ),
      IngredientSummary(
        id: 15,
        nameUz: 'Zaytun moyi',
        kcalPer100g: 884,
        proteinPer100g: 0,
        fatPer100g: 100,
        carbsPer100g: 0,
        fiberPer100g: 0,
        isLocallyAvailable: true,
        seasonalityTag: 'yil_boyi',
        estimatedPricePerKgUzs: 85000,
      ),
    ];
  }
}
