import 'package:flutter/foundation.dart';

import 'food_localization_dictionary.dart';
import 'food_text_normalizer.dart';

/// Centralized trilingual food localization with backend-field priority,
/// curated dictionary fallback, and raw fallback.
abstract final class FoodLocalization {
  static final Set<String> _warned = {};

  static String normalizeLanguage(String code) {
    return switch (code.toLowerCase()) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'uz',
    };
  }

  static String resolve({
    required String raw,
    required String languageCode,
    String? slug,
    String? uz,
    String? ru,
    String? en,
  }) {
    final lang = normalizeLanguage(languageCode);
    final backend = switch (lang) {
      'ru' => ru,
      'en' => en,
      _ => uz,
    };
    if (backend != null && backend.trim().isNotEmpty) {
      return backend.trim();
    }

    final dictionary = FoodLocalizationDictionary.lookup(raw, slug: slug);
    if (dictionary != null) return dictionary.forLanguage(lang);

    final fallback = FoodTextNormalizer.display(raw);
    final key = '${lang}|${FoodTextNormalizer.lookupKey(raw)}';
    if (_warned.add(key)) {
      debugPrint(
        '[FOOD_I18N_MISSING] lang=$lang raw="$fallback" slug=${slug ?? ''}',
      );
    }
    return fallback;
  }

  static String resolveName({
    required String raw,
    required String languageCode,
    String? slug,
    String? nameUz,
    String? nameRu,
    String? nameEn,
  }) {
    return resolve(
      raw: raw,
      languageCode: languageCode,
      slug: slug,
      uz: nameUz,
      ru: nameRu,
      en: nameEn,
    );
  }
}
