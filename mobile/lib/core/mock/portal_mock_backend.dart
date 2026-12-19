import 'dart:convert';

import '../../features/admin/models/admin_models.dart';
import '../../features/b2b/models/b2b_models.dart';
import '../../features/kitchen/models/kitchen_models.dart';
import '../../features/marketplace/models/marketplace_models.dart';
import '../network/api_exception.dart';
import '../utils/formatters.dart';
import 'mock_store.dart';

/// Shared in-memory mock for staff portals (kitchen, B2B, admin) until their
/// backend endpoints are ready. Uses Uzbek Latin mock data only.
class PortalMockBackend {
  PortalMockBackend(this._store) {
    _seed();
  }

  final MockStore _store;
  final List<KitchenOrder> _kitchenOrders = [];
  final List<B2bEmployee> _employees = [];
  final List<BulkSchedule> _schedules = [];
  final List<CanonicalDish> _dishes = [];
  final List<AdminPartner> _partners = [];
  final List<AdminInvite> _invites = [];
  final List<MenuItem> _suspicious = [];

  AdminSettings _settings = const AdminSettings(
    premiumPriceUzs: 39000,
    commissionBps: 1300,
    pilotGateEnabled: true,
  );

  static const int _kitchenId = 1;
  static const String _kitchenName = 'Urganch Osh Markazi';

