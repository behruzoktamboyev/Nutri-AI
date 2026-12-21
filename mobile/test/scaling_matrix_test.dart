import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nutri_ai/app/app_config.dart';
import 'package:nutri_ai/app/app_dependencies.dart';
import 'package:nutri_ai/app/app_scope.dart';
import 'package:nutri_ai/app/b2c_shell.dart';
import 'package:nutri_ai/app/session_controller.dart';
import 'package:nutri_ai/core/mock/mock_store.dart';
import 'package:nutri_ai/core/network/api_exception.dart';
import 'package:nutri_ai/core/scaling/app_scale_controller.dart';
import 'package:nutri_ai/core/scaling/app_scale_math.dart';
import 'package:nutri_ai/core/scaling/app_scale_settings.dart';
import 'package:nutri_ai/core/scaling/app_scale_tokens.dart';
import 'package:nutri_ai/core/storage/token_storage.dart';
import 'package:nutri_ai/core/theme/app_theme.dart';
import 'package:nutri_ai/features/auth/data/mock_auth_repository.dart';
import 'package:nutri_ai/features/chat/data/chat_repository.dart';
import 'package:nutri_ai/features/diary/data/diary_repository.dart';
import 'package:nutri_ai/features/diet_tables/data/kundalik_repository.dart';
import 'package:nutri_ai/features/dishes/data/mock_dish_repository.dart';
import 'package:nutri_ai/features/home/data/home_status_repositories.dart';
import 'package:nutri_ai/features/home/presentation/home_screen.dart';
import 'package:nutri_ai/features/ingredients/presentation/ingredients_page.dart';
import 'package:nutri_ai/features/marketplace/data/marketplace_repository.dart';
import 'package:nutri_ai/features/marketplace/presentation/cart_controller.dart';
import 'package:nutri_ai/features/plan/data/plan_repository.dart';
import 'package:nutri_ai/features/plan/presentation/plan_screen.dart';
import 'package:nutri_ai/features/profile/data/dietitian_repository.dart';
import 'package:nutri_ai/features/profile/data/mock_profile_repository.dart';
import 'package:nutri_ai/features/profile/data/subscription_repository.dart';
import 'package:nutri_ai/features/profile/presentation/appearance_scale_screen.dart';
import 'package:nutri_ai/features/diary/presentation/diary_screen.dart';
import 'package:nutri_ai/l10n/generated/app_localizations.dart';

class _Harness {
  _Harness(this.deps, this.session, this.scale, this.cart);

  final AppDependencies deps;
  final SessionController session;
  final AppScaleController scale;
  final CartController cart;

  void dispose() {
    scale.dispose();
    cart.dispose();
    session.dispose();
  }
}

