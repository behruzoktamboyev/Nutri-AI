import '../../features/auth/models/auth_models.dart';
import '../../features/diary/models/diary_models.dart';
import '../../features/marketplace/models/marketplace_models.dart';
import '../../features/plan/models/plan_models.dart';
import '../../features/profile/domain/nutrition_calculator.dart';
import '../../features/profile/models/profile_models.dart';
import '../network/api_exception.dart';
import '../utils/formatters.dart';

/// In-memory deterministic state shared by all mock repositories.
/// Used only when USE_MOCK_API=true or a feature is not backend-ready.
class MockStore {
  MockStore() {
    _seed();
  }

  static const String pilotInviteCode = 'URGANCH-PILOT-01';
  static const String demoPassword = 'NutriDemo123!';

  final Map<int, AppUser> users = {};
  final Map<int, UserProfile> profiles = {};
  final Map<int, List<WeightLog>> weights = {};
  final Map<int, List<BodyMetricSnapshot>> metricSnapshots = {};
  final Map<int, Map<String, List<WaterLogEntry>>> waterLogs = {};
  final Map<int, Map<String, List<FoodLogEntry>>> diaries = {};
  final Map<int, List<RecentFood>> recentFoods = {};
  final Map<int, MealPlan> plans = {};
  final Map<int, List<FoodOrder>> orders = {};
  final List<PartnerKitchen> kitchens = [];
  final List<MenuItem> menuItems = [];
  final List<DeliveryZone> deliveryZones = [];

  final Map<String, int> _userByPhone = {};
  final Map<String, int> _userByEmail = {};
  bool pilotInviteOnly = true;
  int activeUserId = 2;
  int _nextUserId = 100;
  int _nextEntityId = 1000;
  int _nextOrderId = 1002;
  int _otpCounter = 0;
  String? _lastOtpIdentifier;

  int get _nextId => _nextEntityId++;

  void _seed() {
    final demo = AppUser(
      id: 2,
      phoneE164: '+998900000002',
      email: 'free@nutriai.uz',
      fullName: 'Dilnoza Karimova',
      role: UserRole.b2c,
      subscriptionTier: SubscriptionTier.free,
      isActive: true,
      inviteCodeUsed: null,
      createdAt: DateTime(2026, 11, 2),
    );
    final premium = AppUser(
      id: 3,
      phoneE164: '+998900000003',
      email: 'premium@nutriai.uz',
      fullName: 'Jasur Toshmatov',
      role: UserRole.b2c,
      subscriptionTier: SubscriptionTier.premium,
      isActive: true,
      inviteCodeUsed: pilotInviteCode,
      createdAt: DateTime(2026, 11, 4),
    );
    users[demo.id] = demo;
    users[premium.id] = premium;
    _indexUser(demo, demoPassword);
    _indexUser(premium, demoPassword);
    _seedStaffUsers();

    final request = const ProfileUpsertRequest(
      age: 28,
      gender: Gender.female,
      heightCm: 165,
      currentWeightKg: 72.4,
      targetWeightKg: 65,
      activityLevel: ActivityLevel.moderate,
      goal: NutritionGoal.lose,
      mealsPerDay: 3,
      dietaryRestrictions: [],
      allergies: ['Yong\'oq'],
      dislikedFoods: [],
      homeCookingHabit: 'balanced',
      budgetLevel: 'standard',
      householdSize: 2,
      deliveryZoneId: 1,
      healthConditions: ['gastritis'],
    );
    final profile = _buildProfile(
      userId: demo.id,
      profileId: 1,
      request: request,
    );
    profiles[demo.id] = profile;
    weights[demo.id] = [
      WeightLog(
        id: _nextId,
        weightKg: 73.4,
        loggedDate: DateTime.now().subtract(const Duration(days: 12)),
      ),
      WeightLog(
        id: _nextId,
        weightKg: 72.9,
        loggedDate: DateTime.now().subtract(const Duration(days: 5)),
      ),
      WeightLog(
        id: _nextId,
        weightKg: 72.4,
        loggedDate: dateOnly(DateTime.now()),
      ),
    ];

    final today = dateOnly(DateTime.now());
    waterLogs[demo.id] = {
      isoDate(today): List.generate(
        5,
        (index) => WaterLogEntry(
          id: _nextId,
          amountMl: 250,
          loggedDate: today,
          loggedAt: DateTime.now().subtract(
            Duration(hours: 6 - index),
          ),
        ),
      ),
    };

    diaries[demo.id] = {};
    diaries[demo.id]![isoDate(today)] = [
      _entry(
        name: 'Sutli bo\'tqa',
        slot: MealSlot.breakfast,
        weightG: 280,
        kcal: 310,
        protein: 14,
        fat: 9,
        carbs: 44,
        source: FoodSource.manual,
        at: DateTime.now().subtract(const Duration(hours: 5)),
      ),
      _entry(
        name: 'Osh (Palov)',
        slot: MealSlot.lunch,
        weightG: 240,
        kcal: 600,
        protein: 28,
        fat: 24,
        carbs: 68,
        source: FoodSource.manual,
        at: DateTime.now().subtract(const Duration(hours: 2)),
      ),
      _entry(
        name: 'Olma',
        slot: MealSlot.snack,
        weightG: 150,
        kcal: 80,
        protein: 1,
        fat: 0.5,
        carbs: 21,
        source: FoodSource.manual,
        at: DateTime.now().subtract(const Duration(hours: 1)),
      ),
    ];

    final historyValues = [1740, 1890, 2050, 1620, 1810, 1940];
    for (var i = 1; i <= 6; i++) {
      final day = dateOnly(today.subtract(Duration(days: i)));
      final kcal = historyValues[i - 1];
      diaries[demo.id]![isoDate(day)] = [
        _entry(
          name: 'Kunlik ratsion',
          slot: MealSlot.lunch,
          weightG: 900,
          kcal: kcal.toDouble(),
          protein: kcal * 0.08,
          fat: kcal * 0.035,
          carbs: kcal * 0.12,
          source: FoodSource.manual,
          at: day.add(const Duration(hours: 13)),
        ),
      ];
      waterLogs[demo.id]![isoDate(day)] = [
        WaterLogEntry(
          id: _nextId,
          amountMl: 2000 + (i % 3) * 250,
          loggedDate: day,
          loggedAt: day.add(const Duration(hours: 19)),
        ),
      ];
    }

    recentFoods[demo.id] = const [
      RecentFood(
        nameUz: 'Osh (Palov)',
        dishId: 1,
        weightG: 240,
        kcal: 600,
        proteinG: 28,
        fatG: 24,
        carbsG: 68,
      ),
      RecentFood(
        nameUz: 'Sho\'rva',
        dishId: 2,
        weightG: 300,
        kcal: 180,
        proteinG: 12,
        fatG: 7,
        carbsG: 18,
      ),
      RecentFood(
        nameUz: 'Achichuk',
        dishId: 6,
        weightG: 150,
        kcal: 60,
        proteinG: 2,
        fatG: 0.5,
        carbsG: 12,
      ),
    ];

    plans[demo.id] = _buildPlan(
      targetKcal: profile.effectiveTargetKcal,
      daysCount: 7,
    );
    _seedPremiumProfile(premium.id, today);
    _seedMarketplace(demo.id, today);
  }

