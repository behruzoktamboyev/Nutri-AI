import '../models/chat_models.dart';

class AiMemoryCandidate {
  const AiMemoryCandidate({
    required this.category,
    required this.content,
    required this.subjectKey,
  });

  final AiMemoryCategory category;
  final String content;
  final String subjectKey;
}

/// Lightweight client-side extraction of durable food/health preferences from
/// Uzbek, Russian, and English user messages.
abstract final class AiMemoryExtractor {
  static final RegExp _allergy = RegExp(
    r'\b(allergiya|allergiyam|allergik|allergic|аллергия|аллергик|аллерген)\b',
    caseSensitive: false,
  );

  static final RegExp _dislike = RegExp(
    r"\b(yoqmaydi|yoqmayapti|yoqtirmayman|yemayman|ichmayman|kerak emas|don'?t like|do not like|dislike|hate|avoid|не люблю|не нравится|не ем|не пью|избегаю)\b",
    caseSensitive: false,
  );

  static final RegExp _like = RegExp(
    r"\b(yaxshi ko'raman|yoqadi|sevaman|sevimli|i like|i love|i prefer|my favorite|люблю|нравится|обожаю)\b",
    caseSensitive: false,
  );

  static final RegExp _dietHabit = RegExp(
    r"\b(vegetarian|vegan|halal|halol|parhez|diet|keto|ro'za|fasting|вегетариан\w*|веган\w*|халяль|диет\w*)\b",
    caseSensitive: false,
  );

  static final RegExp _healthFact = RegExp(
    r"\b(diabet\w*|qandli diabet|gipertoniya|qon bosim\w*|gastrit\w*|yara|buyrak\w*|jigar\w*|astma|homilador\w*|isitma|og'riq|kasal\w*|diagnoz\w*|pregnan\w*|diabetes|hypertension|asthma|symptom\w*|pain|fever|diagnos\w*|диабет\w*|гипертони\w*|гастрит\w*|язв\w*|почек|печен\w*|астм\w*|беремен\w*|температур\w*|боль|болит\w*|симптом\w*|диагноз\w*)\b",
    caseSensitive: false,
  );

  static List<AiMemoryCandidate> extract(String message) {
    final clauses = message
        .split(RegExp(r'[.!?;\n]+'))
        .map((part) => part.replaceAll(RegExp(r'\s+'), ' ').trim())
        .where((part) => part.length >= 3);
    final results = <AiMemoryCandidate>[];
    final seenKeys = <String>{};
    for (final clause in clauses) {
      final normalized = _normalize(clause);
      final AiMemoryCategory? category;
      String? captured;
      if (_allergy.hasMatch(normalized)) {
        category = AiMemoryCategory.allergy;
        captured = _capture(captured, clause, [
          r'(.+?)(?:ga|qa)\s+allergiyam?\s+bor',
          r'аллергия\s+на\s+(.+)',
          r'allergic\s+to\s+(.+)',
        ]);
      } else if (_dislike.hasMatch(normalized)) {
        category = AiMemoryCategory.dislike;
        captured = _capture(captured, clause, [
          r'menga\s+(.+?)\s+(?:yoqmaydi|yoqmayapti)',
          r'(.+?)\s+(?:yoqmaydi|yoqmayapti|yoqtirmayman|yemayman|ichmayman)',
          r"(?:i\s+)?(?:don'?t|do not)\s+(?:like|eat|drink)\s+(.+)",
          r'(?:i\s+)?(?:dislike|hate|avoid)\s+(.+)',
          r'не\s+(?:люблю|ем|пью)\s+(.+)',
          r'не\s+нравится\s+(.+)',
        ]);
      } else if (_like.hasMatch(normalized)) {
        category = AiMemoryCategory.like;
        captured = _capture(captured, clause, [
          r'menga\s+(.+?)\s+yoqadi',
          r"(.+?)\s+(?:yoqadi|yaxshi ko'raman|sevaman|sevimli)",
          r'(?:i\s+)?(?:like|love|prefer)\s+(.+)',
          r'my favorite(?:\s+food)?(?:\s+is)?\s+(.+)',
          r'(?:я\s+)?(?:люблю|обожаю)\s+(.+)',
          r'мне\s+нравится\s+(.+)',
        ]);
      } else if (_dietHabit.hasMatch(normalized)) {
        category = AiMemoryCategory.dietHabit;
      } else if (_healthFact.hasMatch(normalized)) {
        category = AiMemoryCategory.healthFact;
      } else {
        category = null;
      }
      if (category == null) continue;
      final content = clause.trim();
      final subjectKey = _normalizeSubject(captured ?? content);
      if (subjectKey.isEmpty) continue;
      if (!seenKeys.add('${category.wire}:$subjectKey')) continue;
      results.add(
        AiMemoryCandidate(
          category: category,
          content: content.length > 400 ? content.substring(0, 400) : content,
          subjectKey: subjectKey,
        ),
      );
      if (results.length >= 6) break;
    }
    return results;
  }

  static String? _capture(
    String? current,
    String clause,
    List<String> patterns,
  ) {
    for (final pattern in patterns) {
      final match = RegExp(pattern, caseSensitive: false).firstMatch(clause);
      final value = match?.group(1)?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return current;
  }

  static String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll('‘', "'")
        .replaceAll('ʻ', "'")
        .replaceAll('ʼ', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static String _normalizeSubject(String raw) {
    var value = _normalize(raw)
        .replaceAll(RegExp(r"[^\w\sа-яА-ЯёЁ']"), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    value = value.replaceFirst(
      RegExp(r'^(men|menda|menga|mening|i|me|my|я|мне|мой|моя)\s+'),
      '',
    );
    value = value.replaceFirst(RegExp(r'\s+(haqida|bor|yoq)$'), '');
    final aliases = <String, String>{
      'baliq': 'fish',
      'baliqni': 'fish',
      'рыба': 'fish',
      'рыбу': 'fish',
      'fish': 'fish',
      "go'sht": 'meat',
      "go'shtni": 'meat',
      'мясо': 'meat',
      'meat': 'meat',
      'sut': 'milk',
      'молоко': 'milk',
      'milk': 'milk',
      'tuxum': 'egg',
      'яйца': 'egg',
      'яйцо': 'egg',
      'egg': 'egg',
      'eggs': 'egg',
      "yong'oq": 'nuts',
      'орехи': 'nuts',
      'nuts': 'nuts',
      'non': 'bread',
      'хлеб': 'bread',
      'bread': 'bread',
      'palov': 'pilaf',
      'плов': 'pilaf',
      'pilaf': 'pilaf',
      'shirinlik': 'sweets',
      'сладкое': 'sweets',
      'sweets': 'sweets',
    };
    final alias = aliases[value];
    if (alias != null) return alias;
    for (final suffix in const ['ni', 'ga', 'da', 'dan', 'ning']) {
      if (value.length > suffix.length + 2 && value.endsWith(suffix)) {
        final trimmed = value.substring(0, value.length - suffix.length);
        if (aliases.containsKey(trimmed)) return aliases[trimmed]!;
      }
    }
    return value;
  }
}
