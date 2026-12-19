import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../models/marketplace_models.dart';

abstract class MarketplaceRepository {
  Future<List<PartnerKitchen>> getKitchens();
  Future<List<MenuItem>> getMenuItems({int? kitchenId});
  Future<List<DeliveryZone>> getDeliveryZones();
  Future<List<FoodOrder>> getOrders();
  Future<FoodOrder> placeOrder({
    required int kitchenId,
    required String kitchenName,
    required List<CartLine> lines,
    required DeliveryZone zone,
    required String address,
    required DeliveryWindow window,
    required PaymentMethod payment,
    String? comment,
  });
  Future<FoodOrder> cancelOrder(String orderId);
  Future<void> sendSupportNote({
    required String orderId,
    required String message,
  });
  Future<void> submitReview({
    required String orderId,
    required int rating,
    required bool portionAccurate,
    String? comment,
  });
}

/// Mock marketplace until MKT-01/ORD-01/PAY-01 are backend-ready.
class MockMarketplaceRepository implements MarketplaceRepository {
  MockMarketplaceRepository(this._store);

  final MockStore _store;

  int get _userId => _store.activeUserId;

  @override
  Future<List<PartnerKitchen>> getKitchens() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return _store.kitchens.where((item) => item.isApproved).toList();
  }

  @override
  Future<List<MenuItem>> getMenuItems({int? kitchenId}) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    return _store.menuItems
        .where((item) =>
            item.isActive && (kitchenId == null || item.kitchenId == kitchenId))
        .toList();
  }

  @override
  Future<List<DeliveryZone>> getDeliveryZones() async {
    return _store.deliveryZones.where((zone) => zone.isActive).toList();
  }

  @override
  Future<List<FoodOrder>> getOrders() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    return List.unmodifiable(_store.orders[_userId] ?? const []);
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
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final order = _store.placeOrder(
      userId: _userId,
      kitchenId: kitchenId,
      kitchenName: kitchenName,
      lines: lines,
      zone: zone,
      address: address,
      window: window,
      payment: payment,
      comment: comment,
    );
    // Decrement remaining daily stock for demo realism.
    for (final line in lines) {
      final index = _store.menuItems.indexWhere((m) => m.id == line.item.id);
      if (index != -1) {
        final item = _store.menuItems[index];
        final remaining =
            (item.remainingStock - line.quantity).clamp(0, item.dailyStockQty);
        _store.menuItems[index] = MenuItem(
          id: item.id,
          kitchenId: item.kitchenId,
          kitchenName: item.kitchenName,
          nameUz: item.nameUz,
          descriptionUz: item.descriptionUz,
          weightG: item.weightG,
          kcal: item.kcal,
          proteinG: item.proteinG,
          fatG: item.fatG,
          carbsG: item.carbsG,
          ingredientsUz: item.ingredientsUz,
          allergens: item.allergens,
          priceUzs: item.priceUzs,
          dailyStockQty: item.dailyStockQty,
          remainingStock: remaining,
          prepMinutes: item.prepMinutes,
          mealSlots: item.mealSlots,
          tags: item.tags,
          isActive: item.isActive,
          imageUrl: item.imageUrl,
        );
      }
    }
    return order;
  }

  @override
  Future<FoodOrder> cancelOrder(String orderId) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final list = _store.orders[_userId] ?? const <FoodOrder>[];
    final index = list.indexWhere((order) => order.id == orderId);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Buyurtma topilmadi.',
        statusCode: 404,
      );
    }
    final order = list[index];
    const cancellable = {
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.preparing,
    };
    if (!cancellable.contains(order.status)) {
      throw const ApiException(
        code: 'INVALID_STATE',
        message: 'Buyurtmani endi bekor qilib bo\'lmaydi.',
        statusCode: 409,
      );
    }
    final updated = order.copyWith(status: OrderStatus.cancelled);
    _store.orders[_userId] = [
      ...list.sublist(0, index),
      updated,
      ...list.sublist(index + 1),
    ];
    return updated;
  }

  final Map<String, List<String>> _supportNotes = {};
  final Map<String, Map<String, dynamic>> _reviews = {};

  @override
  Future<void> sendSupportNote({
    required String orderId,
    required String message,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final trimmed = message.trim();
    if (trimmed.isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Xabar matni bo\'sh bo\'lmasligi kerak.',
        statusCode: 422,
      );
    }
    _supportNotes.putIfAbsent(orderId, () => []).add(trimmed);
  }

  @override
  Future<void> submitReview({
    required String orderId,
    required int rating,
    required bool portionAccurate,
    String? comment,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (_reviews.containsKey(orderId)) {
      throw const ApiException(
        code: 'CONFLICT',
        message: 'Bu buyurtmaga baho allaqachon berilgan.',
        statusCode: 409,
      );
    }
    if (rating < 1 || rating > 5) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Bahoni 1 dan 5 gacha tanlang.',
        statusCode: 422,
      );
    }
    _reviews[orderId] = {
      'rating': rating,
      'portion_accurate': portionAccurate,
      'comment': comment?.trim(),
    };
  }
}
