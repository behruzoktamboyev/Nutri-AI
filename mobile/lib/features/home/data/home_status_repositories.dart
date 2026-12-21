import '../../marketplace/data/marketplace_repository.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../models/home_status_models.dart';

abstract class OrderRepository {
  Future<ActiveOrderStatus?> getActiveOrder();
}

abstract class AppointmentRepository {
  Future<UpcomingAppointment?> getUpcomingAppointment();
}

/// Adapts the existing marketplace order API/mock repository to the compact
/// Home status model without duplicating network calls.
class MarketplaceOrderRepository implements OrderRepository {
  MarketplaceOrderRepository(this._marketplace);

  final MarketplaceRepository _marketplace;

  @override
  Future<ActiveOrderStatus?> getActiveOrder() async {
    final orders = await _marketplace.getOrders();
    if (orders.isEmpty) return null;

    FoodOrder? selected;
    for (final order in orders) {
      if (order.status.isActive) {
        selected = order;
        break;
      }
    }
    selected ??= orders.cast<FoodOrder?>().firstWhere(
          (order) => order?.status == OrderStatus.delivered,
          orElse: () => null,
        );
    if (selected == null) return null;

    final firstItem =
        selected.items.isEmpty ? null : selected.items.first.nameUz;
    final extraCount =
        selected.items.length > 1 ? selected.items.length - 1 : 0;
    final summary = firstItem == null
        ? selected.kitchenName
        : extraCount > 0
            ? '$firstItem +$extraCount'
            : firstItem;

    final stage = switch (selected.status) {
      OrderStatus.preparing || OrderStatus.ready => HomeOrderStage.preparing,
      OrderStatus.outForDelivery => HomeOrderStage.onTheWay,
      OrderStatus.delivered => HomeOrderStage.delivered,
      OrderStatus.pending || OrderStatus.confirmed => HomeOrderStage.preparing,
      OrderStatus.cancelled || OrderStatus.rejected => HomeOrderStage.delivered,
    };

    return ActiveOrderStatus(
      id: selected.id,
      orderNumber: selected.id,
      kitchenName: selected.kitchenName,
      summary: summary,
      stage: stage,
      deliveryWindow: selected.deliveryWindow,
      createdAt: selected.createdAt,
    );
  }
}

/// Local demo implementation until a real appointment endpoint exists.
///
/// Contract expected from the backend:
/// `GET /api/v1/appointments?status=upcoming` ->
/// `{ "items": [{ "id", "doctor_id", "doctor_name", "specialty",
///   "starts_at", "ends_at", "mode": "online|clinic",
///   "clinic_address", "status": "confirmed|pending" }] }`
class DemoAppointmentRepository implements AppointmentRepository {
  DemoAppointmentRepository({this.sampleEnabled = true});

  final bool sampleEnabled;

  @override
  Future<UpcomingAppointment?> getUpcomingAppointment() async {
    if (!sampleEnabled) return null;
    final now = DateTime.now();
    final startsAt = DateTime(
      now.year,
      now.month,
      now.day + 1,
      14,
      30,
    );
    return UpcomingAppointment(
      id: 'demo-apt-1',
      doctorName: 'Dr. Dilnoza Karimova',
      specialty: 'Dietolog',
      startsAt: startsAt,
      mode: AppointmentMode.online,
      status: AppointmentStatus.confirmed,
    );
  }
}
