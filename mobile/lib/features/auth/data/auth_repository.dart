import '../../../core/network/api_exception.dart';
import '../models/auth_models.dart';

abstract class AuthRepository {
  Future<PilotStatus> getPilotStatus();
  Future<List<DemoAccount>> getDemoAccounts();
  Future<OtpRequestResult> requestOtp({String? phoneE164, String? email});
  Future<AuthTokenResponse> verifyOtp({
    String? phoneE164,
    String? email,
    required String code,
    String? fullName,
    String? inviteCode,
  });
  Future<AuthTokenResponse> register({
    String? phoneE164,
    String? email,
    required String password,
    String? fullName,
    String? inviteCode,
  });
  Future<AuthTokenResponse> login({
    String? phoneE164,
    String? email,
    required String password,
  });
  Future<void> logout();
  Future<AppUser> me();
  Future<WaitlistResult> joinWaitlist({
    required String fullName,
    String? phoneE164,
    String? email,
    String city,
  });
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._client);

  final ApiClient _client;

  @override
  Future<PilotStatus> getPilotStatus() async {
    final json = await _client.get(
      '/api/v1/auth/pilot-status',
      authenticated: false,
    );
    return PilotStatus.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<List<DemoAccount>> getDemoAccounts() async {
    final json = await _client.get(
      '/api/v1/auth/demo-accounts',
      authenticated: false,
    );
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(DemoAccount.fromJson)
        .toList();
  }

  @override
  Future<OtpRequestResult> requestOtp({
    String? phoneE164,
    String? email,
  }) async {
    final json = await _client.post(
      '/api/v1/auth/otp/request',
      authenticated: false,
      body: {
        'phone_e164': phoneE164,
        'email': email,
      },
    );
    return OtpRequestResult.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AuthTokenResponse> verifyOtp({
    String? phoneE164,
    String? email,
    required String code,
    String? fullName,
    String? inviteCode,
  }) async {
    final json = await _client.post(
      '/api/v1/auth/otp/verify',
      authenticated: false,
      body: {
        'phone_e164': phoneE164,
        'email': email,
        'code': code,
        'full_name': fullName,
        'invite_code': inviteCode,
      },
    );
    return AuthTokenResponse.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AuthTokenResponse> register({
    String? phoneE164,
    String? email,
    required String password,
    String? fullName,
    String? inviteCode,
  }) async {
    final json = await _client.post(
      '/api/v1/auth/register',
      authenticated: false,
      body: {
        'phone_e164': phoneE164,
        'email': email,
        'password': password,
        'full_name': fullName,
        'invite_code': inviteCode,
      },
    );
    return AuthTokenResponse.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<AuthTokenResponse> login({
    String? phoneE164,
    String? email,
    required String password,
  }) async {
    final json = await _client.post(
      '/api/v1/auth/login',
      authenticated: false,
      body: {
        'phone_e164': phoneE164,
        'email': email,
        'password': password,
      },
    );
    return AuthTokenResponse.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<void> logout() async {
    await _client.post('/api/v1/auth/logout');
  }

  @override
  Future<AppUser> me() async {
    final json = await _client.get('/api/v1/auth/me');
    return AppUser.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<WaitlistResult> joinWaitlist({
    required String fullName,
    String? phoneE164,
    String? email,
    String city = 'Urganch',
  }) async {
    final json = await _client.post(
      '/api/v1/auth/waitlist',
      authenticated: false,
      body: {
        'phone_e164': phoneE164,
        'email': email,
        'full_name': fullName,
        'city': city,
      },
    );
    return WaitlistResult.fromJson(json as Map<String, dynamic>);
  }
}
