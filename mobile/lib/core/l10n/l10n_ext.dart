import 'package:flutter/widgets.dart';

import '../../l10n/generated/app_localizations.dart';
import 'food_localization.dart';
import 'nutrition_formatter.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String get languageCode => Localizations.localeOf(this).languageCode;

  NutritionFormatter get nutrition =>
      NutritionFormatter(l10n, languageCode);

  String foodName(
    String raw, {
    String? slug,
    String? nameUz,
    String? nameRu,
    String? nameEn,
  }) {
    return FoodLocalization.resolveName(
      raw: raw,
      languageCode: languageCode,
      slug: slug,
      nameUz: nameUz,
      nameRu: nameRu,
      nameEn: nameEn,
    );
  }
}
