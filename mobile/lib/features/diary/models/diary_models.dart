enum MealSlot {
  breakfast('nonushta'),
  lunch('tushlik'),
  dinner('kechki_ovqat'),
  snack('tamaddi');

  const MealSlot(this.wire);
  final String wire;

  static MealSlot fromWire(String? value) {
    return MealSlot.values.firstWhere(
      (item) => item.wire == value,
      orElse: () => MealSlot.snack,
    );
  }
}

enum FoodSource {
  manual('manual'),
  plan('plan'),
  order('order'),
  photo('photo');

  const FoodSource(this.wire);
  final String wire;
}

class FoodLogEntry {
  const FoodLogEntry({
    required this.id,
    required this.nameUz,
    required this.mealSlot,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.source,
    required this.consumedAt,
    this.dishId,
    this.sourceNote,
  });

  final String id;
  final String nameUz;
  final MealSlot mealSlot;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final FoodSource source;
  final DateTime consumedAt;
  final int? dishId;
  final String? sourceNote;

  FoodLogEntry copyWith({
    String? nameUz,
    MealSlot? mealSlot,
    double? weightG,
    double? kcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    FoodSource? source,
    String? sourceNote,
  }) {
    return FoodLogEntry(
      id: id,
      nameUz: nameUz ?? this.nameUz,
      mealSlot: mealSlot ?? this.mealSlot,
      weightG: weightG ?? this.weightG,
      kcal: kcal ?? this.kcal,
      proteinG: proteinG ?? this.proteinG,
      fatG: fatG ?? this.fatG,
      carbsG: carbsG ?? this.carbsG,
      source: source ?? this.source,
      consumedAt: consumedAt,
      dishId: dishId,
      sourceNote: sourceNote ?? this.sourceNote,
    );
  }
}

class DailyDiary {
  const DailyDiary({
    required this.date,
    required this.entries,
  });

  final DateTime date;
  final List<FoodLogEntry> entries;

  List<FoodLogEntry> entriesFor(MealSlot slot) {
    final list = entries.where((entry) => entry.mealSlot == slot).toList();
    list.sort((a, b) => a.consumedAt.compareTo(b.consumedAt));
    return list;
  }

  double get consumedKcal => entries.fold(0, (sum, item) => sum + item.kcal);
  double get consumedProtein =>
      entries.fold(0, (sum, item) => sum + item.proteinG);
  double get consumedFat => entries.fold(0, (sum, item) => sum + item.fatG);
  double get consumedCarbs => entries.fold(0, (sum, item) => sum + item.carbsG);
}

class RecentFood {
  const RecentFood({
    required this.nameUz,
    required this.dishId,
    required this.weightG,
    required this.kcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
  });

  final String nameUz;
  final int? dishId;
  final double weightG;
  final double kcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
}

class DiaryHistoryPoint {
  const DiaryHistoryPoint({
    required this.date,
    required this.kcal,
    required this.targetKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
  });

  final DateTime date;
  final double kcal;
  final double targetKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final double waterMl;

  bool get hasEntries => kcal > 0;
}
