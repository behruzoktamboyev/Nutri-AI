import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutri_ai/app/app.dart';
import 'package:nutri_ai/app/app_config.dart';
import 'package:nutri_ai/app/app_dependencies.dart';
import 'package:nutri_ai/app/app_scope.dart';
import 'package:nutri_ai/app/session_controller.dart';
import 'package:nutri_ai/core/mock/mock_store.dart';
import 'package:nutri_ai/core/network/api_exception.dart';
import 'package:nutri_ai/core/scaling/app_scale_controller.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/core/utils/error_text.dart';
import 'package:nutri_ai/features/auth/data/auth_repository.dart';
import 'package:nutri_ai/features/auth/data/mock_auth_repository.dart';
import 'package:nutri_ai/features/auth/models/auth_models.dart';
import 'package:nutri_ai/features/auth/presentation/login_screen.dart';
import 'package:nutri_ai/features/chat/data/chat_repository.dart';
import 'package:nutri_ai/features/diary/data/diary_repository.dart';
import 'package:nutri_ai/features/diet_tables/data/kundalik_repository.dart';
import 'package:nutri_ai/features/dishes/data/mock_dish_repository.dart';
import 'package:nutri_ai/features/home/data/home_status_repositories.dart';
import 'package:nutri_ai/features/home/presentation/home_screen.dart';
import 'package:nutri_ai/features/marketplace/data/marketplace_repository.dart';
import 'package:nutri_ai/features/marketplace/presentation/cart_controller.dart';
import 'package:nutri_ai/features/plan/data/plan_repository.dart';
import 'package:nutri_ai/features/profile/data/dietitian_repository.dart';
import 'package:nutri_ai/features/profile/data/mock_profile_repository.dart';
import 'package:nutri_ai/features/profile/data/profile_repository.dart';
import 'package:nutri_ai/features/profile/data/subscription_repository.dart';
import 'package:nutri_ai/features/profile/models/profile_models.dart';
import 'package:nutri_ai/features/profile/presentation/onboarding_screen.dart';
import 'package:nutri_ai/l10n/generated/app_localizations.dart';
import 'package:nutri_ai/l10n/generated/app_localizations_uz.dart';

class _AuthDepsBundle {
  _AuthDepsBundle({
    required this.deps,
    required this.store,
    required this.tokenStorage,
  });

  final AppDependencies deps;
  final MockStore store;
  final TokenStorage tokenStorage;
}

_AuthDepsBundle _buildDeps({
  AuthRepository Function(MockStore, TokenStorage)? authBuilder,
  ProfileRepository Function(MockStore, int Function(), TokenStorage)?
      profileBuilder,
}) {
  final prefs = InMemoryAppPreferencesStorage();
  final token = InMemoryTokenStorage();
  final store = MockStore();
  final client = ApiClient(
    baseUrl: 'http://127.0.0.1:9',
    tokenProvider: token.readToken,
  );
  final marketplace = MockMarketplaceRepository(store);
  final deps = AppDependencies(
    config: const AppConfig(
      useMockApi: true,
      apiBaseUrl: 'http://127.0.0.1:9',
      appClientKey: '',
      premiumPriceUzs: 39000,
    ),
    tokenStorage: token,
    preferencesStorage: prefs,
    apiClient: client,
    store: store,
    authRepository:
        authBuilder?.call(store, token) ?? MockAuthRepository(store, token),
    profileRepository: profileBuilder?.call(
          store,
          () => store.activeUserId,
          token,
        ) ??
        MockProfileRepository(store, () => store.activeUserId),
    dishRepository: MockDishRepository(store),
    diaryRepository: MockDiaryRepository(store),
    planRepository: MockPlanRepository(store),
    marketplaceRepository: marketplace,
    orderRepository: MarketplaceOrderRepository(marketplace),
    appointmentRepository: DemoAppointmentRepository(),
    dietitianRepository: MockDietitianRepository(store),
    subscriptionRepository: MockSubscriptionRepository(),
    chatRepository: MockChatRepository(store),
    kundalikRepository: MockKundalikRepository(),
  );
  return _AuthDepsBundle(deps: deps, store: store, tokenStorage: token);
}

