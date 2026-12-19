import '../../../core/network/api_exception.dart';
import '../../diary/models/diary_models.dart';
import '../models/photo_models.dart';
import 'photo_repository.dart';

class ApiPhotoRepository implements PhotoRepository {
  ApiPhotoRepository(this._client);

  final ApiClient _client;
  final Map<String, int?> _initialDishIds = {};
  FoodLogEntry? _lastConfirmedLog;

  FoodLogEntry? consumeLastConfirmedLog({
    required String nameUz,
    required MealSlot slot,
  }) {
    final cached = _lastConfirmedLog;
    if (cached != null &&
        cached.mealSlot == slot &&
        cached.nameUz == nameUz) {
      _lastConfirmedLog = null;
      return cached;
    }
    return null;
  }

  @override
  Future<PhotoAnalysisResult> analyze({
    required String imagePath,
    String? note,
  }) async {
    final fields = (note != null && note.trim().isNotEmpty)
        ? {'hint_uz': note.trim()}
        : null;
    final json = await _client.multipartPost(
      '/api/v1/photo-analyses/analyze',
      fieldName: 'file',
      filePath: imagePath,
      fields: fields,
    ) as Map<String, dynamic>;

    final analysisId = json['id'].toString();
    final primary = _parseCandidate(
      json['primary_candidate'] as Map<String, dynamic>,
    );
    _initialDishIds[analysisId] = primary.dishId;

    final alts = (json['alternatives'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(_parseCandidate)
        .toList();

    final addons = (json['available_addons'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(
          (a) => PhotoAddition(
            id: a['code'] as String? ?? '',
            nameUz: a['label_uz'] as String? ?? '',
            kcal: (a['kcal'] as num?)?.toDouble() ?? 0,
            proteinG: (a['protein_g'] as num?)?.toDouble() ?? 0,
            fatG: (a['fat_g'] as num?)?.toDouble() ?? 0,
            carbsG: (a['carbs_g'] as num?)?.toDouble() ?? 0,
          ),
        )
        .toList();

    return PhotoAnalysisResult(
      analysisId: analysisId,
      imagePath: imagePath,
      candidates: [primary, ...alts],
      additions: addons,
    );
  }

  @override
  Future<void> saveCorrection(PhotoCorrectionSubmission submission) async {
    const allowedAddons = {'extra_yog', 'non', 'salat', 'qatiq'};
    final addons = submission.selectedAdditionIds
        .where(allowedAddons.contains)
        .toList();

    final initialDishId = submission.finalCandidateName ==
            submission.initialCandidateName
        ? _initialDishIds[submission.analysisId]
        : null;

    final json = await _client.post(
      '/api/v1/photo-analyses/${submission.analysisId}/confirm',
      body: {
        if (initialDishId != null) 'dish_id': initialDishId,
        'dish_name_uz': submission.finalCandidateName,
        'weight_g': submission.finalWeightG.round().clamp(1, 3000),
        'addons': addons,
        'meal_slot': submission.mealSlotWire,
      },
    ) as Map<String, dynamic>;

    final logJson = json['food_log'];
    if (logJson is Map<String, dynamic>) {
      _lastConfirmedLog = FoodLogEntry(
        id: logJson['id'].toString(),
        nameUz: logJson['title_uz'] as String? ?? submission.finalCandidateName,
        mealSlot: MealSlot.fromWire(logJson['meal_slot'] as String?),
        weightG: (logJson['weight_g'] as num?)?.toDouble() ??
            submission.finalWeightG,
        kcal: (logJson['kcal'] as num?)?.toDouble() ?? submission.finalKcal,
        proteinG: (logJson['protein_g'] as num?)?.toDouble() ??
            submission.finalProteinG,
        fatG: (logJson['fat_g'] as num?)?.toDouble() ?? submission.finalFatG,
        carbsG:
            (logJson['carbs_g'] as num?)?.toDouble() ?? submission.finalCarbsG,
        source: FoodSource.photo,
        consumedAt: DateTime.tryParse(logJson['logged_at'] as String? ?? '') ??
            DateTime.now(),
        dishId: (logJson['dish_id'] as num?)?.toInt(),
        sourceNote: logJson['notes'] as String?,
      );
    }
  }

  PhotoCandidate _parseCandidate(Map<String, dynamic> json) {
    final dishId = (json['matched_dish_id'] as num?)?.toInt();
    return PhotoCandidate(
      nameUz: json['matched_dish_name_uz'] as String? ?? 'Taom',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.75,
      weightG: (json['estimated_weight_g'] as num?)?.toDouble() ?? 250,
      kcal: (json['estimated_kcal'] as num?)?.toDouble() ?? 350,
      proteinG: (json['protein_g'] as num?)?.toDouble() ?? 0,
      fatG: (json['fat_g'] as num?)?.toDouble() ?? 0,
      carbsG: (json['carbs_g'] as num?)?.toDouble() ?? 0,
      dishId: dishId,
      isEstimateFromDb: dishId != null,
    );
  }
}
