/// Filters region-specific dish examples out of the Step 4 AI conclusion
/// display until the backend seed data and prompts are cleaned up.
abstract final class OnboardingConclusionSanitizer {
  static const List<String> regionalRestrictionTerms = [
    'xorazmcha patir non',
    'tandir somsa',
    'gumma',
  ];

  static String stripRegionalRestrictionLines(String text) {
    if (text.trim().isEmpty) return text;
    final keptLines = <String>[];
    for (final line in text.split('\n')) {
      final normalized = _normalize(line);
      final hasRegionalTerm = regionalRestrictionTerms.any(
        normalized.contains,
      );
      if (!hasRegionalTerm) keptLines.add(line);
    }
    return keptLines.join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[*_`]'), '')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('ʻ', "'")
        .replaceAll('ʼ', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
