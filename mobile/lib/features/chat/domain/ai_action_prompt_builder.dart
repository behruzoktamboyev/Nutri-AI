/// Protocol instructions appended to the outgoing chat message only. They are
/// never persisted in the visible chat thread.
abstract final class AiActionPromptBuilder {
  static const String actionProtocol = '''
[SYSTEM_ACTION_PROTOCOL]
You may append at most three fenced blocks. Each block has language tag `nutriai_action` and one JSON object with "version": 1.

Only emit a log_meal or log_water block when the user explicitly reports something they already consumed in the past. Never emit logging actions for questions, hypotheticals, negations, recommendations, or future plans. Use ASCII JSON keys and Latin slugs.

log_meal example:
```nutriai_action
{"version":1,"type":"log_meal","date":"YYYY-MM-DD","meal_slot":"nonushta|tushlik|kechki_ovqat|tamaddi","items":[{"dish_id":null,"ingredient_slug":"pomidor","title_latin":"Pomidor","weight_g":100,"portion_multiplier":1,"kcal":18,"protein_g":0.9,"fat_g":0.2,"carbs_g":3.9}]}
```

log_water example:
```nutriai_action
{"version":1,"type":"log_water","date":"YYYY-MM-DD","amount_ml":250}
```

Use only known dish_id values or catalog ingredient slugs. Do not mention or repeat the JSON block in your prose reply.
[/SYSTEM_ACTION_PROTOCOL]''';

  static const String ingredientProtocol = '''
[SYSTEM_INGREDIENT_BRIDGE_PROTOCOL]
When the user asks what to cook with ingredients, append one fenced block:
```nutriai_action
{"version":1,"type":"suggest_ingredients","ingredients":["pomidor","tuxum"],"unmatched":["unknown-term"]}
```
List only catalog ingredient slugs or names in "ingredients". Put terms mentioned by the user that are not in the catalog in "unmatched". Do not repeat the JSON block in prose.
[/SYSTEM_INGREDIENT_BRIDGE_PROTOCOL]''';

  static String wrap(String message, {bool includeIngredientProtocol = false}) {
    return '$actionProtocol\n\n'
        '${includeIngredientProtocol ? '$ingredientProtocol\n\n' : ''}'
        '[USER_MESSAGE]\n$message';
  }
}