  void _seedStaffUsers() {
    final staff = [
      AppUser(
        id: 4,
        phoneE164: '+998900000004',
        email: 'kitchen@nutriai.uz',
        fullName: 'Urganch Osh Markazi',
        role: UserRole.kitchen,
        subscriptionTier: SubscriptionTier.premium,
        isActive: true,
        inviteCodeUsed: null,
        createdAt: DateTime(2026, 11, 1),
      ),
      AppUser(
        id: 5,
        phoneE164: '+998900000005',
        email: 'dietitian@nutriai.uz',
        fullName: 'Dr. Malika Yusupova',
        role: UserRole.dietitian,
        subscriptionTier: SubscriptionTier.premium,
        isActive: true,
        inviteCodeUsed: null,
        createdAt: DateTime(2026, 11, 1),
      ),
      AppUser(
        id: 6,
        phoneE164: '+998900000006',
        email: 'b2b@nutriai.uz',
        fullName: 'Xorazm Logistika MChJ',
        role: UserRole.b2b,
        subscriptionTier: SubscriptionTier.premium,
        isActive: true,
        inviteCodeUsed: null,
        createdAt: DateTime(2026, 11, 5),
      ),
      AppUser(
        id: 7,
        phoneE164: '+998900000007',
        email: 'admin@nutriai.uz',
        fullName: 'Platforma administratori',
        role: UserRole.admin,
        subscriptionTier: SubscriptionTier.premium,
        isActive: true,
        inviteCodeUsed: null,
        createdAt: DateTime(2026, 11, 1),
      ),
    ];
    for (final user in staff) {
      users[user.id] = user;
      _indexUser(user, demoPassword);
    }
  }

  void _seedPremiumProfile(int userId, DateTime today) {
    const request = ProfileUpsertRequest(
      age: 34,
      gender: Gender.male,
      heightCm: 178,
      currentWeightKg: 86.5,
      targetWeightKg: 80,
      activityLevel: ActivityLevel.light,
      goal: NutritionGoal.lose,
      mealsPerDay: 3,
      dietaryRestrictions: [],
      allergies: [],
      dislikedFoods: [],
      homeCookingHabit: 'mostly_order',
      budgetLevel: 'standard',
      householdSize: 1,
      deliveryZoneId: 1,
      healthConditions: ['hypertension'],
    );
    final profile = _buildProfile(
      userId: userId,
      profileId: 2,
      request: request,
    );
    profiles[userId] = profile;
    weights[userId] = [
      WeightLog(
        id: _nextId,
        weightKg: 88.0,
        loggedDate: dateOnly(today.subtract(const Duration(days: 20))),
      ),
      WeightLog(
        id: _nextId,
        weightKg: 87.2,
        loggedDate: dateOnly(today.subtract(const Duration(days: 10))),
      ),
      WeightLog(
        id: _nextId,
        weightKg: 86.5,
        loggedDate: dateOnly(today),
      ),
    ];
    waterLogs[userId] = {
      isoDate(today): [
        WaterLogEntry(
          id: _nextId,
          amountMl: 1000,
          loggedDate: today,
          loggedAt: today.add(const Duration(hours: 10)),
        ),
      ],
    };
    diaries[userId] = {
      isoDate(today): [
        _entry(
          name: 'Sutli bo\'tqa',
          slot: MealSlot.breakfast,
          weightG: 300,
          kcal: 330,
          protein: 15,
          fat: 9.5,
          carbs: 47,
          source: FoodSource.manual,
          at: DateTime.now().subtract(const Duration(hours: 4)),
        ),
        _entry(
          name: 'Tovuq gril',
          slot: MealSlot.lunch,
          weightG: 250,
          kcal: 480,
          protein: 52,
          fat: 18,
          carbs: 8,
          source: FoodSource.order,
          at: DateTime.now().subtract(const Duration(hours: 1)),
        ),
      ],
    };
    recentFoods[userId] = const [
      RecentFood(
        nameUz: 'Tovuq gril',
        dishId: 4,
        weightG: 250,
        kcal: 480,
        proteinG: 52,
        fatG: 18,
        carbsG: 8,
      ),
      RecentFood(
        nameUz: 'Sutli bo\'tqa',
        dishId: 1,
        weightG: 300,
        kcal: 330,
        proteinG: 15,
        fatG: 9.5,
        carbsG: 47,
      ),
    ];
    plans[userId] = _buildPlan(
      targetKcal: profile.effectiveTargetKcal,
      daysCount: 7,
    );
  }

