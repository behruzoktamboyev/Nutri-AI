/// Normalizes Uzbek product/ingredient names for fuzzy matching across the
/// dish catalog, grocery list and partner kitchens.
String normalizeFoodName(String value) {
  return value
      .toLowerCase()
      .replaceAll('ʻ', "'")
      .replaceAll('‘', "'")
      .replaceAll('’', "'")
      .replaceAll('`', "'")
      .replaceAll('‘', "'")
      .replaceAll("'", '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

bool foodNamesMatch(String a, String b) {
  final na = normalizeFoodName(a);
  final nb = normalizeFoodName(b);
  if (na.isEmpty || nb.isEmpty) return false;
  if (na == nb) return true;
  if (na.length >= 3 && nb.length >= 3) {
    return na.contains(nb) || nb.contains(na);
  }
  return false;
}

bool foodNameInCollection(String name, Iterable<String> collection) {
  for (final item in collection) {
    if (foodNamesMatch(name, item)) return true;
  }
  return false;
}
