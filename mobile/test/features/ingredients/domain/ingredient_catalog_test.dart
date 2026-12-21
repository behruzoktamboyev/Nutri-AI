import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/ingredients/domain/ingredient_catalog.dart';
import 'package:nutri_ai/features/ingredients/domain/ingredient_image_resolver.dart';

void main() {
  test('catalog has 78 entries and preserves existing backend IDs', () {
    expect(IngredientCatalog.length, 78);
    expect(IngredientCatalog.byBackendId(1)?.nameUz, "Mol go'shti (yog'siz)");
    expect(IngredientCatalog.byBackendId(51)?.nameUz, 'Alkogolli ichimliklar');
    final newItems = IngredientCatalog.all.where((e) => e.backendId == null);
    expect(newItems.length, 27);
  });

  test('search is trilingual and apostrophe-insensitive', () {
    expect(IngredientCatalog.search('noxot').map((e) => e.slug),
        contains('noxat'));
    expect(IngredientCatalog.search('помидор').map((e) => e.slug),
        contains('pomidor'));
    expect(IngredientCatalog.search('chickpeas').map((e) => e.slug),
        contains('noxat'));
    expect(IngredientCatalog.search('garlic').map((e) => e.slug),
        contains('sarimsoq'));
  });

  test('blocked image slugs include all 20 flagged assets', () {
    expect(IngredientImageResolver.blockedSlugs.length, 20);
    expect(IngredientImageResolver.isBlockedSlug('noxat'), isTrue);
    expect(IngredientImageResolver.isBlockedSlug('tovuq-kokragi'), isTrue);
    expect(IngredientImageResolver.isBlockedSlug('pomidor'), isFalse);
  });

  test('legacy jpg fallback stays for unflagged existing items', () {
    IngredientImageResolver.setManifestForTest({
      'assets/images/ingredients/pomidor.jpg',
    });
    expect(
      IngredientImageResolver.resolveBundledAsset(
        IngredientCatalog.bySlug('pomidor')!,
      ),
      'assets/images/ingredients/pomidor.jpg',
    );
    expect(
      IngredientImageResolver.resolveBundledAsset(
        IngredientCatalog.bySlug('noxat')!,
      ),
      isNull,
    );
  });
}