  void _seedMarketplace(int userId, DateTime today) {
    kitchens.addAll(const [
      PartnerKitchen(
        id: 1,
        nameUz: 'Urganch Osh Markazi',
        descriptionUz: 'An\'anaviy Xorazm taomlari, standart porsiyada.',
        addressUz: 'Urganch, Al-Xorazmiy ko\'chasi 24',
        rating: 4.8,
        ratingCount: 312,
        prepMinutes: 25,
        deliveryMinutesMin: 25,
        deliveryMinutesMax: 40,
        isApproved: true,
      ),
      PartnerKitchen(
        id: 2,
        nameUz: 'Sog\'lom Taomlar',
        descriptionUz: 'Kam yog\'li, oqsilga boy tayyor taomlar.',
        addressUz: 'Urganch, Mustaqillik ko\'chasi 8',
        rating: 4.7,
        ratingCount: 188,
        prepMinutes: 20,
        deliveryMinutesMin: 20,
        deliveryMinutesMax: 35,
        isApproved: true,
      ),
      PartnerKitchen(
        id: 3,
        nameUz: 'Xorazm Milliy Taomlari',
        descriptionUz: 'Milliy taomlar va mavsumiy salatlar.',
        addressUz: 'Urganch, Beruniy ko\'chasi 41',
        rating: 4.6,
        ratingCount: 97,
        prepMinutes: 30,
        deliveryMinutesMin: 30,
        deliveryMinutesMax: 45,
        isApproved: true,
      ),
    ]);

    deliveryZones.addAll(const [
      DeliveryZone(
        id: 1,
        city: 'Urganch',
        name: 'Markaz',
        slug: 'markaz',
        deliveryFeeUzs: 10000,
        estimatedMinutes: 30,
        isActive: true,
      ),
      DeliveryZone(
        id: 2,
        city: 'Urganch',
        name: 'Al-Xorazmiy tumani',
        slug: 'al-xorazmiy',
        deliveryFeeUzs: 12000,
        estimatedMinutes: 40,
        isActive: true,
      ),
      DeliveryZone(
        id: 3,
        city: 'Urganch',
        name: 'Chekka mahallalar',
        slug: 'chekka',
        deliveryFeeUzs: 15000,
        estimatedMinutes: 50,
        isActive: true,
      ),
    ]);

    menuItems.addAll(const [
      MenuItem(
        id: 101,
        kitchenId: 1,
        kitchenName: 'Urganch Osh Markazi',
        nameUz: 'Osh (Palov)',
        descriptionUz: 'Devzira guruch, mol go\'shti va sabzi bilan.',
        weightG: 280,
        kcal: 700,
        proteinG: 32,
        fatG: 28,
        carbsG: 78,
        ingredientsUz: ['Devzira guruch', 'Mol go\'shti', 'Sabzi', 'Piyoz', 'Paxta yog\'i'],
        allergens: ['Yo\'ng\'oq izlari'],
        priceUzs: 28000,
        dailyStockQty: 40,
        remainingStock: 24,
        prepMinutes: 25,
        mealSlots: ['tushlik'],
        tags: ['an\'anaviy', 'to\'ydiruvchi'],
        isActive: true,
      ),
      MenuItem(
        id: 102,
        kitchenId: 1,
        kitchenName: 'Urganch Osh Markazi',
        nameUz: 'Sho\'rva',
        descriptionUz: 'Mol go\'shtili an\'anaviy sho\'rva.',
        weightG: 300,
        kcal: 180,
        proteinG: 12,
        fatG: 7,
        carbsG: 18,
        ingredientsUz: ['Mol go\'shti', 'Kartoshka', 'Sabzi', 'Piyoz', 'Ko\'kat'],
        allergens: [],
        priceUzs: 18000,
        dailyStockQty: 30,
        remainingStock: 12,
        prepMinutes: 20,
        mealSlots: ['tushlik', 'kechki_ovqat'],
        tags: ['yengil'],
        isActive: true,
      ),
      MenuItem(
        id: 103,
        kitchenId: 3,
        kitchenName: 'Xorazm Milliy Taomlari',
        nameUz: 'Achichuk',
        descriptionUz: 'Pomidor, piyoz va ko\'katdan salat.',
        weightG: 150,
        kcal: 60,
        proteinG: 2,
        fatG: 0.5,
        carbsG: 12,
        ingredientsUz: ['Pomidor', 'Piyoz', 'Ko\'kat'],
        allergens: [],
        priceUzs: 9000,
        dailyStockQty: 50,
        remainingStock: 35,
        prepMinutes: 10,
        mealSlots: ['tushlik', 'kechki_ovqat'],
        tags: ['salat', 'vegetarian'],
        isActive: true,
      ),
      MenuItem(
        id: 104,
        kitchenId: 2,
        kitchenName: 'Sog\'lom Taomlar',
        nameUz: 'Tovuq gril',
        descriptionUz: 'Ziravorlangan tovuq filesi, grilda pishirilgan.',
        weightG: 250,
        kcal: 480,
        proteinG: 52,
        fatG: 24,
        carbsG: 6,
        ingredientsUz: ['Tovuq filesi', 'Zaytun moyi', 'Ziravorlar'],
        allergens: [],
        priceUzs: 32000,
        dailyStockQty: 25,
        remainingStock: 9,
        prepMinutes: 20,
        mealSlots: ['tushlik', 'kechki_ovqat'],
        tags: ['oqsilga boy', 'kam uglevod'],
        isActive: true,
      ),
      MenuItem(
        id: 105,
        kitchenId: 2,
        kitchenName: 'Sog\'lom Taomlar',
        nameUz: 'Bug\'doyli salat',
        descriptionUz: 'Bulgur, bodring, pomidor va limon sos.',
        weightG: 220,
        kcal: 210,
        proteinG: 8,
        fatG: 7,
        carbsG: 30,
        ingredientsUz: ['Bulgur', 'Bodring', 'Pomidor', 'Limon', 'Zaytun moyi'],
        allergens: ['Gluten'],
        priceUzs: 16000,
        dailyStockQty: 30,
        remainingStock: 18,
        prepMinutes: 15,
        mealSlots: ['tushlik', 'kechki_ovqat'],
        tags: ['salat', 'tolali'],
        isActive: true,
      ),
      MenuItem(
        id: 106,
        kitchenId: 3,
        kitchenName: 'Xorazm Milliy Taomlari',
        nameUz: 'Manti',
        descriptionUz: 'Qo\'lda tugilgan, mol go\'shtili manti (6 dona).',
        weightG: 300,
        kcal: 520,
        proteinG: 26,
        fatG: 20,
        carbsG: 58,
        ingredientsUz: ['Xamir', 'Mol go\'shti', 'Piyoz', 'Qalampir'],
        allergens: ['Gluten'],
        priceUzs: 26000,
        dailyStockQty: 30,
        remainingStock: 15,
        prepMinutes: 30,
        mealSlots: ['tushlik', 'kechki_ovqat'],
        tags: ['an\'anaviy'],
        isActive: true,
      ),
      MenuItem(
        id: 107,
        kitchenId: 1,
        kitchenName: 'Urganch Osh Markazi',
        nameUz: 'Somsa',
        descriptionUz: 'Tandirda pishirilgan go\'shtli somsa (1 dona).',
        weightG: 150,
        kcal: 390,
        proteinG: 15,
        fatG: 20,
        carbsG: 38,
        ingredientsUz: ['Xamir', 'Mol go\'shti', 'Piyoz', 'Zira'],
        allergens: ['Gluten'],
        priceUzs: 12000,
        dailyStockQty: 60,
        remainingStock: 42,
        prepMinutes: 15,
        mealSlots: ['nonushta', 'tamaddi'],
        tags: ['tez'],
        isActive: true,
      ),
      MenuItem(
        id: 108,
        kitchenId: 2,
        kitchenName: 'Sog\'lom Taomlar',
        nameUz: 'Qatiq',
        descriptionUz: 'Uy qatig\'i, 200 g.',
        weightG: 200,
        kcal: 120,
        proteinG: 8,
        fatG: 6,
        carbsG: 9,
        ingredientsUz: ['Sut', 'Qatiq tuzmasi'],
        allergens: ['Sut'],
        priceUzs: 8000,
        dailyStockQty: 40,
        remainingStock: 26,
        prepMinutes: 5,
        mealSlots: ['nonushta', 'tamaddi'],
        tags: ['sut mahsuloti'],
        isActive: true,
      ),
    ]);

    orders[userId] = [
      FoodOrder(
        id: 'ORD-$_nextOrderId',
        kitchenId: 1,
        kitchenName: 'Urganch Osh Markazi',
        status: OrderStatus.preparing,
        items: const [
          OrderItemSnapshot(
            nameUz: 'Osh (Palov)',
            weightG: 280,
            kcal: 700,
            proteinG: 32,
            fatG: 28,
            carbsG: 78,
            priceUzs: 28000,
            quantity: 1,
          ),
          OrderItemSnapshot(
            nameUz: 'Achichuk',
            weightG: 150,
            kcal: 60,
            proteinG: 2,
            fatG: 0.5,
            carbsG: 12,
            priceUzs: 9000,
            quantity: 1,
          ),
        ],
        subtotalUzs: 37000,
        deliveryFeeUzs: 10000,
        totalUzs: 47000,
        address: 'Urganch, Amir Temur ko\'chasi 12, 3-xonadon',
        zoneName: 'Markaz',
        deliveryWindow: DeliveryWindow.lunch,
        paymentMethod: PaymentMethod.cash,
        createdAt: today.add(const Duration(hours: 10)),
      ),
    ];
  }

