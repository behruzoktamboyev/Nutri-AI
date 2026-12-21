import '../../../core/l10n/food_text_normalizer.dart';
import 'ingredient.dart';

/// Lazy local catalog. Existing 51 entries preserve backend seed IDs 1..51;
/// new staples intentionally carry `backendId: null` until backend seeds them.
abstract final class IngredientCatalog {
  static final List<Ingredient> _all = _build();
  static final Map<String, Ingredient> _byId = {
    for (final item in _all) item.id: item,
  };
  static final Map<String, Ingredient> _bySlug = {
    for (final item in _all) item.slug: item,
  };
  static final Map<int, Ingredient> _byBackendId = {
    for (final item in _all)
      if (item.backendId != null) item.backendId!: item,
  };
  static final Map<String, List<Ingredient>> _searchIndex = _buildIndex();

  static List<Ingredient> get all => List.unmodifiable(_all);
  static int get length => _all.length;

  static Ingredient? byId(String id) => _byId[id];
  static Ingredient? bySlug(String slug) {
    final normalized = FoodTextNormalizer.lookupKey(slug).replaceAll(' ', '-');
    return _bySlug[slug] ?? _bySlug[normalized];
  }

  static Ingredient? byBackendId(int id) => _byBackendId[id];

  static Map<String, List<Ingredient>> _buildIndex() {
    final map = <String, List<Ingredient>>{};
    for (final ingredient in _all) {
      for (final token in ingredient.searchTokens) {
        map.putIfAbsent(token, () => []).add(ingredient);
      }
      for (final alias in ingredient.aliases) {
        for (final part in FoodTextNormalizer.tokens(alias)) {
          if (part.length >= 3) {
            map.putIfAbsent(part, () => []).add(ingredient);
          }
        }
      }
    }
    return map;
  }

  /// Returns all catalog entries whose names, slugs, aliases, or tokens match
  /// the query in any of the three app languages.
  static List<Ingredient> search(String query) {
    final key = FoodTextNormalizer.lookupKey(query);
    if (key.isEmpty) return all;
    final result = <String, Ingredient>{};
    for (final candidate in _searchIndex[key] ?? const <Ingredient>[]) {
      result[candidate.id] = candidate;
    }
    final parts = FoodTextNormalizer.tokens(query);
    if (parts.length > 1) {
      final first = _searchIndex[parts.first] ?? const <Ingredient>[];
      for (final candidate in first) {
        final haystack = candidate.searchTokens.join(' ');
        if (parts.every(haystack.contains)) result[candidate.id] = candidate;
      }
    } else if (parts.length == 1 && key.length >= 3) {
      for (final entry in _searchIndex.entries) {
        if (entry.key.contains(key) || key.contains(entry.key)) {
          for (final candidate in entry.value) {
            result[candidate.id] = candidate;
          }
        }
      }
    }
    return result.values.toList()
      ..sort((a, b) => a.nameUz.compareTo(b.nameUz));
  }

  static List<Ingredient> matchText(String text) {
    final haystack = ' ${FoodTextNormalizer.lookupKey(text)} ';
    final matches = <String, Ingredient>{};
    for (final ingredient in _all) {
      final candidates = [
        ingredient.nameUz,
        ingredient.nameRu,
        ingredient.nameEn,
        ingredient.slug,
        ...ingredient.aliases,
      ];
      for (final candidate in candidates) {
        final key = FoodTextNormalizer.lookupKey(candidate);
        if (key.length >= 3 && haystack.contains(' $key ')) {
          matches[ingredient.id] = ingredient;
          break;
        }
      }
    }
    return matches.values.toList()
      ..sort((a, b) => b.nameUz.length.compareTo(a.nameUz.length));
  }

  static Ingredient? findByNameOrSlug(String raw) {
    final direct = bySlug(raw) ?? _byId[FoodTextNormalizer.lookupKey(raw)];
    if (direct != null) return direct;
    final matches = matchText(raw);
    return matches.isEmpty ? null : matches.first;
  }