class _ThrowingLoginAuthRepository extends MockAuthRepository {
  _ThrowingLoginAuthRepository(
    MockStore store,
    TokenStorage tokenStorage,
    this.error,
  ) : super(store, tokenStorage);

  final Object error;

  @override
  Future<AuthTokenResponse> login({
    String? phoneE164,
    String? email,
    required String password,
  }) async {
    throw error;
  }
}

class _TokenCheckingProfileRepository extends MockProfileRepository {
  _TokenCheckingProfileRepository(
    MockStore store,
    int Function() currentUserId,
    this.tokenStorage,
  ) : super(store, currentUserId);

  final TokenStorage tokenStorage;
  bool sawToken = false;

  @override
  Future<UserProfile?> getProfile() async {
    final token = await tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      throw StateError('Profile requested before token was persisted');
    }
    sawToken = true;
    return super.getProfile();
  }
}

Widget _host({
  required AppDependencies deps,
  required SessionController session,
  required AppScaleController scale,
  required CartController cart,
}) {
  return AppScope(
    dependencies: deps,
    session: session,
    cart: cart,
    scale: scale,
    child: MaterialApp(
      theme: AppTheme.light(),
      locale: const Locale('uz'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const AuthGate(),
    ),
  );
}

void _seedCompletedProfile(MockStore store, int userId) {
  final profile = store.buildProfileForRequest(
    userId,
    const ProfileUpsertRequest(
      age: 30,
      gender: Gender.male,
      heightCm: 175,
      currentWeightKg: 75,
      targetWeightKg: 70,
      activityLevel: ActivityLevel.moderate,
      goal: NutritionGoal.maintain,
    ),
  );
  store.profiles[userId] = profile;
}

Future<void> _pushLogin(WidgetTester tester) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator));
  navigator.push(
    MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _submitLogin(
  WidgetTester tester,
  String identifier,
  String password,
) async {
  await tester.enterText(find.byType(TextFormField).at(0), identifier);
  await tester.enterText(find.byType(TextFormField).at(1), password);
  await tester.tap(find.byType(FilledButton).first);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  testWidgets(
    'Register then Login with normalized credentials navigates to Bosh',
    (tester) async {
      final bundle = _buildDeps();
      bundle.store.pilotInviteOnly = false;
      final session = SessionController(bundle.deps);
      await tester.runAsync(() async {
        await session.initialize();
        await session.register(
          email: ' New.User@Example.com ',
          password: 'secret123',
          fullName: 'New User',
        );
        final userId = session.user!.id;
        _seedCompletedProfile(bundle.store, userId);
        await session.logout();
      });
      expect(session.status, SessionStatus.unauthenticated);

      final scale = AppScaleController(bundle.deps.preferencesStorage);
      final cart = CartController();
      addTearDown(() {
        scale.dispose();
        cart.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        _host(
          deps: bundle.deps,
          session: session,
          scale: scale,
          cart: cart,
        ),
      );
      await tester.pump();
      await _pushLogin(tester);

      await _submitLogin(
        tester,
        '  NEW.USER@example.com  ',
        'secret123',
      );

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(session.status, SessionStatus.authenticated);
    },
  );

  testWidgets(
    'fresh account without profile routes to onboarding instead of sticking on Login',
    (tester) async {
      final bundle = _buildDeps();
      bundle.store.pilotInviteOnly = false;
      final session = SessionController(bundle.deps);
      await tester.runAsync(() async {
        await session.initialize();
        await session.register(
          email: 'fresh@example.com',
          password: 'secret123',
          fullName: 'Fresh User',
        );
        await session.logout();
      });
      final scale = AppScaleController(bundle.deps.preferencesStorage);
      final cart = CartController();
      addTearDown(() {
        scale.dispose();
        cart.dispose();
        session.dispose();
      });

      await tester.pumpWidget(
        _host(
          deps: bundle.deps,
          session: session,
          scale: scale,
          cart: cart,
        ),
      );
      await tester.pump();
      await _pushLogin(tester);
      await _submitLogin(tester, 'fresh@example.com', 'secret123');

      expect(find.byType(LoginScreen), findsNothing);
      expect(find.byType(OnboardingScreen), findsOneWidget);
      expect(session.status, SessionStatus.needsProfile);
    },
  );

  for (final failure in <String, Object>{
    '401': const ApiException(
      code: 'UNAUTHORIZED',
      message: 'Bad credentials',
      statusCode: 401,
    ),
    'timeout': const ApiException(
      code: 'NETWORK_TIMEOUT',
      message: 'timeout',
      isNetwork: true,
    ),
    'malformed JSON': TypeError(),
  }.entries) {
    testWidgets(
      'login ${failure.key} resets loading and shows a visible Uzbek error',
      (tester) async {
        final bundle = _buildDeps(
          authBuilder: (store, token) => _ThrowingLoginAuthRepository(
            store,
            token,
            failure.value,
          ),
        );
        final session = SessionController(bundle.deps);
        await session.initialize();
        final scale = AppScaleController(bundle.deps.preferencesStorage);
        final cart = CartController();
        addTearDown(() {
          scale.dispose();
          cart.dispose();
          session.dispose();
        });

        await tester.pumpWidget(
          _host(
            deps: bundle.deps,
            session: session,
            scale: scale,
            cart: cart,
          ),
        );
        await tester.pump();
        await _pushLogin(tester);
        await _submitLogin(tester, 'user@example.com', 'wrongpass');

        expect(find.byType(LoginScreen), findsOneWidget);
        final button = tester.widget<FilledButton>(
          find.byType(FilledButton).first,
        );
        expect(button.onPressed, isNotNull);
        final l10n = AppLocalizationsUz();
        final expected = switch (failure.key) {
          '401' => l10n.invalidCredentials,
          'timeout' => l10n.loginTimeout,
          _ => l10n.loginParseError,
        };
        expect(find.text(expected), findsOneWidget);
      },
    );
  }

  test('token is persisted and readable before profile follow-up', () async {
    late _TokenCheckingProfileRepository checker;
    final bundle = _buildDeps(
      profileBuilder: (store, currentUserId, tokenStorage) {
        checker = _TokenCheckingProfileRepository(
          store,
          currentUserId,
          tokenStorage,
        );
        return checker;
      },
    );
    final userId = bundle.store.activeUserId;
    _seedCompletedProfile(bundle.store, userId);

    final session = SessionController(bundle.deps);
    await session.loginWithPassword(
      identifier: 'free@nutriai.uz',
      password: 'NutriDemo123!',
    );

    expect(checker.sawToken, isTrue);
    final stored = await bundle.tokenStorage.readToken();
    expect(stored, isNotNull);
    expect(stored, isNotEmpty);
    expect(session.status, SessionStatus.authenticated);
    session.dispose();
  });

  test('error mapping covers server status and inactive account', () {
    final l10n = AppLocalizationsUz();
    expect(
      apiErrorMessageWithL10n(
        l10n,
        const ApiException(code: 'ERROR', message: 'x', statusCode: 503),
        unauthorizedAsInvalidCredentials: true,
      ),
      l10n.loginServerError('503'),
    );
    expect(
      apiErrorMessageWithL10n(
        l10n,
        const ApiException(
            code: 'FORBIDDEN_ROLE', message: 'x', statusCode: 403),
        unauthorizedAsInvalidCredentials: true,
      ),
      l10n.loginAccountInactive,
    );
  });
}