  FoodLogEntry _entry({
    required String name,
    required MealSlot slot,
    required double weightG,
    required double kcal,
    required double protein,
    required double fat,
    required double carbs,
    required FoodSource source,
    required DateTime at,
  }) {
    return FoodLogEntry(
      id: 'log-${_nextId}',
      nameUz: name,
      mealSlot: slot,
      weightG: weightG,
      kcal: kcal,
      proteinG: protein,
      fatG: fat,
      carbsG: carbs,
      source: source,
      consumedAt: at,
    );
  }

  void _indexUser(AppUser user, String password) {
    _passwordsByUser[user.id] = password;
    if (user.phoneE164 != null) _userByPhone[user.phoneE164!] = user.id;
    if (user.email != null) _userByEmail[user.email!.toLowerCase()] = user.id;
    _passwordsByUser[user.id] = password;
  }

  final Map<int, String> _passwordsByUser = {};

  AppUser? findUserByToken(String? token) {
    if (token == null) return null;
    if (!token.startsWith('mock-token-')) return null;
    final id = int.tryParse(token.substring('mock-token-'.length));
    if (id == null) return null;
    return users[id];
  }

  AppUser? findUserByCredentials(String identifier, String password) {
    final id = findUserId(identifier);
    if (id == null) return null;
    final stored = _passwordsByUser[id];
    if (stored == null || stored != password) return null;
    return users[id];
  }

