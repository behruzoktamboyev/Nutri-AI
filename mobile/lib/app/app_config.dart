class AppConfig {
  const AppConfig({
    required this.useMockApi,
    required this.apiBaseUrl,
    required this.premiumPriceUzs,
  });

  factory AppConfig.fromEnvironment() {
    return const AppConfig(
      useMockApi: bool.fromEnvironment('USE_MOCK_API', defaultValue: true),
      apiBaseUrl: String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:8000',
      ),
      premiumPriceUzs: 39000,
    );
  }

  final bool useMockApi;
  final String apiBaseUrl;
  final int premiumPriceUzs;
}

/// Mirrors the BE column in `contracts/FEATURE_STATUS.md`.
/// Only set a flag to true when backend marks the feature `ready`.
abstract final class FeatureFlags {
  static const bool auth01Ready = true;
  static const bool prof01Ready = true;
  static const bool dish01Ready = true;
}
