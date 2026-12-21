import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/features/ingredients/domain/ingredient_catalog.dart';
import 'package:nutri_ai/features/ingredients/domain/ingredient_image_assets.dart';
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

  test('every catalog ingredient has an explicit valid WebP asset', () {
    expect(IngredientImageAssets.byId.length, IngredientCatalog.length);
    for (final ingredient in IngredientCatalog.all) {
      final path = IngredientImageResolver.resolveBundledAsset(ingredient);
      expect(path, 'assets/images/ingredients/${ingredient.id}.webp');
      final file = File(path!);
      expect(file.existsSync(), isTrue, reason: 'missing $path');
      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThanOrEqualTo(2048), reason: path);
      expect(String.fromCharCodes(bytes.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(bytes.sublist(8, 12)), 'WEBP');
    }
  });
}
