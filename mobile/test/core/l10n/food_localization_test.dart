import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/l10n/food_localization.dart';
import 'package:nutri_ai/core/l10n/food_text_normalizer.dart';

void main() {
  group('FoodTextNormalizer', () {
    test('normalizes apostrophes, yo and punctuation', () {
      expect(FoodTextNormalizer.lookupKey("No'xat"), 'noxat');
      expect(FoodTextNormalizer.lookupKey('noʻxat'), 'noxat');
      expect(FoodTextNormalizer.lookupKey('Noxot'), 'noxot');
      expect(FoodTextNormalizer.lookupKey('Свёкла!'), 'свекла');
    });
  });

  group('FoodLocalization', () {
    test('prefers backend localized field over dictionary', () {
      final value = FoodLocalization.resolve(
        raw: 'Noxat',
        languageCode: 'ru',
        ru: 'Турецкий горох',
      );
      expect(value, 'Турецкий горох');
    });

    test('uses curated dictionary for uz/ru/en', () {
      expect(
        FoodLocalization.resolve(raw: "No'xat", languageCode: 'uz'),
        'Noxat',
      );
      expect(
        FoodLocalization.resolve(raw: 'noxot', languageCode: 'ru'),
        'Нут',
      );
      expect(
        FoodLocalization.resolve(raw: 'noxat', languageCode: 'en'),
        'Chickpeas',
      );
    });

    test('falls back to raw text when missing', () {
      expect(
        FoodLocalization.resolve(raw: '  Noma\'lum taom  ', languageCode: 'en'),
        "Noma'lum taom",
      );
    });

    test('resolves by slug', () {
      expect(
        FoodLocalization.resolve(
          raw: 'unknown',
          slug: 'choyxona-palov',
          languageCode: 'en',
        ),
        'Choyxona pilaf',
      );
    });
  });
}
