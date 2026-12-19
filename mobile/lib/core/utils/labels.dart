import '../../features/diary/models/diary_models.dart';
import '../../l10n/generated/app_localizations.dart';
import 'formatters.dart';

String mealSlotLabel(AppLocalizations l10n, MealSlot slot) {
  return switch (slot) {
    MealSlot.breakfast => l10n.breakfast,
    MealSlot.lunch => l10n.lunch,
    MealSlot.dinner => l10n.dinner,
    MealSlot.snack => l10n.snack,
  };
}

String foodSourceLabel(AppLocalizations l10n, FoodSource source) {
  return switch (source) {
    FoodSource.manual => l10n.manualBadge,
    FoodSource.plan => l10n.planBadge,
    FoodSource.order => l10n.orderBadge,
    FoodSource.photo => l10n.photoBadge,
  };
}

String phoneInputHint(String phone) => phone;

String formatGrammarMass(double grams) => formatGrams(grams);

String dishCategoryLabel(AppLocalizations l10n, String wire) {
  return switch (wire) {
    'nonushta' => l10n.categoryBreakfast,
    'asosiy_taom' => l10n.categoryMain,
    'shorva' => l10n.categorySoup,
    'salat' => l10n.categorySalad,
    'pishiriq' => l10n.categoryDessert,
    'ichimlik' => l10n.categoryDrink,
    'tamaddi' => l10n.categorySnack,
    _ => wire,
  };
}
