/// Shared strict-language rules for all AI chat requests.
abstract final class AiLanguage {
  static String normalize(String code) {
    return switch (code.toLowerCase()) {
      'ru' => 'ru',
      'en' => 'en',
      _ => 'uz',
    };
  }

  static String displayName(String code) {
    return switch (normalize(code)) {
      'ru' => 'Russian',
      'en' => 'English',
      _ => 'Uzbek',
    };
  }

  static String strictRule(String code) {
    final normalized = normalize(code);
    final name = displayName(normalized);
    return 'ACTIVE_APP_LANGUAGE: $name ($normalized)\n'
        'You MUST respond 100% in $name. Do not mix languages. '
        'If the app language is Russian, every word of your response must be in Russian. '
        'Same for Uzbek and English.';
  }

  static String wrapPrompt(String code, String prompt) {
    return '[SYSTEM_LANGUAGE_RULE]\n'
        '${strictRule(code)}\n'
        '[/SYSTEM_LANGUAGE_RULE]\n\n'
        '$prompt';
  }
}
