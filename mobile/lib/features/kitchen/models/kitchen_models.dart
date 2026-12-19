import '../../marketplace/models/marketplace_models.dart';

class KitchenOrder {
  const KitchenOrder({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.items,
    required this.subtotalUzs,
    required this.deliveryFeeUzs,
    required this.totalUzs,
    required this.address,
    required this.zoneName,
    required this.deliveryWindow,
    required this.createdAt,
    required this.customerAllergens,
    this.comment,
    this.rejectReason,
  });

  final String id;
  final String customerName;
  final String customerPhone;
  final OrderStatus status;
  final List<OrderItemSnapshot> items;
  final int subtotalUzs;
  final int deliveryFeeUzs;
  final int totalUzs;
  final String address;
  final String zoneName;
  final DeliveryWindow deliveryWindow;
  final DateTime createdAt;
  final List<String> customerAllergens;
  final String? comment;
  final String? rejectReason;

  KitchenOrder copyWith({
    OrderStatus? status,
    String? rejectReason,
  }) {
    return KitchenOrder(
      id: id,
      customerName: customerName,
      customerPhone: customerPhone,
      status: status ?? this.status,
      items: items,
      subtotalUzs: subtotalUzs,
      deliveryFeeUzs: deliveryFeeUzs,
      totalUzs: totalUzs,
      address: address,
      zoneName: zoneName,
      deliveryWindow: deliveryWindow,
      createdAt: createdAt,
      customerAllergens: customerAllergens,
      comment: comment,
      rejectReason: rejectReason ?? this.rejectReason,
    );
  }
}

class KitchenReport {
  const KitchenReport({
    required this.start,
    required this.end,
    required this.completedOrders,
    required this.grossUzs,
    required this.commissionUzs,
    required this.netUzs,
    required this.orders,
  });

  final DateTime start;
  final DateTime end;
  final int completedOrders;
  final int grossUzs;
  final int commissionUzs;
  final int netUzs;
  final List<KitchenOrder> orders;
}
