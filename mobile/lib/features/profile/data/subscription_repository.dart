import '../../../core/network/api_exception.dart';

abstract class SubscriptionRepository {
  Future<void> upgradeToPremium({String paymentMethod = 'payme', String? promoCode});
  Future<void> cancelPremium({bool immediate = true});
}

class ApiSubscriptionRepository implements SubscriptionRepository {
  ApiSubscriptionRepository(this._client);

  final ApiClient _client;

  @override
  Future<void> upgradeToPremium({
    String paymentMethod = 'payme',
    String? promoCode,
  }) async {
    await _client.post(
      '/api/v1/subscriptions/upgrade',
      body: {
        'payment_method': paymentMethod,
        if (promoCode != null && promoCode.trim().isNotEmpty)
          'promo_code': promoCode.trim(),
      },
    );
  }

  @override
  Future<void> cancelPremium({bool immediate = true}) async {
    await _client.post(
      '/api/v1/subscriptions/cancel',
      body: {'immediate': immediate},
    );
  }
}

class MockSubscriptionRepository implements SubscriptionRepository {
  @override
  Future<void> upgradeToPremium({
    String paymentMethod = 'payme',
    String? promoCode,
  }) async {}

  @override
  Future<void> cancelPremium({bool immediate = true}) async {}
}