  static List<Ingredient> _build() {
    const meatFish = IngredientCategory.meatFish;
    const eggsDairy = IngredientCategory.eggsDairy;
    const grains = IngredientCategory.grains;
    const legumes = IngredientCategory.legumes;
    const vegetables = IngredientCategory.vegetables;
    const greens = IngredientCategory.greens;
    const fruits = IngredientCategory.fruits;
    const oilsFats = IngredientCategory.oilsFats;
    const nuts = IngredientCategory.nuts;
    const beverages = IngredientCategory.beverages;
    const spicesSweets = IngredientCategory.spicesSweets;
    const other = IngredientCategory.other;

    Ingredient e(
      int? backendId,
      String slug,
      IngredientCategory category,
      String nameUz,
      String nameRu,
      String nameEn,
      List<String> aliases,
      double kcal,
      double protein,
      double fat,
      double carbs,
      double fiber,
      double defaultGrams, {
      String? allergen,
    }) {
      return Ingredient(
        id: slug,
        backendId: backendId,
        slug: slug,
        category: category,
        nameUz: nameUz,
        nameRu: nameRu,
        nameEn: nameEn,
        aliases: aliases,
        kcalPer100g: kcal,
        proteinPer100g: protein,
        fatPer100g: fat,
        carbsPer100g: carbs,
        fiberPer100g: fiber,
        defaultGrams: defaultGrams,
        allergenTag: allergen,
      );
    }

    return [
      e(1, 'mol-goshti-yogsiz', meatFish, "Mol go'shti (yog'siz)",
          'Нежирная говядина', 'Lean beef', ['mol goshti', "go'sht", 'beef'],
          187, 21, 11, 0, 0, 100),
      e(2, 'qoy-goshti', meatFish, "Qo'y go'shti", 'Баранина', 'Lamb',
          ['qoy goshti', 'mutton'], 258, 17.5, 20.5, 0, 0, 100),
      e(3, 'tovuq-kokragi', meatFish, "Tovuq ko'kragi", 'Куриная грудка',
          'Chicken breast', ['tovuq kokragi', 'tovuq filesi', 'chicken'], 115,
          23, 2, 0, 0, 120),
      e(4, 'tovuq-soni-terisiz', meatFish, "Tovuq soni (terisiz)",
          'Куриное бедро без кожи', 'Skinless chicken thigh',
          ['tovuq soni', 'chicken thigh'], 165, 19.5, 9.2, 0, 0, 120),
      e(5, 'baliq-sudak-laqqa', meatFish, 'Baliq (sudak/laqqa)',
          'Рыба (судак/сом)', 'Fish (pike-perch/catfish)',
          ['baliq', 'sudak', 'laqqa', 'fish'], 108, 19, 3, 0, 0, 130,
          allergen: 'baliq'),
      e(6, 'tuxum', eggsDairy, 'Tuxum', 'Яйцо', 'Egg', ['eggs'], 155, 12.6,
          10.6, 1.1, 0, 55, allergen: 'tuxum'),
      e(7, 'alanga-guruch', grains, 'Alanga guruch', 'Рис аланга',
          'Alanga rice', ['alanga', 'guruch', 'rice'], 355, 7, 0.8, 78, 1.4,
          80),
      e(8, 'lazer-guruch', grains, 'Lazer guruch', 'Рис лазер',
          'Lazer rice', ['lazer'], 350, 7.2, 0.7, 77.5, 1.3, 80),
      e(9, 'bugdoy-uni', grains, "Bug'doy uni", 'Пшеничная мука',
          'Wheat flour', ['bugdoy uni', 'un', 'flour'], 342, 10.3, 1.1, 71,
          3.5, 60, allergen: 'gluten'),
      e(10, 'suli-yormasi', grains, 'Suli yormasi', 'Овсяные хлопья',
          'Oat flakes', ['suli', 'oats'], 368, 13, 6.5, 62, 9, 60,
          allergen: 'gluten'),
      e(11, 'grechka-qora-bugdoy', grains, "Grechka (qora bug'doy)",
          'Гречка', 'Buckwheat', ['grechka', 'buckwheat'], 343, 13.2, 3.4,
          68, 10, 70),
      e(12, 'mosh', legumes, 'Mosh', 'Маш', 'Mung beans', ['mung bean'], 328,
          23.5, 1.2, 54, 14, 70),
      e(13, 'noxat', legumes, 'Noxat', 'Нут', 'Chickpeas',
          ["No'xat", 'noxot', 'noxat', 'chickpea'], 348, 20, 5.5, 55, 12, 70),
      e(14, 'sariq-sabzi', vegetables, 'Sariq sabzi', 'Жёлтая морковь',
          'Yellow carrot', ['yellow carrot'], 41, 1, 0.2, 9.5, 2.8, 80),
      e(15, 'qizil-sabzi', vegetables, 'Qizil sabzi', 'Красная морковь',
          'Red carrot', ['sabzi', 'carrot'], 40, 1, 0.2, 9.2, 2.8, 80),
      e(16, 'piyoz', vegetables, 'Piyoz', 'Лук', 'Onion', ['onion'], 40, 1.1,
          0.1, 9.3, 1.7, 80),
      e(17, 'kartoshka', vegetables, 'Kartoshka', 'Картофель', 'Potato',
          ['potato'], 77, 2, 0.1, 17.5, 2.2, 150),
      e(18, 'pomidor', vegetables, 'Pomidor', 'Помидор', 'Tomato',
          ['tomato'], 18, 0.9, 0.2, 3.9, 1.2, 100),
      e(19, 'bodring', vegetables, 'Bodring', 'Огурец', 'Cucumber',
          ['cucumber'], 15, 0.7, 0.1, 3.6, 0.7, 100),
      e(20, 'baqlajon', vegetables, 'Baqlajon', 'Баклажан', 'Eggplant',
          ['eggplant'], 25, 1, 0.2, 5.9, 3, 120),
      e(21, 'bulgor-qalampiri', vegetables, "Bulg'or qalampiri",
          'Болгарский перец', 'Bell pepper', ['bulgor', 'bell pepper'], 27, 1,
          0.3, 6, 2.1, 100),
      e(22, 'qovoq', vegetables, 'Qovoq', 'Тыква', 'Pumpkin', ['pumpkin'], 26,
          1, 0.1, 6.5, 1.5, 150),
      e(23, 'karam', vegetables, 'Karam', 'Капуста', 'Cabbage', ['cabbage'],
          25, 1.3, 0.1, 5.8, 2.5, 120),
      e(24, 'shivit-ukrop-kokati', greens, "Shivit (ukrop ko'kati)", 'Укроп',
          'Dill', ['shivit', 'ukrop', 'dill'], 43, 3.5, 1.1, 7, 2.1, 20),
      e(25, 'ismaloq-va-kokatlar', greens, "Ismaloq va ko'katlar",
          'Шпинат и зелень', 'Spinach & greens', ['ismaloq', 'spinach'], 23,
          2.9, 0.4, 3.6, 2.2, 50),
      e(26, 'qatiq-2-5', eggsDairy, 'Qatiq (2.5%)', 'Катык 2,5%',
          'Qatiq yogurt 2.5%', ['qatiq', 'yogurt'], 55, 3.1, 2.5, 4.8, 0, 150,
          allergen: 'sut'),
      e(27, 'suzma-yogsizroq', eggsDairy, "Suzma (yog'sizroq)", 'Сузьма',
          'Suzma strained yogurt', ['suzma'], 98, 11.5, 4, 4, 0, 100,
          allergen: 'sut'),
      e(28, 'tvorog-5', eggsDairy, 'Tvorog (5%)', 'Творог 5%',
          'Cottage cheese 5%', ['tvorog'], 121, 17.2, 5, 1.8, 0, 100,
          allergen: 'sut'),
      e(29, 'sut-2-5', eggsDairy, 'Sut (2.5%)', 'Молоко 2,5%', 'Milk 2.5%',
          ['sut', 'milk'], 52, 2.9, 2.5, 4.7, 0, 200, allergen: 'sut'),
      e(30, 'osimlik-yogi-kungaboqar-paxta', oilsFats,
          "O'simlik yog'i (kungaboqar/paxta)", 'Растительное масло',
          'Vegetable oil', ['osimlik yogi', 'vegetable oil'], 884, 0, 99.9,
          0, 0, 15),
      e(31, 'zigir-yogi', oilsFats, "Zig'ir yog'i", 'Льняное масло',
          'Flaxseed oil', ['zigir yogi'], 884, 0, 99.8, 0, 0, 10),
      e(32, 'asal', spicesSweets, 'Asal', 'Мёд', 'Honey', ['honey'], 304, 0.3,
          0, 82, 0.2, 20),
      e(33, 'orik-quritilgan-yangi', fruits, "O'rik (quritilgan/yangi)",
          'Абрикос (сушёный/свежий)', 'Apricot (dried/fresh)', ['orik'], 48,
          1.4, 0.4, 11, 2, 100),
      e(34, 'limon', fruits, 'Limon', 'Лимон', 'Lemon', ['lemon'], 29, 1.1,
          0.3, 9.3, 2.8, 40),
      e(35, 'tok-bargi', vegetables, 'Tok bargi', 'Виноградный лист',
          'Grape leaves', ['grape leaves'], 93, 5.6, 2.1, 17.3, 11, 50),
      e(36, 'yongoq', nuts, "Yong'oq", 'Грецкий орех', 'Walnut', ['walnut'],
          654, 15.2, 65.2, 13.7, 6.7, 20, allergen: 'yong\'oq'),
      e(37, 'yeryongoq', nuts, "Yeryong'oq", 'Арахис', 'Peanut', ['peanut'],
          567, 25.8, 49.2, 16.1, 8.5, 20, allergen: 'yong\'oq'),
      e(38, 'olma-pishirilgan-yangi', fruits, 'Olma (pishirilgan/yangi)',
          'Яблоко (печёное/свежее)', 'Apple (baked/fresh)', ['olma', 'apple'],
          52, 0.3, 0.2, 13.8, 2.4, 150),
      e(39, 'kuchli-qora-choy', beverages, 'Kuchli qora choy',
          'Крепкий чёрный чай', 'Strong black tea', ['choy', 'black tea'], 1,
          0, 0, 0.3, 0, 200),
      e(40, 'qahva', beverages, 'Qahva', 'Кофе', 'Coffee', ['coffee'], 2, 0.1,
          0, 0, 0, 200),
      e(41, 'gazlangan-shirin-ichimliklar', beverages,
          'Gazlangan shirin ichimliklar', 'Сладкие газированные напитки',
          'Sweet carbonated drinks', ['gazlangan', 'soda'], 42, 0, 0, 10.6, 0,
          250),
      e(42, 'energetik-ichimliklar', beverages, 'Energetik ichimliklar',
          'Энергетические напитки', 'Energy drinks', ['energetik'], 45, 0, 0,
          11, 0, 250),
      e(43, 'shirinliklar-va-shakar', spicesSweets, 'Shirinliklar va shakar',
          'Сладости и сахар', 'Sweets & sugar', ['shirinlik', 'shakar', 'sugar'],
          398, 0, 0, 99.5, 0, 20),
      e(44, 'achchiq-ziravorlar', spicesSweets, 'Achchiq ziravorlar',
          'Острые специи', 'Hot spices', ['ziravor', 'spices'], 251, 10, 3.3,
          63.9, 25.3, 5),
      e(45, 'dudlangan-gosht', meatFish, "Dudlangan go'sht", 'Копчёное мясо',
          'Smoked meat', ['smoked meat'], 320, 18, 27, 1, 0, 70),
      e(46, 'jigar-va-buyrak', meatFish, 'Jigar va buyrak', 'Печень и почки',
          'Liver & kidney', ['jigar', 'buyrak'], 135, 20, 3.6, 3.9, 0, 100),
      e(47, 'konservalangan-mahsulotlar', other, 'Konservalangan mahsulotlar',
          'Консервы', 'Canned goods', ['konserva'], 140, 12, 8, 4, 0.5, 150),
      e(48, 'shor-tuzlamalar', other, "Sho'r tuzlamalar", 'Соленья', 'Pickles',
          ['tuzlama', 'pickles'], 22, 0.8, 0.2, 4.8, 1.5, 100),
      e(49, 'ishqoriy-mineral-suv', beverages, 'Ishqoriy mineral suv',
          'Щелочная минеральная вода', 'Alkaline mineral water',
          ['mineral suv', 'suv', 'mineral water', 'water'], 0, 0, 0, 0, 0,
          250),
      e(50, 'sariyog', eggsDairy, "Sariyog'", 'Сливочное масло', 'Butter',
          ['butter'], 717, 0.8, 81.1, 0.1, 0, 15, allergen: 'sut'),
      e(51, 'alkogolli-ichimliklar', beverages, 'Alkogolli ichimliklar',
          'Алкогольные напитки', 'Alcoholic drinks', ['alkogol', 'alcohol'],
          231, 0, 0, 0, 0, 150),
      // New staples: no backendId until backend seeds them.
      e(null, 'sarimsoq', vegetables, 'Sarimsoq', 'Чеснок', 'Garlic', ['garlic'],
          149, 6.4, 0.5, 33, 2.1, 10),
      e(null, 'yashil-piyoz', greens, 'Yashil piyoz', 'Зелёный лук',
          'Green onion', ['green onion', 'scallion'], 32, 1.8, 0.2, 7.3, 2.6,
          30),
      e(null, 'petrushka-kinza', greens, 'Petrushka va kinza',
          'Петрушка и кинза', 'Parsley & cilantro', ['petrushka', 'kinza'],
          36, 3, 0.8, 6.3, 3.3, 20),
      e(null, 'rayhon', greens, 'Rayhon', 'Базилик', 'Basil', ['basil'], 23,
          3.2, 0.6, 2.7, 1.6, 15),
      e(null, 'yalpiz', greens, 'Yalpiz', 'Мята', 'Mint', ['mint'], 70, 3.8,
          0.7, 14.9, 8, 15),
      e(null, 'qovoqcha', vegetables, 'Qovoqcha', 'Кабачок', 'Zucchini',
          ['zucchini'], 17, 1.2, 0.3, 3.1, 1, 150),
      e(null, 'lavlagi', vegetables, 'Lavlagi', 'Свёкла', 'Beetroot',
          ['beetroot'], 43, 1.6, 0.2, 9.6, 2.8, 120),
      e(null, 'rediska', vegetables, 'Rediska', 'Редис', 'Radish', ['radish'],
          16, 0.7, 0.1, 3.4, 1.6, 80),
      e(null, 'gulkaram', vegetables, 'Gulkaram', 'Цветная капуста',
          'Cauliflower', ['cauliflower'], 25, 1.9, 0.3, 5, 2, 150),
      e(null, 'brokkoli', vegetables, 'Brokkoli', 'Брокколи', 'Broccoli',
          ['broccoli'], 34, 2.8, 0.4, 6.6, 2.6, 150),
      e(null, 'yashil-noxat', legumes, 'Yashil no\'xat', 'Зелёный горошек',
          'Green peas', ['green peas'], 81, 5.4, 0.4, 14.5, 5.1, 100),
      e(null, 'qizil-loviya', legumes, 'Qizil loviya', 'Красная фасоль',
          'Red kidney beans', ['loviya', 'red beans'], 127, 8.7, 0.5, 22.8,
          6.4, 80),
      e(null, 'yassimcha', legumes, 'Yassimcha', 'Чечевица', 'Lentils',
          ['lentils'], 116, 9, 0.4, 20.1, 7.9, 80),
      e(null, 'bulgur', grains, 'Bulgur', 'Булгур', 'Bulgur', ['bulgur'], 83,
          3.1, 0.2, 18.6, 4.5, 70, allergen: 'gluten'),
      e(null, 'makaron', grains, 'Makaron', 'Макароны', 'Pasta',
          ['pasta', 'noodles'], 158, 5.8, 0.9, 30.9, 1.8, 80,
          allergen: 'gluten'),
      e(null, 'non', grains, 'Non', 'Хлеб', 'Bread', ['bread'], 265, 9, 3.2,
          49, 2.7, 60, allergen: 'gluten'),
      e(null, 'banan', fruits, 'Banan', 'Банан', 'Banana', ['banana'], 89, 1.1,
          0.3, 22.8, 2.6, 120),
      e(null, 'anor', fruits, 'Anor', 'Гранат', 'Pomegranate',
          ['pomegranate'], 83, 1.7, 1.2, 18.7, 4, 120),
      e(null, 'uzum', fruits, 'Uzum', 'Виноград', 'Grapes', ['grapes'], 69,
          0.7, 0.2, 18.1, 0.9, 120),
      e(null, 'tarvuz', fruits, 'Tarvuz', 'Арбуз', 'Watermelon',
          ['watermelon'], 30, 0.6, 0.2, 7.6, 0.4, 200),
      e(null, 'qovun', fruits, 'Qovun', 'Дыня', 'Melon', ['melon'], 34, 0.8,
          0.2, 8.2, 0.9, 150),
      e(null, 'kurka-kokragi', meatFish, "Kurka ko'kragi", 'Грудка индейки',
          'Turkey breast', ['turkey'], 114, 24, 1.5, 0, 0, 120),
      e(null, 'pishloq', eggsDairy, 'Pishloq', 'Сыр', 'Cheese', ['cheese'],
          350, 25, 27, 1.3, 0, 40, allergen: 'sut'),
      e(null, 'bodom', nuts, 'Bodom', 'Миндаль', 'Almonds', ['almonds'], 579,
          21.2, 49.9, 21.6, 12.5, 20, allergen: 'yong\'oq'),
      e(null, 'zaytun-yogi', oilsFats, "Zaytun yog'i", 'Оливковое масло',
          'Olive oil', ['olive oil'], 884, 0, 100, 0, 0, 15),
      e(null, 'tomat-pastasi', vegetables, 'Tomat pastasi', 'Томатная паста',
          'Tomato paste', ['tomato paste'], 82, 4.3, 0.5, 18.9, 4.1, 30),
      e(null, 'kefir', eggsDairy, 'Kefir', 'Кефир', 'Kefir', ['kefir'], 52,
          2.9, 2.5, 4.7, 0, 200, allergen: 'sut'),
    ];
  }
}