AppDependencies _buildDependencies() {
  final prefs = InMemoryAppPreferencesStorage();
  final token = InMemoryTokenStorage();
  final store = MockStore();
  final client = ApiClient(
    baseUrl: 'http://127.0.0.1:9',
    tokenProvider: () async => null,
  );
  final marketplace = MockMarketplaceRepository(store);
  return AppDependencies(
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
    authRepository: MockAuthRepository(store, token),
    profileRepository: MockProfileRepository(store, () => store.activeUserId),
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
}

_Harness _createHarness(AppScaleSettings settings) {
  final deps = _buildDependencies();
  final session = SessionController(deps);
  final scale = AppScaleController(
    deps.preferencesStorage,
    initialSettings: settings,
  );
  return _Harness(deps, session, scale, CartController());
}

Future<void> _pumpScaled(
  WidgetTester tester, {
  required Size viewport,
  required _Harness harness,
  required double systemScale,
  required Widget screen,
}) async {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = systemScale;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    AppScope(
      dependencies: harness.deps,
      session: harness.session,
      cart: harness.cart,
      scale: harness.scale,
      child: AnimatedBuilder(
        animation: harness.scale,
        builder: (context, _) {
          final light = AppTheme.light().copyWith(
            extensions: [
              ...AppTheme.light().extensions.values,
              AppScaleTokens.fallback,
            ],
          );
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: light,
            locale: const Locale('uz'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final values = AppScaleMath.resolve(
                settings: harness.scale.settings,
                size: media.size,
                systemTextScaler: media.textScaler,
              );
              final tokens = AppScaleTokens(
                uiScale: values.effectiveUiScale,
                fontScale: values.effectiveFontScale,
                deviceScale: values.deviceScale,
              );
              final theme = Theme.of(context);
              return Theme(
                data: theme.copyWith(
                  extensions: [
                    ...theme.extensions.values
                        .where((e) => e is! AppScaleTokens),
                    tokens,
                  ],
                ),
                child: MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(values.effectiveFontScale),
                  ),
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: screen,
          );
        },
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 500));
}

class _Preset {
  const _Preset(this.name, this.font, this.ui, this.system);
  final String name;
  final double font;
  final double ui;
  final double system;

  AppScaleSettings get settings => AppScaleSettings.sanitized(
        fontScale: font,
        uiScale: ui,
        followSystemFont: true,
      );
}

const _viewports = <String, Size>{
  'compact-360': Size(360, 780),
  'phone-393': Size(393, 873),
  'tall-412': Size(412, 915),
  'tablet-600': Size(600, 960),
};

const _presets = <_Preset>[
  _Preset('ultra-compact', 0.85, 0.85, 1.0),
  _Preset('baseline', 1.0, 1.0, 1.0),
  _Preset('large-text', 1.30, 1.0, 1.0),
  _Preset('max', 1.35, 1.20, 1.0),
  _Preset('extreme', 1.30, 1.15, 1.35),
];

void main() {
  for (final viewportEntry in _viewports.entries) {
    for (final preset in _presets) {
      testWidgets(
        'scaling matrix ${viewportEntry.key} / ${preset.name}',
        (tester) async {
          final screens = <String, Widget Function()>{
            'home': () => HomeScreen(
                  onOpenProfile: () {},
                  onOpenDiary: () {},
                ),
            'kundalik': () => const DiaryScreen(),
            'taomnoma': () => const PlanScreen(),
            'masalliqlar': () => const IngredientsPage(),
            'appearance': () => const AppearanceScaleScreen(),
            'shell': () => const B2cShell(),
          };
          for (final entry in screens.entries) {
            final harness = _createHarness(preset.settings);
            await _pumpScaled(
              tester,
              viewport: viewportEntry.value,
              harness: harness,
              systemScale: preset.system,
              screen: entry.value(),
            );
            final exception = tester.takeException();
            expect(
              exception,
              isNull,
              reason:
                  '${entry.key} overflowed at ${viewportEntry.key} / ${preset.name}: $exception',
            );
            harness.dispose();
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump(const Duration(milliseconds: 50));
          }
        },
      );
    }
  }

  test('settings sanitize and clamps sustain extreme system scale', () {
    final bad = AppScaleSettings.sanitized(
      fontScale: 'corrupt',
      uiScale: 99,
      followSystemFont: null,
    );
    expect(bad.fontScale, 1.0);
    expect(bad.uiScale, 1.20);
    expect(bad.followSystemFont, isTrue);

    final values = AppScaleMath.resolve(
      settings: const AppScaleSettings(
        fontScale: 1.30,
        uiScale: 1.15,
        followSystemFont: true,
      ),
      size: const Size(360, 780),
      systemTextScaler: const TextScaler.linear(1.35),
    );
    expect(values.effectiveFontScale, lessThanOrEqualTo(1.40));
    expect(values.effectiveUiScale, lessThanOrEqualTo(1.25));
  });

  test('persistence debounces and restores clamped values', () async {
    final prefs = InMemoryAppPreferencesStorage();
    final controller = AppScaleController(prefs);
    controller.setFontScale(1.25);
    controller.setUiScale(1.10);
    controller.setFollowSystemFont(false);
    await Future<void>.delayed(const Duration(milliseconds: 260));
    await controller.flush();
    controller.dispose();

    final restored = AppScaleController(prefs);
    expect(restored.settings.fontScale, 1.25);
    expect(restored.settings.uiScale, 1.10);
    expect(restored.settings.followSystemFont, isFalse);
    restored.dispose();

    await prefs.writeScaleFont(9.0);
    await prefs.writeScaleUi(-3.0);
    final clamped = AppScaleController(prefs);
    expect(clamped.settings.fontScale, 1.35);
    expect(clamped.settings.uiScale, 0.85);
    clamped.dispose();
  });

  testWidgets('sticky Masalliqlar bar stays below grid and tap targets >= 48',
      (tester) async {
    final harness = _createHarness(
      const AppScaleSettings(fontScale: 0.85, uiScale: 0.85),
    );
    await _pumpScaled(
      tester,
      viewport: const Size(360, 780),
      harness: harness,
      systemScale: 1.0,
      screen: const IngredientsPage(),
    );

    await tester.tap(
      find.byKey(const ValueKey('ingredient-mol-goshti-yogsiz')),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final gridRect = tester.getRect(find.byType(GridView));
    final barButton = find.byType(FilledButton);
    expect(barButton, findsOneWidget);
    final barRect = tester.getRect(barButton);
    expect(gridRect.bottom, lessThanOrEqualTo(barRect.top + 0.5));
    expect(barRect.height, greaterThanOrEqualTo(48.0));

    final context = tester.element(find.byType(IngredientsPage));
    final sc = context.sc;
    expect(sc.tap(24), greaterThanOrEqualTo(48.0));
    expect(tester.takeException(), isNull);
    harness.dispose();
  });
}