  int? findUserId(String identifier) {
    final trimmed = identifier.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.contains('@')) {
      return _userByEmail[trimmed.toLowerCase()];
    }
    final normalized = _normalizePhone(trimmed);
    return _userByPhone[normalized];
  }

  String _normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (digits.startsWith('+')) return digits;
    if (digits.startsWith('998')) return '+$digits';
    if (digits.length == 9) return '+998$digits';
    return digits;
  }

  AppUser register({
    String? phoneE164,
    String? email,
    required String password,
    String? fullName,
    String? inviteCode,
  }) {
    final normalizedPhone =
        phoneE164 == null || phoneE164.trim().isEmpty
            ? null
            : _normalizePhone(phoneE164);
    final normalizedEmail =
        email == null || email.trim().isEmpty ? null : email.trim().toLowerCase();
    if (normalizedPhone == null && normalizedEmail == null) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Telefon yoki email kiritilishi kerak.',
        statusCode: 422,
      );
    }
    if (normalizedPhone != null && _userByPhone.containsKey(normalizedPhone)) {
      throw const ApiException(
        code: 'CONFLICT',
        message: 'Bu telefon raqam allaqachon ro\'yxatdan o\'tgan.',
        statusCode: 409,
      );
    }
    if (normalizedEmail != null && _userByEmail.containsKey(normalizedEmail)) {
      throw const ApiException(
        code: 'CONFLICT',
        message: 'Bu email allaqachon ro\'yxatdan o\'tgan.',
        statusCode: 409,
      );
    }
    if (pilotInviteOnly && inviteCode?.trim().toUpperCase() != pilotInviteCode) {
      throw const ApiException(
        code: 'INVITE_REQUIRED',
        message: 'Yopiq beta uchun taklif kodi kerak.',
        statusCode: 403,
      );
    }
    final id = _nextUserId++;
    final user = AppUser(
      id: id,
      phoneE164: normalizedPhone,
      email: normalizedEmail,
      fullName: fullName?.trim().isEmpty ?? true ? null : fullName!.trim(),
      role: UserRole.b2c,
      subscriptionTier: SubscriptionTier.free,
      isActive: true,
      inviteCodeUsed: inviteCode?.trim().toUpperCase(),
      createdAt: DateTime.now(),
    );
    users[id] = user;
    _passwordsByUser[id] = password;
    activeUserId = id;
    if (normalizedPhone != null) _userByPhone[normalizedPhone] = id;
    if (normalizedEmail != null) _userByEmail[normalizedEmail] = id;
    return user;
  }

  AuthTokenResponse login({
    String? phoneE164,
    String? email,
    required String password,
  }) {
    final identifier = (phoneE164 != null && phoneE164.trim().isNotEmpty)
        ? phoneE164
        : email;
    if (identifier == null || identifier.trim().isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Email yoki telefon kiritilishi kerak.',
        statusCode: 422,
      );
    }
    final user = findUserByCredentials(identifier, password);
    if (user == null) {
      throw const ApiException(
        code: 'UNAUTHORIZED',
        message: 'Email/telefon yoki parol noto\'g\'ri.',
        statusCode: 401,
      );
    }
    activeUserId = user.id;
    return AuthTokenResponse(
      accessToken: 'mock-token-${user.id}',
      tokenType: 'bearer',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
      isNewUser: false,
      user: user,
    );
  }

  OtpRequestResult requestOtp({String? phoneE164, String? email}) {
    final identifier = (phoneE164?.trim().isNotEmpty ?? false)
        ? _normalizePhone(phoneE164!)
        : (email?.trim() ?? '');
    if (identifier.isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Telefon yoki email kiritilishi kerak.',
        statusCode: 422,
      );
    }
    _lastOtpIdentifier = identifier;
    _otpCounter = 0;
    return OtpRequestResult(
      provider: 'mock',
      identifier: identifier,
      channel: identifier.contains('@') ? 'email' : 'sms',
      expiresInSeconds: 300,
      devCode: '123456',
    );
  }

  AuthTokenResponse verifyOtp({
    String? phoneE164,
    String? email,
    required String code,
    String? fullName,
    String? inviteCode,
  }) {
    if (code.trim() != '123456') {
      throw const ApiException(
        code: 'UNAUTHORIZED',
        message: 'Kod noto\'g\'ri.',
        statusCode: 401,
      );
    }
    final identifier = (phoneE164?.trim().isNotEmpty ?? false)
        ? _normalizePhone(phoneE164!)
        : (email?.trim().toLowerCase() ?? '');
    if (_lastOtpIdentifier != null &&
        identifier.isNotEmpty &&
        _lastOtpIdentifier != identifier) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Kod boshqa raqamga yuborilgan.',
        statusCode: 422,
      );
    }
    final existingId = findUserId(identifier);
    AppUser user;
    if (existingId == null) {
      if (pilotInviteOnly &&
          inviteCode?.trim().toUpperCase() != pilotInviteCode) {
        throw const ApiException(
          code: 'INVITE_REQUIRED',
          message: 'Yopiq beta uchun taklif kodi kerak.',
          statusCode: 403,
        );
      }
      final id = _nextUserId++;
      user = AppUser(
        id: id,
        phoneE164: identifier.contains('@') ? null : identifier,
        email: identifier.contains('@') ? identifier : null,
        fullName: fullName?.trim().isEmpty ?? true ? null : fullName!.trim(),
        role: UserRole.b2c,
        subscriptionTier: SubscriptionTier.free,
        isActive: true,
        inviteCodeUsed: inviteCode?.trim().toUpperCase(),
        createdAt: DateTime.now(),
      );
      users[id] = user;
      _passwordsByUser[id] = demoPassword;
      if (user.phoneE164 != null) _userByPhone[user.phoneE164!] = id;
      if (user.email != null) _userByEmail[user.email!.toLowerCase()] = id;
    } else {
      user = users[existingId]!;
    }
    activeUserId = user.id;
    return AuthTokenResponse(
      accessToken: 'mock-token-${user.id}',
      tokenType: 'bearer',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
      isNewUser: existingId == null,
      user: user,
    );
  }

  WaitlistResult joinWaitlist({
    required String fullName,
    String? phoneE164,
    String? email,
    String city = 'Urganch',
  }) {
    return WaitlistResult(id: _nextId, city: city, status: 'waiting');
  }

  UserProfile buildProfileForRequest(int userId, ProfileUpsertRequest request) {
    final existing = profiles[userId];
    final calc = NutritionCalculator.calculate(
      age: request.age,
      gender: request.gender,
      heightCm: request.heightCm,
      currentWeightKg: request.currentWeightKg,
      targetWeightKg: request.targetWeightKg,
      activityLevel: request.activityLevel,
      goal: request.goal,
    );
    return UserProfile(
      id: existing?.id ?? _nextId,
      userId: userId,
      age: request.age,
      gender: request.gender,
      heightCm: request.heightCm,
      currentWeightKg: request.currentWeightKg,
      targetWeightKg: request.targetWeightKg,
      activityLevel: request.activityLevel,
      goal: request.goal,
      mealsPerDay: request.mealsPerDay,
      dietaryRestrictions: request.dietaryRestrictions,
      allergies: request.allergies,
      dislikedFoods: request.dislikedFoods,
      homeCookingHabit: request.homeCookingHabit,
      budgetLevel: request.budgetLevel,
      householdSize: request.householdSize,
      deliveryZoneId: request.deliveryZoneId,
      healthConditions: request.healthConditions,
      medications: request.medications,
      healthNotes: request.healthNotes,
      bmrKcal: calc.bmrKcal,
      tdeeKcal: calc.tdeeKcal,
      calculatedTargetKcal: calc.targetKcal,
      calculatedProteinG: calc.proteinG,
      calculatedFatG: calc.fatG,
      calculatedCarbsG: calc.carbsG,
      calculatedWaterMl: calc.waterMl,
      manualTargetKcal: existing?.manualTargetKcal,
      manualProteinG: existing?.manualProteinG,
      manualFatG: existing?.manualFatG,
      manualCarbsG: existing?.manualCarbsG,
      manualWaterMl: existing?.manualWaterMl,
      effectiveTargetKcal: existing?.manualTargetKcal ?? calc.targetKcal,
      effectiveProteinG: existing?.manualProteinG ?? calc.proteinG,
      effectiveFatG: existing?.manualFatG ?? calc.fatG,
      effectiveCarbsG: existing?.manualCarbsG ?? calc.carbsG,
      effectiveWaterMl: existing?.manualWaterMl ?? calc.waterMl,
    );
  }

  UserProfile _buildProfile({
    required int userId,
    required int profileId,
    required ProfileUpsertRequest request,
  }) {
    final calc = NutritionCalculator.calculate(
      age: request.age,
      gender: request.gender,
      heightCm: request.heightCm,
      currentWeightKg: request.currentWeightKg,
      targetWeightKg: request.targetWeightKg,
      activityLevel: request.activityLevel,
      goal: request.goal,
    );
    return UserProfile(
      id: profileId,
      userId: userId,
      age: request.age,
      gender: request.gender,
      heightCm: request.heightCm,
      currentWeightKg: request.currentWeightKg,
      targetWeightKg: request.targetWeightKg,
      activityLevel: request.activityLevel,
      goal: request.goal,
      mealsPerDay: request.mealsPerDay,
      dietaryRestrictions: request.dietaryRestrictions,
      allergies: request.allergies,
      dislikedFoods: request.dislikedFoods,
      homeCookingHabit: request.homeCookingHabit,
      budgetLevel: request.budgetLevel,
      householdSize: request.householdSize,
      deliveryZoneId: request.deliveryZoneId,
      healthConditions: request.healthConditions,
      medications: request.medications,
      healthNotes: request.healthNotes,
      bmrKcal: calc.bmrKcal,
      tdeeKcal: calc.tdeeKcal,
      calculatedTargetKcal: calc.targetKcal,
      calculatedProteinG: calc.proteinG,
      calculatedFatG: calc.fatG,
      calculatedCarbsG: calc.carbsG,
      calculatedWaterMl: calc.waterMl,
      effectiveTargetKcal: calc.targetKcal,
      effectiveProteinG: calc.proteinG,
      effectiveFatG: calc.fatG,
      effectiveCarbsG: calc.carbsG,
      effectiveWaterMl: calc.waterMl,
    );
  }

  UserProfile applyTargetOverrides(int userId, TargetOverrideRequest request) {
    final current = profiles[userId];
    if (current == null) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Profil topilmadi.',
        statusCode: 404,
      );
    }
    final updated = UserProfile(
      id: current.id,
      userId: current.userId,
      age: current.age,
      gender: current.gender,
      heightCm: current.heightCm,
      currentWeightKg: current.currentWeightKg,
      targetWeightKg: current.targetWeightKg,
      activityLevel: current.activityLevel,
      goal: current.goal,
      mealsPerDay: current.mealsPerDay,
      dietaryRestrictions: current.dietaryRestrictions,
      allergies: current.allergies,
      dislikedFoods: current.dislikedFoods,
      homeCookingHabit: current.homeCookingHabit,
      budgetLevel: current.budgetLevel,
      householdSize: current.householdSize,
      deliveryZoneId: current.deliveryZoneId,
      healthConditions: current.healthConditions,
      medications: current.medications,
      healthNotes: current.healthNotes,
      bmrKcal: current.bmrKcal,
      tdeeKcal: current.tdeeKcal,
      calculatedTargetKcal: current.calculatedTargetKcal,
      calculatedProteinG: current.calculatedProteinG,
      calculatedFatG: current.calculatedFatG,
      calculatedCarbsG: current.calculatedCarbsG,
      calculatedWaterMl: current.calculatedWaterMl,
      manualTargetKcal:
          request.clearOverrides ? null : request.manualTargetKcal,
      manualProteinG: request.clearOverrides ? null : request.manualProteinG,
      manualFatG: request.clearOverrides ? null : request.manualFatG,
      manualCarbsG: request.clearOverrides ? null : request.manualCarbsG,
      manualWaterMl: request.clearOverrides ? null : request.manualWaterMl,
      effectiveTargetKcal: request.clearOverrides
          ? current.calculatedTargetKcal
          : (request.manualTargetKcal ?? current.manualTargetKcal ??
              current.calculatedTargetKcal),
      effectiveProteinG: request.clearOverrides
          ? current.calculatedProteinG
          : (request.manualProteinG ?? current.manualProteinG ??
              current.calculatedProteinG),
      effectiveFatG: request.clearOverrides
          ? current.calculatedFatG
          : (request.manualFatG ??
              current.manualFatG ??
              current.calculatedFatG),
      effectiveCarbsG: request.clearOverrides
          ? current.calculatedCarbsG
          : (request.manualCarbsG ??
              current.manualCarbsG ??
              current.calculatedCarbsG),
      effectiveWaterMl: request.clearOverrides
          ? current.calculatedWaterMl
          : (request.manualWaterMl ??
              current.manualWaterMl ??
              current.calculatedWaterMl),
    );
    profiles[userId] = updated;
    return updated;
  }

  ProfileProgress buildProgress(int userId) {
    final profile = profiles[userId]!;
    final logs = (weights[userId] ?? [])..sort(
      (a, b) => a.loggedDate.compareTo(b.loggedDate),
    );
    final start = logs.isNotEmpty ? logs.first.weightKg : profile.currentWeightKg;
    final current = profile.currentWeightKg;
    final today = isoDate(DateTime.now());
    final todayWater =
        (waterLogs[userId]?[today] ?? []).fold(0, (sum, e) => sum + e.amountMl);
    return ProfileProgress(
      currentWeightKg: current,
      startWeightKg: start,
      targetWeightKg: profile.targetWeightKg,
      weightChangeKg: current - start,
      remainingToGoalKg: current - profile.targetWeightKg,
      todayWaterMl: todayWater,
      targetWaterMl: profile.effectiveWaterMl,
      streakDays: 5,
      weightHistory: logs,
    );
  }

  WaterLogEntry addWater(int userId, int amountMl, DateTime date) {
    final key = isoDate(date);
    final entries = waterLogs.putIfAbsent(userId, () => {});
    final dayEntries = entries.putIfAbsent(key, () => []);
    final entry = WaterLogEntry(
      id: _nextId,
      amountMl: amountMl,
      loggedDate: dateOnly(date),
      loggedAt: DateTime.now(),
    );
    dayEntries.add(entry);
    return entry;
  }

  WeightLog addWeight(int userId, double weightKg, String? note) {
    final entry = WeightLog(
      id: _nextId,
      weightKg: weightKg,
      loggedDate: dateOnly(DateTime.now()),
      note: note,
      createdAt: DateTime.now(),
    );
    weights.putIfAbsent(userId, () => []).add(entry);
    final profile = profiles[userId];
    if (profile != null) {
      final updated = _profileWithWeight(profile, weightKg);
      profiles[userId] = updated;
      recordMetricSnapshot(userId, profile, updated);
    }
    return entry;
  }

  void recordMetricSnapshot(
    int userId,
    UserProfile? previous,
    UserProfile next,
  ) {
    final changed = <String>[];
    final prevMap = <String, dynamic>{};
    if (previous != null) {
      if ((previous.currentWeightKg - next.currentWeightKg).abs() > 0.01) {
        changed.add('weight_kg');
        prevMap['weight_kg'] = previous.currentWeightKg;
      }
      if ((previous.heightCm - next.heightCm).abs() > 0.01) {
        changed.add('height_cm');
        prevMap['height_cm'] = previous.heightCm;
      }
      if (previous.age != next.age) {
        changed.add('age');
        prevMap['age'] = previous.age;
      }
      if (previous.goal != next.goal) {
        changed.add('goal');
        prevMap['goal'] = previous.goal.wire;
      }
      if ((previous.targetWeightKg - next.targetWeightKg).abs() > 0.01) {
        changed.add('target_weight_kg');
        prevMap['target_weight_kg'] = previous.targetWeightKg;
      }
      if (previous.householdSize != next.householdSize) {
        changed.add('household_size');
        prevMap['household_size'] = previous.householdSize;
      }
      if (previous.calculatedTargetKcal != next.calculatedTargetKcal) {
        changed.add('calculated_target_kcal');
        prevMap['calculated_target_kcal'] = previous.calculatedTargetKcal;
      }
      if (changed.isEmpty) return;
    } else {
      changed.add('initial');
    }
    metricSnapshots.putIfAbsent(userId, () => []).insert(
          0,
          BodyMetricSnapshot(
            id: _nextId,
            loggedAt: DateTime.now(),
            weightKg: next.currentWeightKg,
            heightCm: next.heightCm,
            age: next.age,
            goal: next.goal.wire,
            targetWeightKg: next.targetWeightKg,
            householdSize: next.householdSize,
            calculatedTargetKcal: next.calculatedTargetKcal,
            changedFields: changed,
            previous: prevMap,
          ),
        );
  }

  UserProfile _profileWithWeight(UserProfile p, double weightKg) {
    return UserProfile(
      id: p.id,
      userId: p.userId,
      age: p.age,
      gender: p.gender,
      heightCm: p.heightCm,
      currentWeightKg: weightKg,
      targetWeightKg: p.targetWeightKg,
      activityLevel: p.activityLevel,
      goal: p.goal,
      mealsPerDay: p.mealsPerDay,
      dietaryRestrictions: p.dietaryRestrictions,
      allergies: p.allergies,
      dislikedFoods: p.dislikedFoods,
      homeCookingHabit: p.homeCookingHabit,
      budgetLevel: p.budgetLevel,
      householdSize: p.householdSize,
      deliveryZoneId: p.deliveryZoneId,
      healthConditions: p.healthConditions,
      medications: p.medications,
      healthNotes: p.healthNotes,
      bmrKcal: p.bmrKcal,
      tdeeKcal: p.tdeeKcal,
      calculatedTargetKcal: p.calculatedTargetKcal,
      calculatedProteinG: p.calculatedProteinG,
      calculatedFatG: p.calculatedFatG,
      calculatedCarbsG: p.calculatedCarbsG,
      calculatedWaterMl: p.calculatedWaterMl,
      manualTargetKcal: p.manualTargetKcal,
      manualProteinG: p.manualProteinG,
      manualFatG: p.manualFatG,
      manualCarbsG: p.manualCarbsG,
      manualWaterMl: p.manualWaterMl,
      effectiveTargetKcal: p.effectiveTargetKcal,
      effectiveProteinG: p.effectiveProteinG,
      effectiveFatG: p.effectiveFatG,
      effectiveCarbsG: p.effectiveCarbsG,
      effectiveWaterMl: p.effectiveWaterMl,
    );
  }

  List<FoodLogEntry> diaryEntries(int userId, DateTime date) {
    final key = isoDate(date);
    return diaries.putIfAbsent(userId, () => {}).putIfAbsent(key, () => []);
  }

  DailyDiary diaryFor(int userId, DateTime date) {
    return DailyDiary(
      date: dateOnly(date),
      entries: List.unmodifiable(diaryEntries(userId, date)),
    );
  }

  FoodLogEntry addFoodLog(
    int userId,
    FoodLogEntry entry,
    DateTime date,
  ) {
    diaryEntries(userId, date).add(entry);
    final recent = recentFoods.putIfAbsent(userId, () => []);
    recent.removeWhere((item) => item.nameUz == entry.nameUz);
    recent.insert(
      0,
      RecentFood(
        nameUz: entry.nameUz,
        dishId: entry.dishId,
        weightG: entry.weightG,
        kcal: entry.kcal,
        proteinG: entry.proteinG,
        fatG: entry.fatG,
        carbsG: entry.carbsG,
      ),
    );
    if (recent.length > 10) recent.removeRange(10, recent.length);
    return entry;
  }

  FoodLogEntry newFoodLog({
    required String nameUz,
    required MealSlot slot,
    required double weightG,
    required double kcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    required FoodSource source,
    int? dishId,
    String? sourceNote,
  }) {
    return FoodLogEntry(
      id: 'log-${_nextId}',
      nameUz: nameUz,
      mealSlot: slot,
      weightG: weightG,
      kcal: kcal,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      source: source,
      consumedAt: DateTime.now(),
      dishId: dishId,
      sourceNote: sourceNote,
    );
  }

  bool removeFoodLog(int userId, DateTime date, String id) {
    final entries = diaryEntries(userId, date);
    final before = entries.length;
    entries.removeWhere((item) => item.id == id);
    return entries.length != before;
  }

  bool updateFoodLog(int userId, DateTime date, FoodLogEntry updated) {
    final entries = diaryEntries(userId, date);
    final index = entries.indexWhere((item) => item.id == updated.id);
    if (index == -1) return false;
    entries[index] = updated;
    return true;
  }

  List<DiaryHistoryPoint> diaryHistory(
    int userId,
    int days,
    int targetKcal,
  ) {
    final today = dateOnly(DateTime.now());
    final result = <DiaryHistoryPoint>[];
    for (var i = days - 1; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final entries = diaries[userId]?[isoDate(day)] ?? [];
      final kcal = entries.fold<double>(0, (sum, e) => sum + e.kcal);
      final protein = entries.fold<double>(0, (sum, e) => sum + e.proteinG);
      final fat = entries.fold<double>(0, (sum, e) => sum + e.fatG);
      final carbs = entries.fold<double>(0, (sum, e) => sum + e.carbsG);
      final water = (waterLogs[userId]?[isoDate(day)] ?? [])
          .fold<int>(0, (sum, e) => sum + e.amountMl);
      result.add(
        DiaryHistoryPoint(
          date: day,
          kcal: kcal,
          targetKcal: targetKcal.toDouble(),
          proteinG: protein,
          fatG: fat,
          carbsG: carbs,
          waterMl: water.toDouble(),
        ),
      );
    }
    return result;
  }

  MealPlan _buildPlan({
    required int targetKcal,
    required int daysCount,
  }) {
    final days = <MealPlanDay>[];
    for (var d = 0; d < daysCount; d++) {
      final factor = 1.0 + ((d % 3) - 1) * 0.015;
      final lunchNames = ['Osh (Palov)', 'Sho\'rva', 'Lag\'mon'];
      final dinnerNames = ['Tovuq gril', 'Bug\'doyli salat', 'Manti'];
      final items = <PlannedMealItem>[
        _planItem(
          day: d,
          slot: MealSlot.breakfast,
          dishId: 4,
          name: 'Sutli bo\'tqa',
          weightG: 320,
          kcal: 356 * factor,
          protein: 16,
          fat: 10,
          carbs: 50,
          ingredients: const [
            PlanIngredient(nameUz: 'Guruch', amountG: 50),
            PlanIngredient(nameUz: 'Sut', amountG: 250),
            PlanIngredient(nameUz: 'Shakar', amountG: 10),
          ],
        ),
        _planItem(
          day: d,
          slot: MealSlot.lunch,
          dishId: 1,
          name: lunchNames[d % lunchNames.length],
          weightG: 280,
          kcal: 700 * factor,
          protein: 32,
          fat: 28,
          carbs: 78,
          source: d % 2 == 0 ? PlanMealSource.order : PlanMealSource.home,
          priceUzs: 28000,
          ingredients: const [
            PlanIngredient(nameUz: 'Guruch', amountG: 120),
            PlanIngredient(nameUz: 'Go\'sht', amountG: 90),
            PlanIngredient(nameUz: 'Sabzi', amountG: 60),
            PlanIngredient(nameUz: 'Piyoz', amountG: 25),
            PlanIngredient(nameUz: 'O\'simlik yog\'i', amountG: 25),
          ],
        ),
        _planItem(
          day: d,
          slot: MealSlot.dinner,
          dishId: 9,
          name: dinnerNames[d % dinnerNames.length],
          weightG: 250,
          kcal: 480 * factor,
          protein: 50,
          fat: 22,
          carbs: 10,
          source: d % 3 == 0 ? PlanMealSource.order : PlanMealSource.home,
          priceUzs: 32000,
          ingredients: const [
            PlanIngredient(nameUz: 'Tovuq filesi', amountG: 220),
            PlanIngredient(nameUz: 'Ziravorlar', amountG: 5),
          ],
        ),
        _planItem(
          day: d,
          slot: MealSlot.dinner,
          dishId: 6,
          name: 'Achichuk',
          weightG: 150,
          kcal: 60 * factor,
          protein: 2,
          fat: 0.5,
          carbs: 12,
          ingredients: const [
            PlanIngredient(nameUz: 'Pomidor', amountG: 100),
            PlanIngredient(nameUz: 'Piyoz', amountG: 30),
            PlanIngredient(nameUz: 'Ko\'kat', amountG: 20),
          ],
        ),
        _planItem(
          day: d,
          slot: MealSlot.snack,
          dishId: 8,
          name: 'Qatiq',
          weightG: 200,
          kcal: 120 * factor,
          protein: 8,
          fat: 6,
          carbs: 9,
          ingredients: const [
            PlanIngredient(nameUz: 'Qatiq', amountG: 200),
          ],
        ),
        _planItem(
          day: d,
          slot: MealSlot.snack,
          dishId: 5,
          name: 'Non',
          weightG: 70,
          kcal: 182 * factor,
          protein: 6,
          fat: 1.5,
          carbs: 35,
          ingredients: const [
            PlanIngredient(nameUz: 'Non', amountG: 70),
          ],
        ),
      ];
      days.add(MealPlanDay(dayIndex: d, items: items));
    }

    final groceries = <String, GroceryItem>{};
    for (final day in days) {
      for (final item in day.items) {
        for (final ingredient in item.ingredients) {
          final existing = groceries[ingredient.nameUz];
          if (existing == null) {
            groceries[ingredient.nameUz] = GroceryItem(
              nameUz: ingredient.nameUz,
              amountG: ingredient.amountG,
              unit: ingredient.nameUz == 'Sut' ? 'ml' : 'g',
              isCountable: false,
            );
          } else {
            groceries[ingredient.nameUz] = existing.copyWith(
              amountG: existing.amountG + ingredient.amountG,
            );
          }
        }
      }
    }
    final groceryList = groceries.values.toList()
      ..sort((a, b) => a.nameUz.compareTo(b.nameUz));

    return MealPlan(
      id: 'plan-${_nextId}',
      daysCount: daysCount,
      targetKcalPerDay: targetKcal,
      days: days,
      groceries: groceryList,
      familySize: 1,
    );
  }

  PlannedMealItem _planItem({
    required int day,
    required MealSlot slot,
    required int dishId,
    required String name,
    required double weightG,
    required double kcal,
    required double protein,
    required double fat,
    required double carbs,
    PlanMealSource source = PlanMealSource.home,
    int priceUzs = 0,
    List<PlanIngredient> ingredients = const [],
  }) {
    return PlannedMealItem(
      id: 'plan-item-${_nextId}',
      dayIndex: day,
      slot: slot,
      dishId: dishId,
      nameUz: name,
      weightG: weightG,
      kcal: kcal,
      proteinG: protein,
      fatG: fat,
      carbsG: carbs,
      source: source,
      estimatedPriceUzs: priceUzs,
      ingredients: ingredients,
    );
  }

  MealPlan buildPlanForUser(int userId, {required int daysCount}) {
    final profile = profiles[userId];
    final target = profile?.effectiveTargetKcal ?? 2000;
    final plan = _buildPlan(targetKcal: target, daysCount: daysCount);
    plans[userId] = plan;
    return plan;
  }

  FoodOrder placeOrder({
    required int userId,
    required int kitchenId,
    required String kitchenName,
    required List<CartLine> lines,
    required DeliveryZone zone,
    required String address,
    required DeliveryWindow window,
    required PaymentMethod payment,
    String? comment,
  }) {
    final subtotal = lines.fold<int>(0, (sum, line) => sum + line.lineTotalUzs);
    final order = FoodOrder(
      id: 'ORD-${_nextOrderId++}',
      kitchenId: kitchenId,
      kitchenName: kitchenName,
      status: OrderStatus.pending,
      items: lines
          .map(
            (line) => OrderItemSnapshot(
              nameUz: line.item.nameUz,
              weightG: line.item.weightG,
              kcal: line.item.kcal,
              proteinG: line.item.proteinG,
              fatG: line.item.fatG,
              carbsG: line.item.carbsG,
              priceUzs: line.item.priceUzs,
              quantity: line.quantity,
            ),
          )
          .toList(),
      subtotalUzs: subtotal,
      deliveryFeeUzs: zone.deliveryFeeUzs,
      totalUzs: subtotal + zone.deliveryFeeUzs,
      address: address,
      zoneName: zone.name,
      deliveryWindow: window,
      paymentMethod: payment,
      createdAt: DateTime.now(),
      mealSlot: lines.isNotEmpty && lines.first.item.mealSlots.isNotEmpty
          ? lines.first.item.mealSlots.first
          : 'tushlik',
      comment: comment,
    );
    orders.putIfAbsent(userId, () => []).insert(0, order);
    return order;
  }
}
