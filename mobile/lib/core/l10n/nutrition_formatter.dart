import '../../l10n/generated/app_localizations.dart';
import '../utils/formatters.dart';

/// Localized nutrition units with non-breaking spaces so numbers and units
/// never wrap onto separate lines.
class NutritionFormatter {
  const NutritionFormatter(this.l10n, this.languageCode);

  final AppLocalizations l10n;
  final String languageCode;

  static const String nbsp = '\u00A0';

  String get kcalUnit => l10n.unitKcal;
  String get gramUnit => l10n.unitGram;
  String get milliliterUnit => l10n.unitMilliliter;
  String get kilogramUnit => l10n.unitKilogram;
  String get literUnit => l10n.unitLiter;

  String kcal(num value) => '${_number(value)}$nbsp$kcalUnit';

  String grams(num value) => '${_decimal(value)}$nbsp$gramUnit';

  String milliliters(num value) => '${_number(value)}$nbsp$milliliterUnit';

  String kilograms(num value) => '${_decimal(value)}$nbsp$kilogramUnit';

  String liters(num value) => '${_decimal(value)}$nbsp$literUnit';

  String percent(num value) => '${_number(value)}%';

  String macro(String label, num gramsValue) =>
      '$label $nbsp${grams(gramsValue)}';

  String macrosLine({
    required num protein,
    required num fat,
    required num carbs,
  }) {
    return '${macro(l10n.protein, protein)} · '
        '${macro(l10n.fat, fat)} · '
        '${macro(l10n.carbs, carbs)}';
  }

  String groceryAmount(double gramsValue) {
    if (gramsValue >= 1000) return liters(gramsValue / 1000);
    return grams(gramsValue);
  }

  String groceryLiquid(double ml) {
    if (ml >= 1000) return liters(ml / 1000);
    return milliliters(ml);
  }

  String _number(num value) => formatInt(value);

  String _decimal(num value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.05) return formatInt(rounded);
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }
}
