import 'package:shared_preferences/shared_preferences.dart';

import '../core/mock/mock_store.dart';
import '../core/mock/portal_mock_backend.dart';
import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/mock_auth_repository.dart';
import '../features/diary/data/diary_repository.dart';
import '../features/dishes/data/dish_repository.dart';
import '../features/dishes/data/mock_dish_repository.dart';
import '../features/marketplace/data/marketplace_repository.dart';
import '../features/photo/data/photo_repository.dart';
import '../features/plan/data/plan_repository.dart';
import '../features/profile/data/dietitian_repository.dart';
import '../features/profile/data/mock_profile_repository.dart';
import '../features/profile/data/profile_repository.dart';
import 'app_config.dart';

class AppDependencies {
  AppDependencies({
    required this.config,
    required this.tokenStorage,
    required this.apiClient,
    required this.store,
    required this.authRepository,
    required this.profileRepository,
    required this.dishRepository,
    required this.diaryRepository,
    required this.planRepository,
    required this.photoRepository,
    required this.marketplaceRepository,
    required this.dietitianRepository,
    required this.portalBackend,
  });

  static Future<AppDependencies> create() async {
    final config = AppConfig.fromEnvironment();
    final prefs = await SharedPreferences.getInstance();
    final tokenStorage = SharedPrefsTokenStorage(prefs);
    final store = MockStore();
    final portalBackend = PortalMockBackend(store);
    final apiClient = ApiClient(
      baseUrl: config.apiBaseUrl,
      tokenProvider: tokenStorage.readToken,
    );

    final useRealApi = !config.useMockApi;

    final authRepository = useRealApi && FeatureFlags.auth01Ready
        ? ApiAuthRepository(apiClient)
        : MockAuthRepository(store, tokenStorage);

    final profileRepository = useRealApi && FeatureFlags.prof01Ready
        ? ApiProfileRepository(apiClient)
        : MockProfileRepository(store, () => store.activeUserId);

    final dishRepository = useRealApi && FeatureFlags.dish01Ready
        ? ApiDishRepository(apiClient)
        : MockDishRepository(store);

    return AppDependencies(
      config: config,
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      store: store,
      authRepository: authRepository,
      profileRepository: profileRepository,
      dishRepository: dishRepository,
      // LOG-01 / PLAN-01 / PHOTO-01 / MKT-01 / ORD-01 / SUB-01 are `todo`
      // in contracts/FEATURE_STATUS.md, so they stay on realistic mock drivers.
      diaryRepository: MockDiaryRepository(store),
      planRepository: MockPlanRepository(store),
      photoRepository: MockPhotoRepository(),
      marketplaceRepository: MockMarketplaceRepository(store),
      // DIET-01 consultations/consents are backend `todo`; mock in memory.
      dietitianRepository: MockDietitianRepository(store),
      portalBackend: portalBackend,
    );
  }

  final AppConfig config;
  final TokenStorage tokenStorage;
  final ApiClient apiClient;
  final MockStore store;
  final AuthRepository authRepository;
  final ProfileRepository profileRepository;
  final DishRepository dishRepository;
  final DiaryRepository diaryRepository;
  final PlanRepository planRepository;
  final PhotoRepository photoRepository;
  final MarketplaceRepository marketplaceRepository;
  final DietitianRepository dietitianRepository;
  final PortalMockBackend portalBackend;
}
