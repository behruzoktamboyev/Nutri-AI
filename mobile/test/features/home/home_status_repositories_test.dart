import 'package:flutter_test/flutter_test.dart';

import 'package:nutri_ai/core/mock/mock_store.dart';
import 'package:nutri_ai/core/widgets/profile_avatar_badge.dart';
import 'package:nutri_ai/features/home/data/home_status_repositories.dart';
import 'package:nutri_ai/features/home/models/home_status_models.dart';
import 'package:nutri_ai/features/marketplace/data/marketplace_repository.dart';

void main() {
  group('MarketplaceOrderRepository', () {
    test('maps the seeded active order into the compact Home status', () async {
      final store = MockStore();
      final repository =
          MarketplaceOrderRepository(MockMarketplaceRepository(store));

      final order = await repository.getActiveOrder();

      expect(order, isNotNull);
      expect(order!.stage, HomeOrderStage.preparing);
      expect(order.kitchenName, 'Urganch Osh Markazi');
      expect(order.summary, 'Osh (Palov) +1');
    });
  });

  group('DemoAppointmentRepository', () {
    test('returns a clearly demo upcoming appointment', () async {
      final appointment =
          await DemoAppointmentRepository().getUpcomingAppointment();

      expect(appointment, isNotNull);
      expect(appointment!.doctorName, 'Dr. Dilnoza Karimova');
      expect(appointment.specialty, 'Dietolog');
      expect(appointment.status, AppointmentStatus.confirmed);
      expect(appointment.startsAt.isAfter(DateTime.now()), isTrue);
    });

    test('supports an empty state', () async {
      final appointment = await DemoAppointmentRepository(sampleEnabled: false)
          .getUpcomingAppointment();
      expect(appointment, isNull);
    });
  });

  test('avatar initial is derived consistently from the display name', () {
    expect(ProfileAvatarBadge.initialFor('Sardor Karimov'), 'S');
    expect(ProfileAvatarBadge.initialFor('  bahrom  '), 'B');
    expect(ProfileAvatarBadge.initialFor(''), 'D');
    expect(ProfileAvatarBadge.initialFor(null), 'D');
  });
}
