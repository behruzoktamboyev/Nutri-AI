import '../../../core/network/api_exception.dart';
import '../models/marketplace_models.dart';
import 'marketplace_repository.dart';

class ApiMarketplaceRepository implements MarketplaceRepository {
  ApiMarketplaceRepository(this._client);

  final ApiClient _client;
  final Map<int, String> _zoneNamesById = {};

  @override
  Future<List<PartnerKitchen>> getKitchens() async {
    final json = await _client.get(
      '/api/v1/marketplace/kitchens',
      authenticated: false,
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(_parseKitchen)
        .toList();
  }

  @override
  Future<List<MenuItem>> getMenuItems({int? kitchenId}) async {
    final json = await _client.get(
      '/api/v1/marketplace/menu-items',
      authenticated: false,
      query: {
        if (kitchenId != null) 'kitchen_id': kitchenId,
      },
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(_parseMenuItem)
        .toList();
  }

  @override
  Future<List<DeliveryZone>> getDeliveryZones() async {
    final json = await _client.get(
      '/api/v1/meta',
      authenticated: false,
    ) as Map<String, dynamic>;
    final rawZones = (json['delivery_zones'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    final zones = rawZones.map((z) {
      final id = (z['id'] as num).toInt();
      final name = z['name'] as String? ?? '';
      _zoneNamesById[id] = name;
      return DeliveryZone(
        id: id,
        city: z['city'] as String? ?? 'Urganch',
        name: name,
        slug: z['slug'] as String? ?? '',
        deliveryFeeUzs: (z['delivery_fee_uzs'] as num?)?.toInt() ?? 0,
        estimatedMinutes: (z['estimated_minutes'] as num?)?.toInt() ?? 35,
        isActive: z['is_active'] as bool? ?? true,
      );
    }).toList();
    return zones;
  }

  @override
  Future<List<FoodOrder>> getOrders() async {
    if (_zoneNamesById.isEmpty) {
      try {
        await getDeliveryZones();
      } catch (_) {}
    }
    final json = await _client.get('/api/v1/orders');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(_parseOrder)
        .toList();
  }

  @override
  Future<FoodOrder> placeOrder({
    required int kitchenId,
    required String kitchenName,
    required List<CartLine> lines,
    required DeliveryZone zone,
    required String address,
    required DeliveryWindow window,
    required PaymentMethod payment,
    String? comment,
  }) async {
    _zoneNamesById[zone.id] = zone.name;
    final mealSlot = lines.isNotEmpty && lines.first.item.mealSlots.isNotEmpty
        ? lines.first.item.mealSlots.first
        : 'tushlik';
    final json = await _client.post(
      '/api/v1/orders/checkout',
      body: {
        'delivery_zone_id': zone.id,
        'delivery_address_uz': address,
        'delivery_slot': window.wire,
        'meal_slot': mealSlot,
        'payment_method': _toBackendPaymentMethod(payment),
        if (comment != null && comment.trim().isNotEmpty)
          'notes': comment.trim(),
        'direct_items': lines
            .map(
              (line) => {
                'menu_item_id': line.item.id,
                'quantity': line.quantity,
              },
            )
            .toList(),
      },
    );
    return _parseOrder(json as Map<String, dynamic>);
  }

  @override
  Future<FoodOrder> cancelOrder(String orderId) async {
    final json = await _client.patch(
      '/api/v1/orders/$orderId/status',
      body: {'status': 'cancelled'},
    );
    return _parseOrder(json as Map<String, dynamic>);
  }

  @override
  Future<void> sendSupportNote({
    required String orderId,
    required String message,
  }) async {
    if (message.trim().isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: "Xabar matni bo'sh bo'lmasligi kerak.",
        statusCode: 422,
      );
    }
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required int rating,
    required bool portionAccurate,
    String? comment,
  }) async {
    await _client.post(
      '/api/v1/orders/$orderId/review',
      body: {
        'rating': rating,
        'portion_accurate': portionAccurate,
        if (comment != null && comment.trim().isNotEmpty)
          'comment_uz': comment.trim(),
      },
    );
  }

  PartnerKitchen _parseKitchen(Map<String, dynamic> json) {
    final prep = (json['avg_prep_minutes'] as num?)?.toInt() ?? 30;
    return PartnerKitchen(
      id: (json['id'] as num).toInt(),
      nameUz: json['name_uz'] as String? ?? 'Oshxona',
      descriptionUz: json['description_uz'] as String? ?? '',
      addressUz: json['address_uz'] as String? ?? 'Urganch',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.8,
      ratingCount: (json['ratings_count'] as num?)?.toInt() ?? 0,
      prepMinutes: prep,
      deliveryMinutesMin: prep,
      deliveryMinutesMax: prep + 15,
      isApproved: (json['approval_status'] as String? ?? 'approved') == 'approved',
    );
  }

  MenuItem _parseMenuItem(Map<String, dynamic> json) {
    final stock = (json['daily_stock_qty'] as num?)?.toInt() ?? 0;
    final slot = json['meal_slot'] as String? ?? 'tushlik';
    return MenuItem(
      id: (json['id'] as num).toInt(),
      kitchenId: (json['kitchen_id'] as num).toInt(),
      kitchenName: json['kitchen_name_uz'] as String? ?? 'Oshxona',
      nameUz: json['title_uz'] as String? ?? 'Taom',
      descriptionUz: json['description_uz'] as String? ?? '',
      weightG: (json['weight_g'] as num?)?.toDouble() ?? 0,
      kcal: (json['kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      ingredientsUz: (json['ingredients_uz'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      allergens: (json['allergens'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      priceUzs: (json['price_uzs'] as num?)?.toInt() ?? 0,
      dailyStockQty: stock,
      remainingStock: stock,
      prepMinutes: 30,
      mealSlots: [slot],
      tags: (json['dietary_tags'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      isActive: json['is_published'] as bool? ?? true,
      imageUrl: json['image_url'] as String?,
    );
  }

  FoodOrder _parseOrder(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List? ?? const [])
        .whereType<Map<String, dynamic>>();
    final items = rawItems
        .map(
          (i) => OrderItemSnapshot(
            nameUz: i['title_uz'] as String? ?? 'Taom',
            weightG: (i['weight_g'] as num?)?.toDouble() ?? 0,
            kcal: (i['kcal'] as num?)?.toDouble() ?? 0,
            proteinG: (i['protein_g'] as num?)?.toDouble() ?? 0,
            fatG: (i['fat_g'] as num?)?.toDouble() ?? 0,
            carbsG: (i['carbs_g'] as num?)?.toDouble() ?? 0,
            priceUzs: (i['unit_price_uzs'] as num?)?.toInt() ?? 0,
            quantity: (i['quantity'] as num?)?.toInt() ?? 1,
          ),
        )
        .toList();

    final zoneId = (json['delivery_zone_id'] as num?)?.toInt() ?? 0;
    final slotWire = json['delivery_slot'] as String? ?? 'asap';
    final window = DeliveryWindow.values.firstWhere(
      (w) => w.wire == slotWire,
      orElse: () => DeliveryWindow.asap,
    );
    final paymentMap = json['payment'] as Map<String, dynamic>?;
    final payWire = paymentMap?['method'] as String? ?? 'payme';

    return FoodOrder(
      id: json['id'].toString(),
      kitchenId: (json['kitchen_id'] as num).toInt(),
      kitchenName: json['kitchen_name_uz'] as String? ?? 'Oshxona',
      status: OrderStatus.fromWire(json['status'] as String?),
      items: items,
      subtotalUzs: (json['subtotal_uzs'] as num?)?.toInt() ?? 0,
      deliveryFeeUzs: (json['delivery_fee_uzs'] as num?)?.toInt() ?? 0,
      totalUzs: (json['total_uzs'] as num?)?.toInt() ?? 0,
      address: json['delivery_address_uz'] as String? ?? '',
      zoneName: _zoneNamesById[zoneId] ?? 'Urganch',
      deliveryWindow: window,
      paymentMethod: _fromBackendPaymentMethod(payWire),
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      mealSlot: json['meal_slot'] as String?,
      comment: json['notes'] as String?,
    );
  }

  String _toBackendPaymentMethod(PaymentMethod method) {
    return switch (method) {
      PaymentMethod.click => 'click',
      PaymentMethod.payme => 'payme',
      PaymentMethod.cash => 'cash_on_delivery',
      PaymentMethod.uzcard || PaymentMethod.humo => 'payme',
    };
  }

  PaymentMethod _fromBackendPaymentMethod(String wire) {
    return switch (wire) {
      'click' => PaymentMethod.click,
      'cash_on_delivery' => PaymentMethod.cash,
      'uzum' => PaymentMethod.uzcard,
      _ => PaymentMethod.payme,
    };
  }
}
