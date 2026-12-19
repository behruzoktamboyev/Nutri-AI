import 'package:shared_preferences/shared_preferences.dart';

import '../core/mock/mock_store.dart';
import '../core/mock/portal_mock_backend.dart';
import '../core/network/api_exception.dart';
import '../core/storage/token_storage.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/data/mock_auth_repository.dart';
import '../features/diary/data/api_diary_repository.dart';
import '../features/diary/data/diary_repository.dart';
import '../features/dishes/data/dish_repository.dart';
import '../features/dishes/data/mock_dish_repository.dart';
import '../features/marketplace/data/api_marketplace_repository.dart';
import '../features/marketplace/data/marketplace_repository.dart';
import '../features/photo/data/api_photo_repository.dart';
import '../features/photo/data/photo_repository.dart';
import '../features/plan/data/api_plan_repository.dart';
import '../features/plan/data/plan_repository.dart';
import '../features/profile/data/api_dietitian_repository.dart';
import '../features/profile/data/dietitian_repository.dart';
import '../features/profile/data/mock_profile_repository.dart';
import '../features/profile/data/profile_repository.dart';
import '../features/profile/data/subscription_repository.dart';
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
    required this.subscriptionRepository,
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
      onUnauthorized: tokenStorage.clearToken,
      appClientKey: config.appClientKey,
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

    final planRepository = useRealApi && FeatureFlags.plan01Ready
        ? ApiPlanRepository(apiClient)
        : MockPlanRepository(store);

    final apiPhotoRepo = useRealApi && FeatureFlags.photo01Ready
        ? ApiPhotoRepository(apiClient)
        : null;
    final photoRepository = apiPhotoRepo ?? MockPhotoRepository();

    final diaryRepository = useRealApi && FeatureFlags.log01Ready
        ? ApiDiaryRepository(apiClient, photoRepository: apiPhotoRepo)
        : MockDiaryRepository(store);

    final marketplaceRepository =
        useRealApi && FeatureFlags.mkt01Ready && FeatureFlags.ord01Ready
            ? ApiMarketplaceRepository(apiClient)
            : MockMarketplaceRepository(store);

    final dietitianRepository = useRealApi && FeatureFlags.diet01Ready
        ? ApiDietitianRepository(apiClient)
        : MockDietitianRepository(store);

    final subscriptionRepository = useRealApi && FeatureFlags.sub01Ready
        ? ApiSubscriptionRepository(apiClient)
        : MockSubscriptionRepository();

    return AppDependencies(
      config: config,
      tokenStorage: tokenStorage,
      apiClient: apiClient,
      store: store,
      authRepository: authRepository,
      profileRepository: profileRepository,
      dishRepository: dishRepository,
      diaryRepository: diaryRepository,
      planRepository: planRepository,
      photoRepository: photoRepository,
      marketplaceRepository: marketplaceRepository,
      dietitianRepository: dietitianRepository,
      subscriptionRepository: subscriptionRepository,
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
  final SubscriptionRepository subscriptionRepository;
  final PortalMockBackend portalBackend;
}
