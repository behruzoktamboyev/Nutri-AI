import 'food_text_normalizer.dart';

class LocalizedFoodName {
  const LocalizedFoodName({
    required this.uz,
    required this.ru,
    required this.en,
  });

  final String uz;
  final String ru;
  final String en;

  String forLanguage(String languageCode) {
    return switch (languageCode) {
      'ru' => ru,
      'en' => en,
      _ => uz,
    };
  }
}

/// Curated trilingual dictionary for canonical Uzbek dishes and staple
/// ingredients. Lookup is alias-aware and apostrophe-normalized.
abstract final class FoodLocalizationDictionary {
  static final Map<String, LocalizedFoodName> _byKey = _build();

  static LocalizedFoodName? lookup(String? raw, {String? slug}) {
    if (slug != null && slug.trim().isNotEmpty) {
      final bySlug = _byKey[FoodTextNormalizer.lookupKey(slug)];
      if (bySlug != null) return bySlug;
    }
    if (raw == null || raw.trim().isEmpty) return null;
    final key = FoodTextNormalizer.lookupKey(raw);
    return _byKey[key];
  }

  static Map<String, LocalizedFoodName> _build() {
    final map = <String, LocalizedFoodName>{};
    void add(
      String uz,
      String ru,
      String en, {
      List<String> aliases = const [],
    }) {
      final value = LocalizedFoodName(uz: uz, ru: ru, en: en);
      for (final candidate in [uz, ru, en, ...aliases]) {
        final key = FoodTextNormalizer.lookupKey(candidate);
        if (key.isNotEmpty) map.putIfAbsent(key, () => value);
      }
    }

    // ---- Ingredients (existing 51 backend seeds) ----
    add("Mol go'shti (yog'siz)", 'Нежирная говядина', 'Lean beef',
        aliases: ['mol goshti', 'lean beef', 'beef lean']);
    add("Qo'y go'shti", 'Баранина', 'Lamb', aliases: ['qoy goshti', 'mutton']);
    add("Tovuq ko'kragi", 'Куриная грудка', 'Chicken breast',
        aliases: ['tovuq kokragi', 'chicken fillet']);
    add("Tovuq soni (terisiz)", 'Куриное бедро без кожи',
        'Skinless chicken thigh', aliases: ['tovuq soni', 'chicken thigh']);
    add('Baliq (sudak/laqqa)', 'Рыба (судак/сом)', 'Fish (pike-perch/catfish)',
        aliases: ['baliq', 'sudak', 'laqqa', 'fish']);
    add('Tuxum', 'Яйцо', 'Egg', aliases: ['tuxumlar', 'eggs']);
    add('Alanga guruch', 'Рис аланга', 'Alanga rice', aliases: ['alanga']);
    add('Lazer guruch', 'Рис лазер', 'Lazer rice', aliases: ['lazer']);
    add("Bug'doy uni", 'Пшеничная мука', 'Wheat flour',
        aliases: ['bugdoy uni', 'un', 'flour']);
    add('Suli yormasi', 'Овсяные хлопья', 'Oat flakes',
        aliases: ['suli', 'oats', 'oatmeal']);
    add("Grechka (qora bug'doy)", 'Гречка', 'Buckwheat',
        aliases: ['grechka', 'buckwheat']);
    add('Mosh', 'Маш', 'Mung beans', aliases: ['mung bean', 'mosh']);
    add('Noxat', 'Нут', 'Chickpeas',
        aliases: ["No'xat", 'noxot', 'noxat', 'chickpea']);
    add('Sariq sabzi', 'Жёлтая морковь', 'Yellow carrot',
        aliases: ['sariq sabzi', 'yellow carrot']);
    add('Qizil sabzi', 'Красная морковь', 'Red carrot',
        aliases: ['qizil sabzi', 'sabzi', 'carrot']);
    add('Piyoz', 'Лук', 'Onion', aliases: ['piyoz', 'onion']);
    add('Kartoshka', 'Картофель', 'Potato', aliases: ['potato']);
    add('Pomidor', 'Помидор', 'Tomato', aliases: ['pomidor', 'tomato']);
    add('Bodring', 'Огурец', 'Cucumber', aliases: ['bodring', 'cucumber']);
    add('Baqlajon', 'Баклажан', 'Eggplant', aliases: ['baqlajon', 'eggplant']);
    add("Bulg'or qalampiri", 'Болгарский перец', 'Bell pepper',
        aliases: ['bulgor', 'paprika', 'bell pepper']);
    add('Qovoq', 'Тыква', 'Pumpkin', aliases: ['qovoq', 'pumpkin']);
    add('Karam', 'Капуста', 'Cabbage', aliases: ['karam', 'cabbage']);
    add("Shivit (ukrop ko'kati)", 'Укроп', 'Dill',
        aliases: ['shivit', 'ukrop', 'dill']);
    add("Ismaloq va ko'katlar", 'Шпинат и зелень', 'Spinach & greens',
        aliases: ['ismaloq', 'ko katlar', 'spinach', 'greens']);
    add('Qatiq (2.5%)', 'Катык 2,5%', 'Qatiq yogurt 2.5%',
        aliases: ['qatiq', 'yogurt']);
    add("Suzma (yog'sizroq)", 'Сузьма', 'Suzma strained yogurt',
        aliases: ['suzma']);
    add('Tvorog (5%)', 'Творог 5%', 'Cottage cheese 5%',
        aliases: ['tvorog', 'cottage cheese']);
    add('Sut (2.5%)', 'Молоко 2,5%', 'Milk 2.5%', aliases: ['sut', 'milk']);
    add("O'simlik yog'i (kungaboqar/paxta)", 'Растительное масло',
        'Vegetable oil', aliases: ['osimlik yogi', 'vegetable oil']);
    add("Zig'ir yog'i", 'Льняное масло', 'Flaxseed oil',
        aliases: ['zigir yogi', 'flax oil']);
    add('Asal', 'Мёд', 'Honey', aliases: ['asal', 'honey']);
    add("O'rik (quritilgan/yangi)", 'Абрикос (сушёный/свежий)',
        'Apricot (dried/fresh)', aliases: ['orik', 'apricot']);
    add('Limon', 'Лимон', 'Lemon', aliases: ['limon', 'lemon']);
    add('Tok bargi', 'Виноградный лист', 'Grape leaves',
        aliases: ['tok bargi', 'grape leaves']);
    add("Yong'oq", 'Грецкий орех', 'Walnut', aliases: ['yongoq', 'walnut']);
    add("Yeryong'oq", 'Арахис', 'Peanut', aliases: ['yeryongoq', 'peanut']);
    add('Olma (pishirilgan/yangi)', 'Яблоко (печёное/свежее)',
        'Apple (baked/fresh)', aliases: ['olma', 'apple']);
    add('Kuchli qora choy', 'Крепкий чёрный чай', 'Strong black tea',
        aliases: ['qora choy', 'choy', 'black tea']);
    add('Qahva', 'Кофе', 'Coffee', aliases: ['qahva', 'coffee']);
    add('Gazlangan shirin ichimliklar', 'Сладкие газированные напитки',
        'Sweet carbonated drinks',
        aliases: ['gazlangan', 'gazli ichimlik', 'soda']);
    add('Energetik ichimliklar', 'Энергетические напитки',
        'Energy drinks', aliases: ['energetik', 'energy drink']);
    add('Shirinliklar va shakar', 'Сладости и сахар', 'Sweets & sugar',
        aliases: ['shirinlik', 'shakar', 'sugar', 'sweets']);
    add('Achchiq ziravorlar', 'Острые специи', 'Hot spices',
        aliases: ['ziravor', 'achchiq', 'spices']);
    add("Dudlangan go'sht", 'Копчёное мясо', 'Smoked meat',
        aliases: ['dudlangan gosht', 'smoked meat']);
    add('Jigar va buyrak', 'Печень и почки', 'Liver & kidney',
        aliases: ['jigar', 'buyrak', 'liver', 'kidney']);
    add('Konservalangan mahsulotlar', 'Консервы', 'Canned goods',
        aliases: ['konserva', 'canned food']);
    add("Sho'r tuzlamalar", 'Соленья', 'Pickles',
        aliases: ['tuzlama', 'pickles']);
    add('Ishqoriy mineral suv', 'Щелочная минеральная вода',
        'Alkaline mineral water', aliases: ['mineral suv', 'mineral water']);
    add("Sariyog'", 'Сливочное масло', 'Butter', aliases: ['sariyog', 'butter']);
    add('Alkogolli ichimliklar', 'Алкогольные напитки', 'Alcoholic drinks',
        aliases: ['alkogol', 'alcohol']);

    // ---- Ingredients (27 new local catalog staples) ----
    add('Sarimsoq', 'Чеснок', 'Garlic');
    add('Yashil piyoz', 'Зелёный лук', 'Green onion', aliases: ['yashil piyoz']);
    add('Petrushka va kinza', 'Петрушка и кинза', 'Parsley & cilantro',
        aliases: ['petrushka', 'kinza', 'parsley', 'cilantro']);
    add('Rayhon', 'Базилик', 'Basil', aliases: ['rayhon']);
    add('Yalpiz', 'Мята', 'Mint', aliases: ['yalpiz']);
    add('Qovoqcha', 'Кабачок', 'Zucchini');
    add('Lavlagi', 'Свёкла', 'Beetroot');
    add('Rediska', 'Редис', 'Radish');
    add('Gulkaram', 'Цветная капуста', 'Cauliflower');
    add('Brokkoli', 'Брокколи', 'Broccoli');
    add("Yashil no'xat", 'Зелёный горошек', 'Green peas',
        aliases: ['yashil noxat', 'green peas']);
    add('Qizil loviya', 'Красная фасоль', 'Red kidney beans',
        aliases: ['loviya', 'red beans']);
    add('Yassimcha', 'Чечевица', 'Lentils');
    add('Bulgur', 'Булгур', 'Bulgur');
    add('Makaron', 'Макароны', 'Pasta', aliases: ['pasta', 'noodles']);
    add('Non', 'Хлеб', 'Bread');
    add('Banan', 'Банан', 'Banana');
    add('Anor', 'Гранат', 'Pomegranate');
    add('Uzum', 'Виноград', 'Grapes');
    add('Tarvuz', 'Арбуз', 'Watermelon');
    add('Qovun', 'Дыня', 'Melon');
    add("Kurka ko'kragi", 'Грудка индейки', 'Turkey breast',
        aliases: ['kurka', 'turkey']);
    add('Pishloq', 'Сыр', 'Cheese');
    add('Bodom', 'Миндаль', 'Almonds');
    add("Zaytun yog'i", 'Оливковое масло', 'Olive oil',
        aliases: ['zaytun yogi', 'olive oil']);
    add('Tomat pastasi', 'Томатная паста', 'Tomato paste');
    add('Kefir', 'Кефир', 'Kefir');

    // ---- Canonical dishes (53 backend seeds) ----
    add('Choyxona palov', 'Плов по-чайхански', 'Choyxona pilaf',
        aliases: ['palov', 'osh', 'plov', 'pilaf']);
    add('Tovuq palov (yengil)', 'Лёгкий плов с курицей',
        'Light chicken pilaf', aliases: ['tovuq palov']);
    add("Samarqandcha zig'ir osh", 'Самаркандский плов с льняным маслом',
        'Samarkand flaxseed pilaf', aliases: ['zigir osh']);
    add("Go'shtli manti", 'Манты с мясом', 'Meat manti', aliases: ['manti']);
    add('Qovoqli manti', 'Манты с тыквой', 'Pumpkin manti');
    add('Dimlama', 'Димлама', 'Dimlama');
    add('Qozon kabob', 'Казан-кебаб', 'Qozon kebab');
    add('Tovuq shashlik', 'Куриный шашлык', 'Chicken shashlik');
    add("Mol go'shtli shashlik", 'Шашлык из говядины', 'Beef shashlik');
    add('Qiyma shashlik', 'Шашлык из фарша', 'Minced meat shashlik',
        aliases: ['lula kabob']);
    add('Norin', 'Норин', 'Norin');
    add("Xonim (bug'lama)", 'Ханим на пару', 'Steamed khonim',
        aliases: ['xonim']);
    add('Qaynatma chuchvara', 'Отварные пельмени', 'Boiled chuchvara',
        aliases: ['chuchvara']);
    add('Tuxum barak (Xorazmcha)', 'Яичный барак по-хорезмски',
        'Khorezm egg barak', aliases: ['tuxum barak']);
    add('Shivit oshi (Xorazmcha)', 'Шивит-оши по-хорезмски',
        'Khorezm shivit oshi');
    add('Gumma (Xorazmcha)', 'Гумма по-хорезмски', 'Khorezm gumma');
    add('Ijjan (Xorazmcha qiyma)', 'Иджан по-хорезмски',
        'Khorezm ijjan');
    add('Beshbarmoq', 'Бешбармак', 'Beshbarmoq');
    add("Tok bargidan do'lma", 'Долма в виноградных листьях',
        'Grape-leaf dolma', aliases: ['dolma']);
    add("Amudaryo balig'i (bug'da/grilda)", 'Амударьинская рыба на пару/гриле',
        'Amu Darya fish (steamed/grilled)', aliases: ['amudaryo baligi']);
    add("Grechka va tovuq ko'kragi", 'Гречка с куриной грудкой',
        'Buckwheat & chicken breast');
    add("Guruch va bug'langan mol kotleti", 'Рис и говяжья котлета на пару',
        'Rice & steamed beef patty', aliases: ['kotlet']);
    add("Qo'y go'shtli sho'rva", 'Суп с бараниной', 'Lamb soup');
    add("Tovuq sho'rva", 'Куриный суп', 'Chicken soup');
    add('Mastava', 'Мастава', 'Mastava');
    add("Moshxo'rda", 'Машхурда', 'Moshkhorda');
    add("Lag'mon (suyuq)", 'Жидкий лагман', 'Liquid lagman');
    add("Qovurma lag'mon", 'Жареный лагман', 'Fried lagman');
    add("Ugra osh (uy lag'moni)", 'Угра-ош (домашняя лапша)',
        'Ugra osh (homemade noodles)', aliases: ['ugra osh']);
    add("Chuchvara sho'rva", 'Суп с пельменями', 'Chuchvara soup');
    add("Ko'za sho'rva (noxatli)", 'Суп в казане с нутом',
        'Koza soup with chickpeas', aliases: ['koza shorva']);
    add('Achichuk salati', 'Салат ачичук', 'Achichuk salad',
        aliases: ['achichuk']);
    add('Pishirilgan baqlajonli salat', 'Салат из запечённых баклажанов',
        'Baked eggplant salad');
    add('Yangi sabzi va kokatli salat', 'Салат из свежей моркови и зелени',
        'Fresh carrot & herb salad');
    add('Bodring, pomidor va suzma salati',
        'Салат из огурцов, помидоров и сузьмы',
        'Cucumber, tomato & suzma salad');
    add('Yangi karam va bodring salati',
        'Салат из свежей капусты и огурцов',
        'Fresh cabbage & cucumber salad');
    add("Sutli guruch bo'tqa", 'Рисовая каша на молоке',
        'Milk rice porridge', aliases: ['sutli guruch']);
    add("Suli yormasi bo'tqasi", 'Овсяная каша', 'Oatmeal porridge',
        aliases: ['suli botqa']);
    add("Qaynatma tuxum va ko'katlar", 'Варёные яйца с зеленью',
        'Boiled eggs & greens');
    add('Sabzavotli omlet', 'Овощной омлет', 'Vegetable omelet',
        aliases: ['omlet']);
    add("Tvorog, asal va o'rik", 'Творог, мёд и абрикос',
        'Cottage cheese, honey & apricot');
    add("Suzma va ko'katlar", 'Сузьма с зеленью', 'Suzma with greens');
    add("Qatiq (uy qatig'i)", 'Домашний катык', 'Homemade qatiq');
    add("Tandir somsa (mol go'shtli)", 'Тандырная самса с говядиной',
        'Tandoor beef samsa', aliases: ['somsa']);
    add("Ko'k somsa (parhez)", 'Зелёная самса (диетическая)',
        'Herb samsa (light)');
    add('Obi non', 'Оби-нон', 'Obi non');
    add('Xorazmcha patir non', 'Хорезмская лепёшка патыр',
        'Khorezm patir bread', aliases: ['patir']);
    add('Sovuq ayron', 'Холодный айран', 'Cold ayran', aliases: ['ayron']);
    add("Yong'oq va quritilgan o'rik gazagi",
        'Закуска из грецких орехов и сушёных абрикосов',
        'Walnut & dried apricot snack');
    add("Sabzavotli parhez sho'rva", 'Диетический овощной суп',
        'Vegetable diet soup');
    add("Bug'langan tovuq va qovoq pyuresi",
        'Курица на пару с тыквенным пюре',
        'Steamed chicken & pumpkin purée');
    add('Tvorog va pishirilgan olma', 'Творог с печёным яблоком',
        'Cottage cheese & baked apple');
    add("Yog'li go'sht qaynatmasi (bulyon)", 'Наваристый мясной бульон',
        'Rich meat broth', aliases: ['bulyon', 'bulon']);

    return map;
  }
}
