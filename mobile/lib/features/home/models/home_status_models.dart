import '../../marketplace/models/marketplace_models.dart';

enum HomeOrderStage {
  preparing,
  onTheWay,
  delivered,
}

/// Compact order view-model rendered by the Home status card.
class ActiveOrderStatus {
  const ActiveOrderStatus({
    required this.id,
    required this.orderNumber,
    required this.kitchenName,
    required this.summary,
    required this.stage,
    required this.deliveryWindow,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final String kitchenName;
  final String summary;
  final HomeOrderStage stage;
  final DeliveryWindow deliveryWindow;
  final DateTime createdAt;
}

enum AppointmentMode {
  online,
  clinic,
}

enum AppointmentStatus {
  confirmed,
  pending,
}

/// Upcoming doctor appointment rendered by the Home status card.
class UpcomingAppointment {
  const UpcomingAppointment({
    required this.id,
    required this.doctorName,
    required this.specialty,
    required this.startsAt,
    required this.mode,
    required this.status,
    this.clinicAddress,
  });

  final String id;
  final String doctorName;
  final String specialty;
  final DateTime startsAt;
  final AppointmentMode mode;
  final AppointmentStatus status;
  final String? clinicAddress;
}
