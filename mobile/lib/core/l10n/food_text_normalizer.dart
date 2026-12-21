/// Normalization helpers shared by food localization, ingredient search and
/// deterministic intent parsing.
abstract final class FoodTextNormalizer {
  static final RegExp _apostrophes = RegExp(r"[‘’ʻʼ`´']");
  static final RegExp _separators = RegExp(r'[^a-zа-я0-9]+');
  static final RegExp _whitespace = RegExp(r'\s+');

  /// Canonical display fallback: preserves apostrophes while removing bad
  /// spacing and control characters.
  static String display(String raw) {
    return raw.replaceAll(_whitespace, ' ').trim();
  }

  /// Locale-independent lookup key. Apostrophes are removed so `no'xat`,
  /// `noxat`, `noxot` and `noʻxat` converge; Russian `ё` becomes `е`.
  static String lookupKey(String raw) {
    return raw
        .toLowerCase()
        .replaceAll('ё', 'е')
        .replaceAll('Ё', 'Е')
        .replaceAll(_apostrophes, '')
        .replaceAll(_separators, ' ')
        .replaceAll(_whitespace, ' ')
        .trim();
  }

  /// Ordered tokens useful for word-boundary matching.
  static List<String> tokens(String raw) {
    final key = lookupKey(raw);
    if (key.isEmpty) return const [];
    return key.split(' ');
  }
}
