import 'package:flutter/services.dart';

import 'ingredient.dart';
import 'ingredient_catalog.dart';

class IngredientImageSource {
  const IngredientImageSource.asset(this.assetPath) : url = null;
  const IngredientImageSource.network(this.url) : assetPath = null;

  final String? assetPath;
  final String? url;
}

/// Resolves ingredient imagery without inventing third-party URLs.
///
/// Order: bundled `.webp` manifest asset -> legacy bundled `.jpg` (unless the
/// slug is flagged) -> same-origin backend static URL (unless flagged) ->
/// themed category placeholder.
abstract final class IngredientImageResolver {
  static const String _apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://nutri-ai-6zar.onrender.com',
  );

  static const Set<String> blockedSlugs = {
    // R0 mandatory replacements.
    'alanga-guruch',
    'bodring',
    'grechka-qora-bugdoy',
    'kartoshka',
    'lazer-guruch',
    'mol-goshti-yogsiz',
    'noxat',
    // R1 audit replacements.
    'alkogolli-ichimliklar',
    'baliq-sudak-laqqa',
    'baqlajon',
    'dudlangan-gosht',
    'energetik-ichimliklar',
    'gazlangan-shirin-ichimliklar',
    'jigar-va-buyrak',
    'konservalangan-mahsulotlar',
    'osimlik-yogi-kungaboqar-paxta',
    'shirinliklar-va-shakar',
    'shor-tuzlamalar',
    'tovuq-kokragi',
    'tovuq-soni-terisiz',
  };

  static const Set<String> legacyJpgSlugs = {
    'achchiq-ziravorlar',
    'alanga-guruch',
    'alkogolli-ichimliklar',
    'asal',
    'baliq-sudak-laqqa',
    'baqlajon',
    'bodring',
    'bugdoy-uni',
    'bulgor-qalampiri',
    'dudlangan-gosht',
    'energetik-ichimliklar',
    'gazlangan-shirin-ichimliklar',
    'grechka-qora-bugdoy',
    'ishqoriy-mineral-suv',
    'ismaloq-va-kokatlar',
    'jigar-va-buyrak',
    'karam',
    'kartoshka',
    'konservalangan-mahsulotlar',
    'kuchli-qora-choy',
    'lazer-guruch',
    'limon',
    'mol-goshti-yogsiz',
    'mosh',
    'noxat',
    'olma-pishirilgan-yangi',
    'orik-quritilgan-yangi',
    'osimlik-yogi-kungaboqar-paxta',
    'piyoz',
    'pomidor',
    'qahva',
    'qatiq-2-5',
    'qizil-sabzi',
    'qovoq',
    'qoy-goshti',
    'sariq-sabzi',
    'sariyog',
    'shirinliklar-va-shakar',
    'shivit-ukrop-kokati',
    'shor-tuzlamalar',
    'suli-yormasi',
    'sut-2-5',
    'suzma-yogsizroq',
    'tok-bargi',
    'tovuq-kokragi',
    'tovuq-soni-terisiz',
    'tuxum',
    'tvorog-5',
    'yeryongoq',
    'yongoq',
    'zigir-yogi',
  };

  static Set<String> _manifestAssets = const {};
  static Future<void>? _loading;

  static Future<void> ensureLoaded() {
    return _loading ??= _load();
  }

  static Future<void> _load() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      _manifestAssets = manifest.listAssets().toSet();
    } catch (_) {
      _manifestAssets = const {};
    }
  }

  static void setManifestForTest(Set<String> assets) {
    _manifestAssets = assets;
    _loading = Future<void>.value();
  }

  static String? resolveBundledAsset(Ingredient ingredient) {
    final webp = 'assets/ingredients/${ingredient.slug}.webp';
    if (_manifestAssets.contains(webp)) return webp;
    if (blockedSlugs.contains(ingredient.slug)) return null;
    if (legacyJpgSlugs.contains(ingredient.slug)) {
      final legacy = 'assets/images/ingredients/${ingredient.slug}.jpg';
      if (_manifestAssets.isEmpty || _manifestAssets.contains(legacy)) {
        return legacy;
      }
    }
    return null;
  }

  static String? resolveNetworkUrl(Ingredient ingredient, String? rawUrl) {
    if (blockedSlugs.contains(ingredient.slug)) return null;
    final value = rawUrl?.trim() ?? '';
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return null;
    final allowed = Uri.tryParse(_apiBaseUrl);
    if (allowed == null || allowed.host.isEmpty) return null;
    if (uri.scheme != allowed.scheme ||
        uri.host != allowed.host ||
        uri.port != allowed.port) {
      return null;
    }
    final expected = '/static/images/ingredients/${ingredient.slug}';
    final path = uri.path;
    if (!(path == '$expected.jpg' ||
        path == '$expected.jpeg' ||
        path == '$expected.png')) {
      return null;
    }
    return uri.toString();
  }

  static IngredientImageSource? resolve(
    Ingredient ingredient, {
    String? imageUrl,
  }) {
    final bundled = resolveBundledAsset(ingredient);
    if (bundled != null) return IngredientImageSource.asset(bundled);
    final network = resolveNetworkUrl(ingredient, imageUrl);
    if (network != null) return IngredientImageSource.network(network);
    return null;
  }

  static bool isBlockedSlug(String slug) => blockedSlugs.contains(slug);

  static bool isCatalogSlug(String slug) => IngredientCatalog.bySlug(slug) != null;
}
