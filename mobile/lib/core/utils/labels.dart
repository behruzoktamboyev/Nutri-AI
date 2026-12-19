import '../../l10n/generated/app_localizations.dart';
import '../../features/diary/models/diary_models.dart';
import '../../features/marketplace/models/marketplace_models.dart';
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

String paymentMethodLabel(AppLocalizations l10n, PaymentMethod method) {
  return switch (method) {
    PaymentMethod.click => l10n.payClick,
    PaymentMethod.payme => l10n.payPayme,
    PaymentMethod.uzcard => l10n.payUzcard,
    PaymentMethod.humo => l10n.payHumo,
    PaymentMethod.cash => l10n.payCash,
  };
}

String deliveryWindowLabel(AppLocalizations l10n, DeliveryWindow window) {
  return switch (window) {
    DeliveryWindow.asap => l10n.windowAsap,
    DeliveryWindow.lunch => l10n.windowLunch,
    DeliveryWindow.dinner => l10n.windowDinner,
  };
}

String orderStatusLabel(AppLocalizations l10n, OrderStatus status) {
  return switch (status) {
    OrderStatus.pending => l10n.statusPending,
    OrderStatus.confirmed => l10n.statusConfirmed,
    OrderStatus.preparing => l10n.statusPreparing,
    OrderStatus.ready => l10n.statusReady,
    OrderStatus.outForDelivery => l10n.statusOutForDelivery,
    OrderStatus.delivered => l10n.statusDelivered,
    OrderStatus.cancelled => l10n.statusCancelled,
    OrderStatus.rejected => l10n.statusRejected,
  };
}
