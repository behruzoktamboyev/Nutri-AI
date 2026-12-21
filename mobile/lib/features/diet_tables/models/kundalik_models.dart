class KundalikTableInfo {
  const KundalikTableInfo({
    required this.id,
    required this.code,
    required this.titleUz,
    required this.summaryUz,
    required this.allowedMethods,
    required this.bannedMethods,
    required this.clinicalNotesUz,
    required this.verifiedByDietitian,
    required this.reviewStatus,
  });

  factory KundalikTableInfo.fromJson(Map<String, dynamic> json) {
    return KundalikTableInfo(
      id: (json['id'] as num?)?.toInt() ?? 15,
      code: json['code'] as String? ?? 'stol_15',
      titleUz: json['title_uz'] as String? ?? '',
      summaryUz: json['summary_uz'] as String? ?? '',
      allowedMethods: (json['allowed_methods'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      bannedMethods: (json['banned_methods'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      clinicalNotesUz: json['clinical_notes_uz'] as String? ?? '',
      verifiedByDietitian: json['verified_by_dietitian'] as bool? ?? false,
      reviewStatus: json['review_status'] as String? ?? 'pending_medical_review',
    );
  }

  final int id;
  final String code;
  final String titleUz;
  final String summaryUz;
  final List<String> allowedMethods;
  final List<String> bannedMethods;
  final String clinicalNotesUz;
  final bool verifiedByDietitian;
  final String reviewStatus;
}

class KundalikItem {
  const KundalikItem({
    required this.foodNameUz,
    this.nameRu,
    this.nameEn,
    required this.reasonTag,
    required this.reasonUz,
    required this.severity,
    required this.verified,
    this.sourceRuleId,
    this.dishId,
    this.portionG,
    this.portionUnit = 'g',
    this.kcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    this.cookingMethod,
    this.imageUrl,
  });

  factory KundalikItem.fromJson(Map<String, dynamic> json) {
    return KundalikItem(
      sourceRuleId: (json['source_rule_id'] as num?)?.toInt(),
      foodNameUz: json['food_name_uz'] as String? ?? '',
      nameRu: json['name_ru'] as String?,
      nameEn: json['name_en'] as String?,
      dishId: (json['dish_id'] as num?)?.toInt(),
      imageUrl: json['image_url'] as String?,
      portionG: (json['portion_g'] as num?)?.toDouble(),
      portionUnit: json['portion_unit'] as String? ?? 'g',
      kcal: (json['kcal'] as num?)?.toDouble(),
      proteinG: (json['protein_g'] as num?)?.toDouble(),
      fatG: (json['fat_g'] as num?)?.toDouble(),
      carbsG: (json['carbs_g'] as num?)?.toDouble(),
      cookingMethod: json['cooking_method'] as String?,
      reasonTag: json['reason_tag'] as String? ?? 'primary_table',
      reasonUz: json['reason_uz'] as String? ?? '',
      severity: json['severity'] as String? ?? 'limit',
      verified: json['verified_by_dietitian'] as bool? ?? false,
    );
  }

  final int? sourceRuleId;
  final String foodNameUz;
  final String? nameRu;
  final String? nameEn;
  final int? dishId;
  final double? portionG;
  final String portionUnit;
  final double? kcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final String? cookingMethod;
  final String? imageUrl;
  final String reasonTag;
  final String reasonUz;
  final String severity;
  final bool verified;
}

class KundalikSlot {
  const KundalikSlot({
    required this.key,
    required this.titleUz,
    required this.canEat,
    required this.limit,
    required this.avoid,
    this.startTime,
    this.endTime,
    this.emptyNoticeUz,
  });

  factory KundalikSlot.fromJson(Map<String, dynamic> json) {
    List<KundalikItem> parseList(String key) {
      return (json[key] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(KundalikItem.fromJson)
          .toList();
    }

    return KundalikSlot(
      key: json['key'] as String? ?? 'breakfast',
      titleUz: json['title_uz'] as String? ?? '',
      startTime: json['start_time'] as String?,
      endTime: json['end_time'] as String?,
      canEat: parseList('can_eat'),
      limit: parseList('limit'),
      avoid: parseList('avoid'),
      emptyNoticeUz: json['empty_notice_uz'] as String?,
    );
  }

  final String key;
  final String titleUz;
  final String? startTime;
  final String? endTime;
  final List<KundalikItem> canEat;
  final List<KundalikItem> limit;
  final List<KundalikItem> avoid;
  final String? emptyNoticeUz;

  String get timeWindow {
    if (startTime == null || endTime == null) return '';
    return '$startTime – $endTime';
  }
}

class KundalikData {
  const KundalikData({
    required this.table,
    required this.primaryTableId,
    required this.assignmentReasons,
    required this.needsDietitianReview,
    required this.reviewReasons,
    required this.targets,
    required this.today,
    required this.mealSlots,
    required this.noticeUz,
    required this.verifiedByDietitian,
    required this.reviewStatus,
    this.suggestedMeals = const [],
    this.reviewedByDietitian = false,
  });

  factory KundalikData.fromJson(Map<String, dynamic> json) {
    final assignment = json['assignment'] as Map<String, dynamic>? ?? const {};
    final targets = json['targets'] as Map<String, dynamic>? ?? const {};
    final slots = (json['meal_slots'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(KundalikSlot.fromJson)
        .toList();
    List<KundalikItem> suggested = (json['suggested_meals'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(KundalikItem.fromJson)
        .toList();
    if (suggested.isEmpty) {
      final seen = <String>{};
      for (final slot in slots) {
        for (final item in slot.canEat) {
          if (seen.add(item.foodNameUz)) suggested.add(item);
        }
      }
    }
    return KundalikData(
      table: KundalikTableInfo.fromJson(
        json['table'] as Map<String, dynamic>? ?? const {},
      ),
      primaryTableId: (assignment['primary_table_id'] as num?)?.toInt() ??
          (json['table'] as Map<String, dynamic>?)?['id'] as int? ??
          15,
      assignmentReasons: (json['assignment_reasons'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      needsDietitianReview: json['needs_dietitian_review'] as bool? ?? false,
      reviewReasons: (json['review_reasons'] as List? ?? const [])
          .map((e) => e.toString())
          .toList(),
      targets: Map<String, dynamic>.from(targets),
      today: Map<String, dynamic>.from(
        json['today'] as Map<String, dynamic>? ?? const {},
      ),
      mealSlots: slots,
      noticeUz: json['notice_uz'] as String? ?? '',
      verifiedByDietitian: json['verified_by_dietitian'] as bool? ?? false,
      reviewStatus: json['review_status'] as String? ?? 'pending_medical_review',
      suggestedMeals: suggested,
      reviewedByDietitian: assignment['reviewed_by_dietitian'] as bool? ?? false,
    );
  }

  final KundalikTableInfo table;
  final int primaryTableId;
  final List<String> assignmentReasons;
  final bool needsDietitianReview;
  final List<String> reviewReasons;
  final Map<String, dynamic> targets;
  final Map<String, dynamic> today;
  final List<KundalikSlot> mealSlots;
  final String noticeUz;
  final bool verifiedByDietitian;
  final String reviewStatus;
  final List<KundalikItem> suggestedMeals;
  final bool reviewedByDietitian;
}

class FoodCheckResult {
  const FoodCheckResult({
    required this.query,
    required this.matchedNameUz,
    required this.verdict,
    required this.verdictLabelUz,
    required this.reasons,
    this.safePortionUz,
    this.tableId,
    this.verifiedByDietitian = false,
  });

  factory FoodCheckResult.fromJson(Map<String, dynamic> json) {
    return FoodCheckResult(
      query: json['query'] as String? ?? '',
      matchedNameUz: json['matched_name_uz'] as String?,
      verdict: json['verdict'] as String? ?? 'limited',
      verdictLabelUz: json['verdict_label_uz'] as String? ?? '',
      reasons: (json['reasons'] as List? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => (
              reasonTag: item['reason_tag'] as String? ?? 'primary_table',
              reasonUz: item['reason_uz'] as String? ?? '',
              severity: item['severity'] as String? ?? 'limit',
            ),
          )
          .toList(),
      safePortionUz: json['safe_portion_uz'] as String?,
      tableId: (json['table_id'] as num?)?.toInt(),
      verifiedByDietitian: json['verified_by_dietitian'] as bool? ?? false,
    );
  }

  final String query;
  final String? matchedNameUz;
  final String verdict;
  final String verdictLabelUz;
  final List<({String reasonTag, String reasonUz, String severity})> reasons;
  final String? safePortionUz;
  final int? tableId;
  final bool verifiedByDietitian;
}