  void _seed() {
    final now = DateTime.now();
    final today = dateOnly(now);
    OrderItemSnapshot item(
      String name,
      double weight,
      double kcal,
      double protein,
      double fat,
      double carbs,
      int price,
      int qty,
    ) {
      return OrderItemSnapshot(
        nameUz: name,
        weightG: weight,
        kcal: kcal,
        proteinG: protein,
        fatG: fat,
        carbsG: carbs,
        priceUzs: price,
        quantity: qty,
      );
    }

    KitchenOrder order({
      required String id,
      required String customer,
      required String phone,
      required OrderStatus status,
      required List<OrderItemSnapshot> items,
      required int deliveryFee,
      required DeliveryWindow window,
      required DateTime createdAt,
      List<String> allergens = const [],
      String? comment,
      String? rejectReason,
    }) {
      final subtotal = items.fold<int>(
        0,
        (sum, entry) => sum + entry.priceUzs * entry.quantity,
      );
      return KitchenOrder(
        id: id,
        customerName: customer,
        customerPhone: phone,
        status: status,
        items: items,
        subtotalUzs: subtotal,
        deliveryFeeUzs: deliveryFee,
        totalUzs: subtotal + deliveryFee,
        address: 'Urganch, Amir Temur ko\'chasi 12, 3-xonadon',
        zoneName: 'Markaz',
        deliveryWindow: window,
        createdAt: createdAt,
        customerAllergens: allergens,
        comment: comment,
        rejectReason: rejectReason,
      );
    }

    _kitchenOrders.addAll([
      order(
        id: 'ORD-1002',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.preparing,
        items: [
          item('Osh (Palov)', 280, 700, 32, 28, 78, 28000, 1),
          item('Achichuk', 150, 60, 2, 0.5, 12, 9000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.lunch,
        createdAt: now.subtract(const Duration(minutes: 25)),
        allergens: const ['Yong\'oq'],
        comment: 'Piyozsiz',
      ),
      order(
        id: 'ORD-1003',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.pending,
        items: [
          item('Tovuq gril', 250, 480, 52, 18, 8, 29000, 1),
          item('Somsa', 150, 390, 15, 20, 38, 12000, 2),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.asap,
        createdAt: now.subtract(const Duration(minutes: 8)),
      ),
      order(
        id: 'ORD-1004',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.pending,
        items: [
          item('Sutli bo\'tqa', 300, 310, 14, 9, 44, 15000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.lunch,
        createdAt: now.subtract(const Duration(minutes: 4)),
        allergens: const ['Yong\'oq'],
      ),
      order(
        id: 'ORD-1005',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.confirmed,
        items: [
          item('Osh (Palov)', 280, 700, 32, 28, 78, 28000, 2),
        ],
        deliveryFee: 12000,
        window: DeliveryWindow.lunch,
        createdAt: now.subtract(const Duration(minutes: 18)),
      ),
      order(
        id: 'ORD-1006',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.ready,
        items: [
          item('Tovuq gril', 250, 480, 52, 18, 8, 29000, 1),
          item('Achichuk', 150, 60, 2, 0.5, 12, 9000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.dinner,
        createdAt: now.subtract(const Duration(minutes: 42)),
      ),
      order(
        id: 'ORD-1007',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.outForDelivery,
        items: [
          item('Osh (Palov)', 250, 620, 28, 24, 68, 26000, 1),
        ],
        deliveryFee: 12000,
        window: DeliveryWindow.asap,
        createdAt: now.subtract(const Duration(minutes: 55)),
      ),
      order(
        id: 'ORD-1008',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.delivered,
        items: [
          item('Osh (Palov)', 280, 700, 32, 28, 78, 28000, 1),
          item('Achichuk', 150, 60, 2, 0.5, 12, 9000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.lunch,
        createdAt: today.subtract(const Duration(days: 2, hours: 4)),
      ),
      order(
        id: 'ORD-1009',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.delivered,
        items: [
          item('Tovuq gril', 250, 480, 52, 18, 8, 29000, 2),
        ],
        deliveryFee: 12000,
        window: DeliveryWindow.dinner,
        createdAt: today.subtract(const Duration(days: 4, hours: 3)),
      ),
      order(
        id: 'ORD-1010',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.delivered,
        items: [
          item('Somsa', 150, 390, 15, 20, 38, 12000, 3),
          item('Sho\'rva', 300, 180, 12, 7, 18, 18000, 1),
        ],
        deliveryFee: 15000,
        window: DeliveryWindow.lunch,
        createdAt: today.subtract(const Duration(days: 12, hours: 2)),
      ),
      order(
        id: 'ORD-1011',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.delivered,
        items: [
          item('Osh (Palov)', 280, 700, 32, 28, 78, 28000, 3),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.lunch,
        createdAt: today.subtract(const Duration(days: 34, hours: 5)),
      ),
      order(
        id: 'ORD-1012',
        customer: 'Dilnoza Karimova',
        phone: '+998 90 000 00 02',
        status: OrderStatus.rejected,
        items: [
          item('Sutli bo\'tqa', 300, 310, 14, 9, 44, 15000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.lunch,
        createdAt: today.subtract(const Duration(days: 1, hours: 6)),
        rejectReason: 'Masalliq tugagan',
      ),
      order(
        id: 'ORD-1013',
        customer: 'Jasur Toshmatov',
        phone: '+998 90 000 00 03',
        status: OrderStatus.cancelled,
        items: [
          item('Somsa', 150, 390, 15, 20, 38, 12000, 1),
        ],
        deliveryFee: 10000,
        window: DeliveryWindow.asap,
        createdAt: today.subtract(const Duration(days: 3, hours: 1)),
      ),
    ]);

    // Canonical Uzbek dishes for admin console + kitchen clone templates.
    _dishes.addAll(const [
      CanonicalDish(
        id: 1,
        nameUz: 'Osh (Palov)',
        aliases: ['osh', 'palov'],
        category: 'asosiy_taom',
        prepMinutes: 60,
        kcalPer100g: 220,
        proteinPer100g: 10,
        fatPer100g: 8.6,
        carbsPer100g: 28,
        fiberPer100g: 1.5,
        allergens: [],
        tags: ['an\'anaviy', 'mahalliy'],
        priceUzs: 26000,
        portionUnit: 'porsiya',
        portionGrams: 250,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 2,
        nameUz: 'Sho\'rva',
        aliases: ['sho\'rva', 'shorva'],
        category: 'shorva',
        prepMinutes: 40,
        kcalPer100g: 60,
        proteinPer100g: 4,
        fatPer100g: 2.3,
        carbsPer100g: 6,
        fiberPer100g: 1,
        allergens: [],
        tags: ['mahalliy'],
        priceUzs: 18000,
        portionUnit: 'kosa',
        portionGrams: 300,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 3,
        nameUz: 'Achichuk',
        aliases: ['achichuk', 'salat'],
        category: 'salat',
        prepMinutes: 10,
        kcalPer100g: 40,
        proteinPer100g: 1.3,
        fatPer100g: 0.3,
        carbsPer100g: 8,
        fiberPer100g: 1.5,
        allergens: [],
        tags: ['mavsumiy'],
        priceUzs: 9000,
        portionUnit: 'porsiya',
        portionGrams: 150,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 4,
        nameUz: 'Somsa',
        aliases: ['somsa'],
        category: 'tamaddi',
        prepMinutes: 25,
        kcalPer100g: 260,
        proteinPer100g: 10,
        fatPer100g: 13.3,
        carbsPer100g: 25.3,
        fiberPer100g: 1,
        allergens: ['Gluten'],
        tags: ['tez'],
        priceUzs: 12000,
        portionUnit: 'dona',
        portionGrams: 150,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 5,
        nameUz: 'Tovuq gril',
        aliases: ['tovuq', 'grill'],
        category: 'asosiy_taom',
        prepMinutes: 20,
        kcalPer100g: 192,
        proteinPer100g: 20.8,
        fatPer100g: 7.2,
        carbsPer100g: 3.2,
        fiberPer100g: 0,
        allergens: [],
        tags: ['oqsilga boy'],
        priceUzs: 29000,
        portionUnit: 'porsiya',
        portionGrams: 250,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 6,
        nameUz: 'Sutli bo\'tqa',
        aliases: ['bo\'tqa', 'sutli'],
        category: 'nonushta',
        prepMinutes: 15,
        kcalPer100g: 110,
        proteinPer100g: 5,
        fatPer100g: 3.2,
        carbsPer100g: 15.7,
        fiberPer100g: 0.5,
        allergens: ['Sut', 'Gluten'],
        tags: ['mahalliy'],
        priceUzs: 15000,
        portionUnit: 'kosa',
        portionGrams: 300,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.active,
      ),
      CanonicalDish(
        id: 7,
        nameUz: 'Lag\'mon',
        aliases: ['lag\'mon', 'lagmon'],
        category: 'asosiy_taom',
        prepMinutes: 45,
        kcalPer100g: 140,
        proteinPer100g: 6,
        fatPer100g: 4.5,
        carbsPer100g: 19.5,
        fiberPer100g: 1.2,
        allergens: ['Gluten'],
        tags: ['an\'anaviy'],
        priceUzs: 24000,
        portionUnit: 'porsiya',
        portionGrams: 350,
        verifiedByDietitian: false,
        status: CanonicalDishStatus.pending,
      ),
      CanonicalDish(
        id: 8,
        nameUz: 'Shivit oshi',
        aliases: ['shivit oshi', 'ko\'k osh'],
        category: 'asosiy_taom',
        prepMinutes: 55,
        kcalPer100g: 185,
        proteinPer100g: 8,
        fatPer100g: 7,
        carbsPer100g: 23,
        fiberPer100g: 2,
        allergens: [],
        tags: ['mahalliy', 'mavsumiy'],
        priceUzs: 27000,
        portionUnit: 'porsiya',
        portionGrams: 250,
        verifiedByDietitian: false,
        status: CanonicalDishStatus.pending,
      ),
      CanonicalDish(
        id: 9,
        nameUz: 'Manti',
        aliases: ['manti'],
        category: 'asosiy_taom',
        prepMinutes: 50,
        kcalPer100g: 230,
        proteinPer100g: 11,
        fatPer100g: 11,
        carbsPer100g: 22,
        fiberPer100g: 1.1,
        allergens: ['Gluten'],
        tags: [],
        priceUzs: 25000,
        portionUnit: 'porsiya',
        portionGrams: 250,
        verifiedByDietitian: true,
        status: CanonicalDishStatus.archived,
      ),
    ]);

    _partners.addAll(const [
      AdminPartner(
        id: 1,
        nameUz: 'Urganch Osh Markazi',
        addressUz: 'Urganch, Al-Xorazmiy ko\'chasi 24',
        rating: 4.8,
        commissionBps: 1300,
        status: PartnerStatus.active,
      ),
      AdminPartner(
        id: 2,
        nameUz: 'Sog\'lom Taomlar',
        addressUz: 'Urganch, Mustaqillik ko\'chasi 8',
        rating: 4.7,
        commissionBps: 1200,
        status: PartnerStatus.active,
      ),
      AdminPartner(
        id: 3,
        nameUz: 'Xorazm Milliy Taomlari',
        addressUz: 'Urganch, Beruniy ko\'chasi 41',
        rating: 4.6,
        commissionBps: 1500,
        status: PartnerStatus.active,
      ),
      AdminPartner(
        id: 4,
        nameUz: 'Yangi Ta\'m Oshxonasi',
        addressUz: 'Urganch, Alpomish ko\'chasi 3',
        rating: 4.4,
        commissionBps: 1300,
        status: PartnerStatus.pending,
      ),
    ]);

    _invites.addAll(const [
      AdminInvite(
        code: 'URGANCH-PILOT-01',
        maxUses: 500,
        usedCount: 128,
        city: 'Urganch',
        isActive: true,
      ),
      AdminInvite(
        code: 'XORAZM-EARLY-2026',
        maxUses: 100,
        usedCount: 100,
        city: 'Urganch',
        isActive: false,
      ),
    ]);

    _suspicious.addAll(const [
      MenuItem(
        id: 901,
        kitchenId: 1,
        kitchenName: 'Urganch Osh Markazi',
        nameUz: 'Tez gazak',
        descriptionUz: 'Oshxona menyusidagi tekshiruv talab qiladigan taom.',
        weightG: 200,
        kcal: 120,
        proteinG: 4,
        fatG: 18,
        carbsG: 60,
        ingredientsUz: ['Xamir', 'Yog\''],
        allergens: ['Gluten'],
        priceUzs: 14000,
        dailyStockQty: 20,
        remainingStock: 5,
        prepMinutes: 10,
        mealSlots: ['tamaddi'],
        tags: ['tez'],
        isActive: true,
      ),
      MenuItem(
        id: 902,
        kitchenId: 2,
        kitchenName: 'Sog\'lom Taomlar',
        nameUz: 'Protein kokteyl',
        descriptionUz: 'Energiya qiymati makrolarga mos emas.',
        weightG: 300,
        kcal: 520,
        proteinG: 48,
        fatG: 4,
        carbsG: 8,
        ingredientsUz: ['Sut', 'Oqsil'],
        allergens: ['Sut'],
        priceUzs: 22000,
        dailyStockQty: 25,
        remainingStock: 12,
        prepMinutes: 5,
        mealSlots: ['tamaddi'],
        tags: ['oqsilga boy'],
        isActive: true,
      ),
    ]);

    _employees.addAll(const [
      B2bEmployee(
        id: 1,
        name: 'Aziz Karimov',
        email: 'aziz.karimov@xorazmlogistika.uz',
        monthlyBudgetUzs: 150000,
        isActive: true,
      ),
      B2bEmployee(
        id: 2,
        name: 'Madina Yusupova',
        email: 'madina.yusupova@xorazmlogistika.uz',
        monthlyBudgetUzs: 150000,
        isActive: true,
      ),
      B2bEmployee(
        id: 3,
        name: 'Rustam Qodirov',
        email: 'rustam.qodirov@xorazmlogistika.uz',
        monthlyBudgetUzs: 120000,
        isActive: true,
      ),
    ]);

    final prevMonth = DateTime(now.year, now.month - 1, 12);
    final prevMonth2 = DateTime(now.year, now.month - 2, 9);
    _schedules.addAll([
      BulkSchedule(
        id: 'BLK-1003',
        kitchenName: _kitchenName,
        itemName: 'Osh (Palov)',
        quantity: 12,
        unitPriceUzs: 26000,
        deliveryDate: today.add(const Duration(days: 2)),
        recurrence: BulkRecurrence.weekly,
        status: 'pending',
      ),
      BulkSchedule(
        id: 'BLK-1002',
        kitchenName: 'Sog\'lom Taomlar',
        itemName: 'Tovuq gril',
        quantity: 8,
        unitPriceUzs: 29000,
        deliveryDate: today.subtract(const Duration(days: 3)),
        recurrence: BulkRecurrence.once,
        status: 'delivered',
      ),
      BulkSchedule(
        id: 'BLK-1001',
        kitchenName: _kitchenName,
        itemName: 'Osh (Palov)',
        quantity: 15,
        unitPriceUzs: 26000,
        deliveryDate: prevMonth,
        recurrence: BulkRecurrence.weekly,
        status: 'delivered',
      ),
      BulkSchedule(
        id: 'BLK-1000',
        kitchenName: 'Sog\'lom Taomlar',
        itemName: 'Sutli bo\'tqa',
        quantity: 20,
        unitPriceUzs: 15000,
        deliveryDate: prevMonth2,
        recurrence: BulkRecurrence.daily,
        status: 'delivered',
      ),
    ]);
  }

  Future<void> _tick([int ms = 140]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  // ---------------------------------------------------------------- Kitchen

  List<PartnerKitchen> listPartnerKitchens() {
    return List.unmodifiable(_store.kitchens);
  }

  PartnerKitchen? currentKitchenProfile() {
    for (final kitchen in _store.kitchens) {
      if (kitchen.id == _kitchenId) return kitchen;
    }
    return null;
  }

  List<MenuItem> listStoreMenuItems() {
    return List.unmodifiable(_store.menuItems);
  }

  Future<List<KitchenOrder>> listKitchenOrders() async {
    await _tick();
    return List.unmodifiable(_kitchenOrders);
  }

  Future<KitchenOrder> updateKitchenOrderStatus(
    String orderId,
    OrderStatus status, {
    String? rejectReason,
  }) async {
    await _tick(180);
    final index = _kitchenOrders.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Buyurtma topilmadi.',
        statusCode: 404,
      );
    }
    final updated = _kitchenOrders[index].copyWith(
      status: status,
      rejectReason: rejectReason,
    );
    _kitchenOrders[index] = updated;
    return updated;
  }

  Future<List<MenuItem>> listKitchenMenu() async {
    await _tick();
    return _store.menuItems
        .where((item) => item.kitchenId == _kitchenId)
        .toList();
  }

  Future<MenuItem> saveKitchenMenuItem({
    MenuItem? existing,
    required String nameUz,
    required double weightG,
    required double kcal,
    required double proteinG,
    required double fatG,
    required double carbsG,
    required List<String> ingredientsUz,
    required List<String> allergens,
    required int priceUzs,
    required int dailyStockQty,
    required bool isActive,
    String? imageUrl,
  }) async {
    await _tick(220);
    if (nameUz.trim().isEmpty ||
        weightG <= 0 ||
        kcal <= 0 ||
        proteinG < 0 ||
        fatG < 0 ||
        carbsG < 0 ||
        priceUzs <= 0 ||
        dailyStockQty < 0 ||
        ingredientsUz.isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Majburiy maydonlarni to\'ldiring.',
        statusCode: 422,
      );
    }
    final MenuItem saved;
    if (existing != null) {
      final index = _store.menuItems.indexWhere((m) => m.id == existing.id);
      saved = existing.copyWith(
        nameUz: nameUz.trim(),
        weightG: weightG,
        kcal: kcal,
        proteinG: proteinG,
        fatG: fatG,
        carbsG: carbsG,
        ingredientsUz: ingredientsUz,
        allergens: allergens,
        priceUzs: priceUzs,
        dailyStockQty: dailyStockQty,
        remainingStock: dailyStockQty,
        isActive: isActive,
        imageUrl: imageUrl ?? existing.imageUrl,
      );
      if (index != -1) {
        _store.menuItems[index] = saved;
      } else {
        _store.menuItems.add(saved);
      }
      return saved;
    }
    final nextId = _store.menuItems.fold<int>(
          0,
          (max, item) => item.id > max ? item.id : max,
        ) +
        1;
    saved = MenuItem(
      id: nextId,
      kitchenId: _kitchenId,
      kitchenName: _kitchenName,
      nameUz: nameUz.trim(),
      descriptionUz: '${_kitchenName} menyusidagi yangi taom.',
      weightG: weightG,
      kcal: kcal,
      proteinG: proteinG,
      fatG: fatG,
      carbsG: carbsG,
      ingredientsUz: ingredientsUz,
      allergens: allergens,
      priceUzs: priceUzs,
      dailyStockQty: dailyStockQty,
      remainingStock: dailyStockQty,
      prepMinutes: 20,
      mealSlots: const ['tushlik'],
      tags: const ['yangi'],
      isActive: isActive,
      imageUrl: imageUrl,
    );
    _store.menuItems.add(saved);
    return saved;
  }

  Future<MenuItem> setKitchenMenuItemActive(
    MenuItem item,
    bool active,
  ) async {
    await _tick(120);
    final index = _store.menuItems.indexWhere((m) => m.id == item.id);
    final updated = item.copyWith(isActive: active);
    if (index != -1) _store.menuItems[index] = updated;
    return updated;
  }

  List<CanonicalDish> kitchenCloneTemplates() {
    return _dishes
        .where((dish) => dish.status == CanonicalDishStatus.active)
        .toList();
  }

  Future<KitchenReport> buildKitchenReport({
    required DateTime start,
    required DateTime end,
  }) async {
    await _tick(180);
    final from = dateOnly(start);
    final to = dateOnly(end).add(const Duration(days: 1));
    final orders = _kitchenOrders.where((order) {
      final created = dateOnly(order.createdAt);
      return order.status == OrderStatus.delivered &&
          !created.isBefore(from) &&
          created.isBefore(to);
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final gross = orders.fold<int>(0, (sum, order) => sum + order.subtotalUzs);
    final commission = (gross * _settings.commissionBps / 10000).round();
    return KitchenReport(
      start: from,
      end: dateOnly(end),
      completedOrders: orders.length,
      grossUzs: gross,
      commissionUzs: commission,
      netUzs: gross - commission,
      orders: orders,
    );
  }

  // -------------------------------------------------------------------- B2B

  Future<OrgSummary> getOrgSummary() async {
    await _tick(80);
    return OrgSummary(
      name: _store.users[6]?.displayName ?? 'Xorazm Logistika MChJ',
      seatsUsed: _employees.where((e) => e.isActive).length,
      seatsTotal: 10,
      budgetPerMemberUzs: 150000,
    );
  }

  Future<List<B2bEmployee>> listEmployees() async {
    await _tick();
    return List.unmodifiable(_employees);
  }

  Future<B2bEmployee> saveEmployee({
    B2bEmployee? existing,
    required String name,
    required String email,
    required int monthlyBudgetUzs,
    required bool isActive,
  }) async {
    await _tick(180);
    if (name.trim().isEmpty ||
        email.trim().isEmpty ||
        !email.contains('@') ||
        monthlyBudgetUzs <= 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Majburiy maydonlarni to\'ldiring.',
        statusCode: 422,
      );
    }
    if (existing != null) {
      final index = _employees.indexWhere((e) => e.id == existing.id);
      final updated = existing.copyWith(
        name: name.trim(),
        email: email.trim().toLowerCase(),
        monthlyBudgetUzs: monthlyBudgetUzs,
        isActive: isActive,
      );
      if (index != -1) _employees[index] = updated;
      return updated;
    }
    final nextId = _employees.fold<int>(
          0,
          (max, e) => e.id > max ? e.id : max,
        ) +
        1;
    final created = B2bEmployee(
      id: nextId,
      name: name.trim(),
      email: email.trim().toLowerCase(),
      monthlyBudgetUzs: monthlyBudgetUzs,
      isActive: isActive,
    );
    _employees.add(created);
    return created;
  }

  Future<void> removeEmployee(int id) async {
    await _tick(140);
    _employees.removeWhere((e) => e.id == id);
  }

  Future<List<BulkSchedule>> listSchedules() async {
    await _tick();
    final list = [..._schedules]
      ..sort((a, b) => b.deliveryDate.compareTo(a.deliveryDate));
    return list;
  }

  Future<BulkSchedule> placeBulkOrder({
    required String kitchenName,
    required MenuItem item,
    required int quantity,
    required DateTime deliveryDate,
    required BulkRecurrence recurrence,
  }) async {
    await _tick(260);
    if (quantity <= 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Miqdorni kiriting.',
        statusCode: 422,
      );
    }
    final nextId = _schedules.fold<int>(
          1000,
          (max, s) {
            final parsed = int.tryParse(s.id.replaceAll('BLK-', '')) ?? 0;
            return parsed > max ? parsed : max;
          },
        ) +
        1;
    final schedule = BulkSchedule(
      id: 'BLK-$nextId',
      kitchenName: kitchenName,
      itemName: item.nameUz,
      quantity: quantity,
      unitPriceUzs: item.priceUzs,
      deliveryDate: dateOnly(deliveryDate),
      recurrence: recurrence,
      status: 'pending',
    );
    _schedules.insert(0, schedule);
    return schedule;
  }

  String buildMonthlyInvoiceCsv(DateTime month) {
    final year = month.year;
    final monthIndex = month.month;
    final rows = _schedules.where((s) {
      return s.status == 'delivered' &&
          s.deliveryDate.year == year &&
          s.deliveryDate.month == monthIndex;
    }).toList()
      ..sort((a, b) => a.deliveryDate.compareTo(b.deliveryDate));
    final buffer = StringBuffer('Sana,Oshxona,Taom,Miqdor,Narx,Jami\n');
    for (final row in rows) {
      buffer.writeln(
        '${formatShortDate(row.deliveryDate)},${row.kitchenName},'
        '${row.itemName},${row.quantity},${row.unitPriceUzs},'
        '${row.totalUzs}',
      );
    }
    return buffer.toString();
  }

  // ------------------------------------------------------------------ Admin

  Future<AdminMetrics> getAdminMetrics() async {
    await _tick();
    const activePremium = 214;
    final subscriptions = activePremium * _settings.premiumPriceUzs;
    const commissionRevenue = 1240000;
    const b2bRevenue = 2100000;
    const consultations = 640000;
    return AdminMetrics(
      registeredUsers: 1240,
      mau: 860,
      activePremium: activePremium,
      subscriptionsRevenueUzs: subscriptions,
      commissionRevenueUzs: commissionRevenue,
      b2bRevenueUzs: b2bRevenue,
      consultationsRevenueUzs: consultations,
      completedOrders: 486,
      gmvUzs: 14820000,
      planAdherencePercent: 68,
      photoCorrectionPercent: 18,
      portionAccuracyPercent: 91,
      subscriptionsCount: activePremium,
      consultationsCount: 96,
      b2bAccounts: 12,
      retention: const [
        RetentionRow(label: 'D7', percent: 62),
        RetentionRow(label: 'D30', percent: 44),
        RetentionRow(label: 'M1', percent: 38),
        RetentionRow(label: 'M2', percent: 31),
        RetentionRow(label: 'M3', percent: 27),
      ],
    );
  }

  Future<AdminSettings> getAdminSettings() async {
    await _tick(80);
    return _settings;
  }

  Future<AdminSettings> updateAdminSettings({
    required int premiumPriceUzs,
    required int commissionBps,
    required bool pilotGateEnabled,
  }) async {
    await _tick(200);
    if (premiumPriceUzs < 10000 || premiumPriceUzs > 500000) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'To\'g\'ri narx kiriting.',
        statusCode: 422,
      );
    }
    if (commissionBps < 0 || commissionBps > 5000) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Komissiya foizini tekshiring.',
        statusCode: 422,
      );
    }
    _settings = _settings.copyWith(
      premiumPriceUzs: premiumPriceUzs,
      commissionBps: commissionBps,
      pilotGateEnabled: pilotGateEnabled,
    );
    _store.pilotInviteOnly = pilotGateEnabled;
    return _settings;
  }

  Future<List<CanonicalDish>> listCanonicalDishes({
    String? query,
    CanonicalDishStatus? status,
  }) async {
    await _tick();
    final q = query?.trim().toLowerCase() ?? '';
    return _dishes.where((dish) {
      if (status != null && dish.status != status) return false;
      if (q.isEmpty) return true;
      final haystack = [
        dish.nameUz,
        dish.aliases.join(' '),
        dish.category,
      ].join(' ').toLowerCase();
      return haystack.contains(q);
    }).toList();
  }

  CanonicalDish? _dishById(int id) {
    for (final dish in _dishes) {
      if (dish.id == id) return dish;
    }
    return null;
  }

  Future<CanonicalDish> saveCanonicalDish({
    CanonicalDish? existing,
    required String nameUz,
    required List<String> aliases,
    required String category,
    required int prepMinutes,
    required double kcalPer100g,
    required double proteinPer100g,
    required double fatPer100g,
    required double carbsPer100g,
    required double fiberPer100g,
    required List<String> allergens,
    required List<String> tags,
    required int priceUzs,
    required String portionUnit,
    required double portionGrams,
    required bool verifiedByDietitian,
  }) async {
    await _tick(220);
    if (nameUz.trim().isEmpty ||
        kcalPer100g <= 0 ||
        proteinPer100g < 0 ||
        fatPer100g < 0 ||
        carbsPer100g < 0 ||
        fiberPer100g < 0 ||
        priceUzs <= 0 ||
        portionUnit.trim().isEmpty ||
        portionGrams <= 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Majburiy maydonlarni to\'ldiring.',
        statusCode: 422,
      );
    }
    if (existing != null) {
      final index = _dishes.indexWhere((d) => d.id == existing.id);
      final updated = existing.copyWith(
        nameUz: nameUz.trim(),
        aliases: aliases,
        category: category,
        prepMinutes: prepMinutes,
        kcalPer100g: kcalPer100g,
        proteinPer100g: proteinPer100g,
        fatPer100g: fatPer100g,
        carbsPer100g: carbsPer100g,
        fiberPer100g: fiberPer100g,
        allergens: allergens,
        tags: tags,
        priceUzs: priceUzs,
        portionUnit: portionUnit.trim(),
        portionGrams: portionGrams,
        verifiedByDietitian: verifiedByDietitian,
        status: verifiedByDietitian && existing.status == CanonicalDishStatus.pending
            ? CanonicalDishStatus.active
            : existing.status,
      );
      if (index != -1) _dishes[index] = updated;
      return updated;
    }
    final nextId = _dishes.fold<int>(0, (max, d) => d.id > max ? d.id : max) + 1;
    final created = CanonicalDish(
      id: nextId,
      nameUz: nameUz.trim(),
      aliases: aliases,
      category: category,
      prepMinutes: prepMinutes,
      kcalPer100g: kcalPer100g,
      proteinPer100g: proteinPer100g,
      fatPer100g: fatPer100g,
      carbsPer100g: carbsPer100g,
      fiberPer100g: fiberPer100g,
      allergens: allergens,
      tags: tags,
      priceUzs: priceUzs,
      portionUnit: portionUnit.trim(),
      portionGrams: portionGrams,
      verifiedByDietitian: verifiedByDietitian,
      status: CanonicalDishStatus.active,
    );
    _dishes.add(created);
    return created;
  }

  Future<CanonicalDish> setCanonicalDishStatus(
    int id,
    CanonicalDishStatus status, {
    bool? verified,
  }) async {
    await _tick(180);
    final index = _dishes.indexWhere((d) => d.id == id);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Taom topilmadi.',
        statusCode: 404,
      );
    }
    final updated = _dishes[index].copyWith(
      status: status,
      verifiedByDietitian: verified ?? _dishes[index].verifiedByDietitian,
    );
    _dishes[index] = updated;
    return updated;
  }

  String exportDishesCsv() {
    final buffer = StringBuffer(
      'nom,sinonimlar,kategoriya,kkal_100g,oqsil_100g,yog_100g,'
      'uglevod_100g,tola_100g,allergenlar,teglar,narx,porsiya_birligi,'
      'porsiya_g,tasdiqlangan\n',
    );
    for (final dish in _dishes) {
      buffer.writeln(
        '"${dish.nameUz}","${dish.aliases.join(';')}",${dish.category},'
        '${dish.kcalPer100g},${dish.proteinPer100g},${dish.fatPer100g},'
        '${dish.carbsPer100g},${dish.fiberPer100g},'
        '"${dish.allergens.join(';')}","${dish.tags.join(';')}",'
        '${dish.priceUzs},${dish.portionUnit},${dish.portionGrams},'
        '${dish.verifiedByDietitian}',
      );
    }
    return buffer.toString();
  }

  String exportDishesJson() {
    final payload = _dishes
        .map(
          (dish) => {
            'id': dish.id,
            'name_uz': dish.nameUz,
            'aliases': dish.aliases,
            'category': dish.category,
            'prep_minutes': dish.prepMinutes,
            'kcal_per_100g': dish.kcalPer100g,
            'protein_per_100g': dish.proteinPer100g,
            'fat_per_100g': dish.fatPer100g,
            'carbs_per_100g': dish.carbsPer100g,
            'fiber_per_100g': dish.fiberPer100g,
            'allergens': dish.allergens,
            'tags': dish.tags,
            'price_uzs': dish.priceUzs,
            'portion_unit': dish.portionUnit,
            'portion_grams': dish.portionGrams,
            'verified_by_dietitian': dish.verifiedByDietitian,
            'status': dish.status.wire,
          },
        )
        .toList();
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<int> importDishes(String raw) async {
    await _tick(240);
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Ma\'lumot bo\'sh.',
        statusCode: 422,
      );
    }
    var added = 0;
    if (trimmed.startsWith('[')) {
      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        for (final entry in decoded.whereType<Map>()) {
          final name = entry['name_uz']?.toString().trim() ?? '';
          final kcal = (entry['kcal_per_100g'] as num?)?.toDouble() ?? 0;
          if (name.isEmpty || kcal <= 0) continue;
          _addImportedDish(
            name: name,
            kcal: kcal,
            protein: (entry['protein_per_100g'] as num?)?.toDouble() ?? 0,
            fat: (entry['fat_per_100g'] as num?)?.toDouble() ?? 0,
            carbs: (entry['carbs_per_100g'] as num?)?.toDouble() ?? 0,
          );
          added++;
        }
      }
    } else {
      final lines = trimmed
          .split(RegExp(r'\r?\n'))
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList();
      for (final line in lines) {
        final parts = line.split(',');
        if (parts.length < 3) continue;
        final name = parts[0].trim();
        final kcal = double.tryParse(parts[2].trim());
        if (name.isEmpty || kcal == null || kcal <= 0) continue;
        _addImportedDish(
          name: name,
          category: parts[1].trim(),
          kcal: kcal,
          protein: parts.length > 3
              ? double.tryParse(parts[3].trim()) ?? 0
              : 0,
          fat: parts.length > 4 ? double.tryParse(parts[4].trim()) ?? 0 : 0,
          carbs:
              parts.length > 5 ? double.tryParse(parts[5].trim()) ?? 0 : 0,
        );
        added++;
      }
    }
    if (added == 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'To\'g\'ri qator topilmadi.',
        statusCode: 422,
      );
    }
    return added;
  }

