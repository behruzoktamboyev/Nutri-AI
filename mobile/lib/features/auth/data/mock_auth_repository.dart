import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/auth_models.dart';
import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._store, this._tokenStorage);

  final MockStore _store;
  final TokenStorage _tokenStorage;

  @override
  Future<PilotStatus> getPilotStatus() async {
    return PilotStatus(
      pilotInviteOnly: _store.pilotInviteOnly,
      defaultCity: 'Urganch',
    );
  }

  @override
  Future<List<DemoAccount>> getDemoAccounts() async {
    return _store.users.values
        .where(
          (user) =>
              user.isActive &&
              (user.email?.toLowerCase().endsWith('@nutriai.uz') ?? false),
        )
        .map(
          (user) => DemoAccount(
            email: user.email,
            phoneE164: user.phoneE164,
            fullName: user.fullName,
            role: user.role,
            subscriptionTier: user.subscriptionTier,
            password: MockStore.demoPassword,
          ),
        )
        .toList();
  }

  @override
  Future<OtpRequestResult> requestOtp({
    String? phoneE164,
    String? email,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _store.requestOtp(phoneE164: phoneE164, email: email);
  }

  @override
  Future<AuthTokenResponse> verifyOtp({
    String? phoneE164,
    String? email,
    required String code,
    String? fullName,
    String? inviteCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final session = _store.verifyOtp(
      phoneE164: phoneE164,
      email: email,
      code: code,
      fullName: fullName,
      inviteCode: inviteCode,
    );
    await _tokenStorage.writeToken(session.accessToken);
    return session;
  }

  @override
  Future<AuthTokenResponse> register({
    String? phoneE164,
    String? email,
    required String password,
    String? fullName,
    String? inviteCode,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final user = _store.register(
      phoneE164: phoneE164,
      email: email,
      password: password,
      fullName: fullName,
      inviteCode: inviteCode,
    );
    final session = AuthTokenResponse(
      accessToken: 'mock-token-${user.id}',
      tokenType: 'bearer',
      expiresAt: DateTime.now().add(const Duration(days: 30)),
      isNewUser: true,
      user: user,
    );
    await _tokenStorage.writeToken(session.accessToken);
    return session;
  }

  @override
  Future<AuthTokenResponse> login({
    String? phoneE164,
    String? email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    final session = _store.login(
      phoneE164: phoneE164,
      email: email,
      password: password,
    );
    await _tokenStorage.writeToken(session.accessToken);
    return session;
  }

  @override
  Future<void> logout() async {
    await _tokenStorage.clearToken();
  }

  @override
  Future<AppUser> me() async {
    final token = await _tokenStorage.readToken();
    final user = _store.findUserByToken(token);
    if (user == null) {
      throw const ApiException(
        code: 'UNAUTHORIZED',
        message: 'Sessiya topilmadi.',
        statusCode: 401,
      );
    }
    return user;
  }

  @override
  Future<WaitlistResult> joinWaitlist({
    required String fullName,
    String? phoneE164,
    String? email,
    String city = 'Urganch',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _store.joinWaitlist(
      fullName: fullName,
      phoneE164: phoneE164,
      email: email,
      city: city,
    );
  }
}
