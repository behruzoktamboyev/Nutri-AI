import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutri_ai/core/l10n/nutrition_formatter.dart';
import 'package:nutri_ai/l10n/generated/app_localizations.dart';

void main() {
  test('uses localized units with non-breaking spaces', () {
    final l10n = lookupAppLocalizations(const Locale('ru'));
    final formatter = NutritionFormatter(l10n, 'ru');
    expect(formatter.grams(120), '120\u00A0г');
    expect(formatter.kcal(250), '250\u00A0ккал');
    expect(formatter.milliliters(500), '500\u00A0мл');
    expect(formatter.macrosLine(protein: 20, fat: 10, carbs: 30), contains('\u00A0'));
  });

  test('localizes English units and grocery conversion', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final formatter = NutritionFormatter(l10n, 'en');
    expect(formatter.grams(150), '150\u00A0g');
    expect(formatter.kcal(120), '120\u00A0kcal');
    expect(formatter.groceryAmount(1500), '1,5\u00A0l');
  });
}