  void _addImportedDish({
    required String name,
    String category = 'asosiy_taom',
    required double kcal,
    required double protein,
    required double fat,
    required double carbs,
  }) {
    final nextId = _dishes.fold<int>(0, (max, d) => d.id > max ? d.id : max) + 1;
    _dishes.add(
      CanonicalDish(
        id: nextId,
        nameUz: name,
        aliases: const [],
        category: category.isEmpty ? 'asosiy_taom' : category,
        prepMinutes: 20,
        kcalPer100g: kcal,
        proteinPer100g: protein,
        fatPer100g: fat,
        carbsPer100g: carbs,
        fiberPer100g: 0,
        allergens: const [],
        tags: const ['import'],
        priceUzs: 20000,
        portionUnit: 'porsiya',
        portionGrams: 250,
        verifiedByDietitian: false,
        status: CanonicalDishStatus.pending,
      ),
    );
  }

  Future<List<AdminPartner>> listPartners() async {
    await _tick();
    return List.unmodifiable(_partners);
  }

  Future<AdminPartner> updatePartner({
    required int id,
    int? commissionBps,
    PartnerStatus? status,
  }) async {
    await _tick(180);
    final index = _partners.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Hamkor topilmadi.',
        statusCode: 404,
      );
    }
    if (commissionBps != null &&
        (commissionBps < 0 || commissionBps > 5000)) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Komissiyani tekshiring.',
        statusCode: 422,
      );
    }
    final updated = _partners[index].copyWith(
      commissionBps: commissionBps,
      status: status,
    );
    _partners[index] = updated;
    return updated;
  }

  List<MenuItem> listSuspiciousItems() => List.unmodifiable(_suspicious);

  Future<List<DeliveryZone>> listZones() async {
    await _tick(80);
    return List.unmodifiable(_store.deliveryZones);
  }

  Future<DeliveryZone> saveZone({
    DeliveryZone? existing,
    required String name,
    required int feeUzs,
    required bool isActive,
  }) async {
    await _tick(160);
    if (name.trim().isEmpty || feeUzs < 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Majburiy maydonlarni to\'ldiring.',
        statusCode: 422,
      );
    }
    if (existing != null) {
      final index =
          _store.deliveryZones.indexWhere((z) => z.id == existing.id);
      final updated = DeliveryZone(
        id: existing.id,
        city: existing.city,
        name: name.trim(),
        slug: existing.slug,
        deliveryFeeUzs: feeUzs,
        estimatedMinutes: existing.estimatedMinutes,
        isActive: isActive,
      );
      if (index != -1) _store.deliveryZones[index] = updated;
      return updated;
    }
    final nextId = _store.deliveryZones.fold<int>(
          0,
          (max, z) => z.id > max ? z.id : max,
        ) +
        1;
    final slug = name
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final created = DeliveryZone(
      id: nextId,
      city: 'Urganch',
      name: name.trim(),
      slug: slug.isEmpty ? 'zona-$nextId' : slug,
      deliveryFeeUzs: feeUzs,
      estimatedMinutes: 30,
      isActive: isActive,
    );
    _store.deliveryZones.add(created);
    return created;
  }

  Future<void> deleteZone(int id) async {
    await _tick(140);
    _store.deliveryZones.removeWhere((z) => z.id == id);
  }

  Future<List<AdminInvite>> listInvites() async {
    await _tick();
    return List.unmodifiable(_invites);
  }

  Future<AdminInvite> createInvite({
    required String code,
    required int maxUses,
  }) async {
    await _tick(180);
    final normalized = code.trim().toUpperCase();
    if (normalized.length < 4 || maxUses <= 0) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Kod noto\'g\'ri',
        statusCode: 422,
      );
    }
    if (_invites.any((invite) => invite.code == normalized)) {
      throw const ApiException(
        code: 'CONFLICT',
        message: 'Bu kod allaqachon mavjud.',
        statusCode: 409,
      );
    }
    final invite = AdminInvite(
      code: normalized,
      maxUses: maxUses,
      usedCount: 0,
      city: 'Urganch',
      isActive: true,
    );
    _invites.insert(0, invite);
    return invite;
  }

  Future<AdminInvite> setInviteActive(String code, bool active) async {
    await _tick(140);
    final index = _invites.indexWhere((invite) => invite.code == code);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Kod topilmadi.',
        statusCode: 404,
      );
    }
    final updated = _invites[index].copyWith(isActive: active);
    _invites[index] = updated;
    return updated;
  }
}
