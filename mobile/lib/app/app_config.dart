class AppConfig {
  const AppConfig({
    required this.useMockApi,
    required this.apiBaseUrl,
    required this.appClientKey,
    required this.premiumPriceUzs,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      useMockApi: bool.fromEnvironment('USE_MOCK_API', defaultValue: false),
      apiBaseUrl: String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'https://nutri-ai-6zar.onrender.com',
      ),
      appClientKey: String.fromEnvironment('APP_CLIENT_KEY', defaultValue: ''),
      premiumPriceUzs: 39000,
    );
  }

  final bool useMockApi;
  final String apiBaseUrl;
  final String appClientKey;
  final int premiumPriceUzs;

  /// Optional live policy URL.
  // TODO: replace with final legal text or live policy URL
  static const String termsUrl = '';
}

/// Mirrors the BE column in `contracts/FEATURE_STATUS.md`.
/// Only set a flag to true when backend marks the feature `ready`.
abstract final class FeatureFlags {
  static const bool auth01Ready = true;
  static const bool prof01Ready = true;
  static const bool dish01Ready = true;
  static const bool plan01Ready = true;
  static const bool log01Ready = true;
  static const bool chat01Ready = true;
  static const bool kundalik01Ready = true;
  static const bool mkt01Ready = true;
  static const bool ord01Ready = true;
  static const bool pay01Ready = true;
  static const bool sub01Ready = true;
  static const bool diet01Ready = true;
  static const bool kitch01Ready = true;
  static const bool b2b01Ready = true;
  static const bool adm01Ready = true;
}
