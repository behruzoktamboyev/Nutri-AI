enum OrderStatus {
  pending('pending'),
  confirmed('confirmed'),
  preparing('preparing'),
  ready('ready'),
  outForDelivery('out_for_delivery'),
  delivered('delivered'),
  cancelled('cancelled'),
  rejected('rejected');

  const OrderStatus(this.wire);
  final String wire;

  static OrderStatus fromWire(String? value) {
    return OrderStatus.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => OrderStatus.pending,
    );
  }

  bool get isActive =>
      this != OrderStatus.delivered &&
      this != OrderStatus.cancelled &&
      this != OrderStatus.rejected;
}

enum PaymentMethod {
  click('click'),
  payme('payme'),
  uzcard('uzcard'),
  humo('humo'),
  cash('cash_on_delivery');

  const PaymentMethod(this.wire);
  final String wire;
}

enum DeliveryWindow {
  asap('asap'),
  lunch('lunch'),
  dinner('dinner');

  const DeliveryWindow(this.wire);
  final String wire;
}

class PartnerKitchen {
  const PartnerKitchen({
    required this.id,
    required this.nameUz,
    required this.descriptionUz,
    required this.addressUz,
    required this.rating,
    required this.ratingCount,
    required this.prepMinutes,
    required this.deliveryMinutesMin,
    required this.deliveryMinutesMax,
    required this.isApproved,
  });

  final int id;
  final String nameUz;
  final String descriptionUz;
  final String addressUz;
  final double rating;
  final int ratingCount;
  final int prepMinutes;
  final int deliveryMinutesMin;
  final int deliveryMinutesMax;
  final bool isApproved;
}

class DeliveryZone {
  const DeliveryZone({
    required this.id,
    required this.city,
    required this.name,
    required this.slug,
    required this.deliveryFeeUzs,
    required this.estimatedMinutes,
    required this.isActive,
  });

  final int id;
  final String city;
  final String name;
  final String slug;
  final int deliveryFeeUzs;
  final int estimatedMinutes;
  final bool isActive;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.kitchenId,
    required this.kitchenName,
    required this.nameUz,
    required this.descriptionUz,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.ingredientsUz,
    required this.allergens,
    required this.priceUzs,
    required this.dailyStockQty,
    required this.remainingStock,
    required this.prepMinutes,
    required this.mealSlots,
    required this.tags,
    required this.isActive,
    this.imageUrl,
  });

  final int id;
  final int kitchenId;
  final String kitchenName;
  final String nameUz;
  final String descriptionUz;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final List<String> ingredientsUz;
  final List<String> allergens;
  final int priceUzs;
  final int dailyStockQty;
  final int remainingStock;
  final int prepMinutes;
  final List<String> mealSlots;
  final List<String> tags;
  final bool isActive;
  final String? imageUrl;

  bool get inStock => isActive && remainingStock > 0;

  MenuItem copyWith({
    int? kitchenId,
    String? kitchenName,
    String? nameUz,
    String? descriptionUz,
    double? weightG,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    List<String>? ingredientsUz,
    List<String>? allergens,
    int? priceUzs,
    int? dailyStockQty,
    int? remainingStock,
    int? prepMinutes,
    List<String>? mealSlots,
    List<String>? tags,
    bool? isActive,
    String? imageUrl,
  }) {
    return MenuItem(
      id: id,
      kitchenId: kitchenId ?? this.kitchenId,
      kitchenName: kitchenName ?? this.kitchenName,
      nameUz: nameUz ?? this.nameUz,
      descriptionUz: descriptionUz ?? this.descriptionUz,
      weightG: weightG ?? this.weightG,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      ingredientsUz: ingredientsUz ?? this.ingredientsUz,
      allergens: allergens ?? this.allergens,
      priceUzs: priceUzs ?? this.priceUzs,
      dailyStockQty: dailyStockQty ?? this.dailyStockQty,
      remainingStock: remainingStock ?? this.remainingStock,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      mealSlots: mealSlots ?? this.mealSlots,
      tags: tags ?? this.tags,
      isActive: isActive ?? this.isActive,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

class CartLine {
  const CartLine({
    required this.item,
    required this.quantity,
  });

  final MenuItem item;
  final int quantity;

  int get lineTotalUzs => item.priceUzs * quantity;

  CartLine copyWith({int? quantity}) {
    return CartLine(item: item, quantity: quantity ?? this.quantity);
  }
}

class OrderItemSnapshot {
  const OrderItemSnapshot({
    required this.nameUz,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.priceUzs,
    required this.quantity,
  });

  final String nameUz;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final int priceUzs;
  final int quantity;
}

class FoodOrder {
  const FoodOrder({
    required this.id,
    required this.kitchenId,
    required this.kitchenName,
    required this.status,
    required this.items,
    required this.subtotalUzs,
    required this.deliveryFeeUzs,
    required this.totalUzs,
    required this.address,
    required this.zoneName,
    required this.deliveryWindow,
    required this.paymentMethod,
    required this.createdAt,
    this.mealSlot,
    this.comment,
  });

  final String id;
  final int kitchenId;
  final String kitchenName;
  final OrderStatus status;
  final List<OrderItemSnapshot> items;
  final int subtotalUzs;
  final int deliveryFeeUzs;
  final int totalUzs;
  final String address;
  final String zoneName;
  final DeliveryWindow deliveryWindow;
  final PaymentMethod paymentMethod;
  final DateTime createdAt;
  final String? mealSlot;
  final String? comment;

  FoodOrder copyWith({OrderStatus? status}) {
    return FoodOrder(
      id: id,
      kitchenId: kitchenId,
      kitchenName: kitchenName,
      status: status ?? this.status,
      items: items,
      subtotalUzs: subtotalUzs,
      deliveryFeeUzs: deliveryFeeUzs,
      totalUzs: totalUzs,
      address: address,
      zoneName: zoneName,
      deliveryWindow: deliveryWindow,
      paymentMethod: paymentMethod,
      createdAt: createdAt,
      mealSlot: mealSlot,
      comment: comment,
    );
  }
}
