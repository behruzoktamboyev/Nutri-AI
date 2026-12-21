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
    this.nameRu,
    this.nameEn,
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
  final String? nameRu;
  final String? nameEn;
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

  factory FoodLogEntry.fromJson(Map<String, dynamic> json) {
    final sourceWire = json['source'] as String? ?? 'manual';
    final source = switch (sourceWire) {
      'plan' => FoodSource.plan,
      'order' => FoodSource.order,
      'photo' => FoodSource.photo,
      _ => FoodSource.manual,
    };
    return FoodLogEntry(
      id: json['id'] as String? ?? '',
      nameUz: json['name_uz'] as String? ?? json['title_uz'] as String? ?? 'Taom',
      nameRu: json['name_ru'] as String? ?? json['title_ru'] as String?,
      nameEn: json['name_en'] as String? ?? json['title_en'] as String?,
      mealSlot: MealSlot.fromWire(json['meal_slot'] as String?),
      weightG: (json['weight_g'] as num?)?.toDouble() ?? 0,
      kcal: (json['kcal'] as num?)?.toDouble() ?? 0,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      source: source,
      consumedAt: DateTime.tryParse(json['consumed_at'] as String? ?? '') ??
          DateTime.now(),
      dishId: (json['dish_id'] as num?)?.toInt(),
      sourceNote: json['source_note'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name_uz': nameUz,
        'meal_slot': mealSlot.wire,
        'weight_g': weightG,
        'kcal': kcal,
        'protein_g': proteinG,
        'fat_g': fatG,
        'carbs_g': carbsG,
        'source': source.wire,
        'consumed_at': consumedAt.toIso8601String(),
        'dish_id': dishId,
        'source_note': sourceNote,
      };

  FoodLogEntry copyWith({
    String? nameUz,
    String? nameRu,
    String? nameEn,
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
      nameRu: nameRu ?? this.nameRu,
      nameEn: nameEn ?? this.nameEn,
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

  factory DailyDiary.fromJson(Map<String, dynamic> json) {
    return DailyDiary(
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      entries: (json['entries'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => FoodLogEntry.fromJson(Map<String, dynamic>.from(item)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'entries': entries.map((entry) => entry.toJson()).toList(),
      };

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
