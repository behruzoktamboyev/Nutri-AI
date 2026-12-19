import '../../../core/network/api_exception.dart';
import '../../diary/models/diary_models.dart';
import '../models/dietitian_models.dart';
import '../models/profile_models.dart';
import 'dietitian_repository.dart';

class ApiDietitianRepository implements DietitianRepository {
  ApiDietitianRepository(this._client);

  final ApiClient _client;
  final Map<int, Dietitian> _dietitiansCache = {};

  @override
  Future<List<Dietitian>> listDietitians() async {
    final json = await _client.get(
      '/api/v1/dietitians',
      authenticated: false,
    );
    final list = (json as List)
        .whereType<Map<String, dynamic>>()
        .map((d) {
          final model = Dietitian(
            id: (d['id'] as num).toInt(),
            nameUz: d['full_name'] as String? ?? 'Dietolog',
            specialtyUz: d['specialty_uz'] as String? ?? '',
            bioUz: d['bio_uz'] as String? ?? '',
            priceUzs: (d['consultation_price_uzs'] as num?)?.toInt() ?? 120000,
            experienceYears: (d['experience_years'] as num?)?.toInt() ?? 5,
          );
          _dietitiansCache[model.id] = model;
          return model;
        })
        .toList();
    return list;
  }

  @override
  Future<List<ConsentGrant>> listConsents(int userId) async {
    if (_dietitiansCache.isEmpty) {
      await listDietitians();
    }
    final json = await _client.get('/api/v1/dietitians/consents/me');
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .where((c) =>
            (c['grantee_type'] as String?) == 'dietitian' &&
            (c['is_active'] as bool? ?? false))
        .map((c) {
          final dId = (c['grantee_id'] as num).toInt();
          return ConsentGrant(
            userId: (c['client_user_id'] as num?)?.toInt() ?? userId,
            dietitianId: dId,
            dietitianName: _dietitiansCache[dId]?.nameUz ?? 'Dietolog',
            grantedAt: DateTime.tryParse(c['granted_at'] as String? ?? '') ??
                DateTime.now(),
          );
        })
        .toList();
  }

  @override
  Future<bool> hasConsent({
    required int userId,
    required int dietitianId,
  }) async {
    final consents = await listConsents(userId);
    return consents.any((c) => c.dietitianId == dietitianId);
  }

  @override
  Future<ConsentGrant> grantConsent({
    required int userId,
    required int dietitianId,
  }) async {
    if (_dietitiansCache.isEmpty) {
      await listDietitians();
    }
    final json = await _client.post(
      '/api/v1/dietitians/$dietitianId/consent',
      body: {
        'share_biometrics': true,
        'share_food_logs': true,
        'share_weight_logs': true,
      },
    ) as Map<String, dynamic>;
    return ConsentGrant(
      userId: (json['client_user_id'] as num?)?.toInt() ?? userId,
      dietitianId: dietitianId,
      dietitianName: _dietitiansCache[dietitianId]?.nameUz ?? 'Dietolog',
      grantedAt: DateTime.tryParse(json['granted_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  @override
  Future<void> revokeConsent({
    required int userId,
    required int dietitianId,
  }) async {
    await _client.delete('/api/v1/dietitians/$dietitianId/consent');
  }

  @override
  Future<List<Consultation>> listConsultations({int? userId}) async {
    if (_dietitiansCache.isEmpty) {
      await listDietitians();
    }
    final path = userId != null
        ? '/api/v1/consultations/me'
        : '/api/v1/dietitian/consultations';
    final json = await _client.get(path);
    return (json as List)
        .whereType<Map<String, dynamic>>()
        .map(_parseConsultation)
        .toList();
  }

  @override
  Future<Consultation> bookConsultation({
    required int userId,
    required int dietitianId,
    required DateTime scheduledAt,
    String? note,
  }) async {
    if (_dietitiansCache.isEmpty) {
      await listDietitians();
    }
    final topic = (note == null || note.trim().length < 3)
        ? 'Shaxsiy ovqatlanish konsultatsiyasi'
        : note.trim();
    final json = await _client.post(
      '/api/v1/consultations',
      body: {
        'dietitian_id': dietitianId,
        'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        'topic_uz': topic,
        'payment_method': 'payme',
      },
    ) as Map<String, dynamic>;
    return _parseConsultation(
      json['consultation'] as Map<String, dynamic>,
    );
  }

  @override
  Future<Consultation> completeConsultation(String id) async {
    final list = await listConsultations();
    return list.firstWhere((c) => c.id == id);
  }

  @override
  Future<Consultation> cancelConsultation(String id) async {
    final list = await listConsultations();
    return list.firstWhere((c) => c.id == id);
  }

  @override
  Future<List<DietitianClientDetail>> listClients() async {
    final consents = await _client.get('/api/v1/dietitian/clients') as List;
    final details = <DietitianClientDetail>[];
    for (final c in consents.whereType<Map<String, dynamic>>()) {
      final clientId = (c['client_user_id'] as num?)?.toInt();
      if (clientId == null) continue;
      final s = await _client.get('/api/v1/dietitian/clients/$clientId/summary')
          as Map<String, dynamic>;
      final profileJson = s['profile'] as Map<String, dynamic>?;
      final weightsJson = (s['weight_history'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();
      final logsJson = (s['recent_food_logs'] as List? ?? const [])
          .whereType<Map<String, dynamic>>();

      details.add(
        DietitianClientDetail(
          userId: clientId,
          fullName: s['full_name'] as String? ?? 'Mijoz #$clientId',
          goal: NutritionGoal.fromWire(profileJson?['goal'] as String?),
          targetKcal: (profileJson?['effective_target_kcal'] as num?)?.toInt() ??
              2000,
          targetProteinG:
              (profileJson?['effective_protein_g'] as num?)?.toInt() ?? 110,
          targetFatG:
              (profileJson?['effective_fat_g'] as num?)?.toInt() ?? 60,
          targetCarbsG:
              (profileJson?['effective_carbs_g'] as num?)?.toInt() ?? 240,
          currentWeightKg:
              (profileJson?['current_weight_kg'] as num?)?.toDouble() ?? 70,
          targetWeightKg:
              (profileJson?['target_weight_kg'] as num?)?.toDouble() ?? 65,
          weightHistory: weightsJson.map(WeightLog.fromJson).toList(),
          adherencePercent:
              ((s['adherence_7d_pct'] as num?)?.round() ?? 0).clamp(0, 100),
          diaryEntries: logsJson
              .map(
                (l) => FoodLogEntry(
                  id: l['id'].toString(),
                  nameUz: l['title_uz'] as String? ?? 'Taom',
                  mealSlot: MealSlot.fromWire(l['meal_slot'] as String?),
                  weightG: (l['weight_g'] as num?)?.toDouble() ?? 100,
                  kcal: (l['kcal'] as num?)?.toDouble() ?? 0,
                  proteinG: (l['protein_g'] as num?)?.toDouble() ?? 0,
                  fatG: (l['fat_g'] as num?)?.toDouble() ?? 0,
                  carbsG: (l['carbs_g'] as num?)?.toDouble() ?? 0,
                  source: FoodSource.manual,
                  consumedAt:
                      DateTime.tryParse(l['logged_at'] as String? ?? '') ??
                          DateTime.now(),
                  dishId: (l['dish_id'] as num?)?.toInt(),
                ),
              )
              .toList(),
          plans: const [],
          allergies: (profileJson?['allergies'] as List? ?? const [])
              .map((e) => e.toString())
              .toList(),
        ),
      );
    }
    return details;
  }

  @override
  Future<void> sendPersonalPlan({
    required int userId,
    required String title,
    required int daysCount,
    required List<String> meals,
  }) async {
    final dishesJson = await _client.get(
      '/api/v1/dishes',
      authenticated: false,
      query: {'limit': 10},
    ) as Map<String, dynamic>;
    final dishItems = (dishesJson['items'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final fallbackDishId = dishItems.isNotEmpty
        ? (dishItems.first['id'] as num).toInt()
        : 1;

    final planDays = daysCount == 7 ? 7 : 1;
    final slots = const ['nonushta', 'tushlik', 'kechki_ovqat'];
    final payloadItems = <Map<String, dynamic>>[];
    for (var day = 1; day <= planDays; day++) {
      for (var i = 0; i < slots.length; i++) {
        final dId = dishItems.isNotEmpty
            ? (dishItems[(day + i) % dishItems.length]['id'] as num).toInt()
            : fallbackDishId;
        payloadItems.add({
          'day_index': day,
          'meal_slot': slots[i],
          'dish_id': dId,
          'weight_g': 300,
        });
      }
    }

    await _client.post(
      '/api/v1/dietitian/clients/$userId/meal-plan',
      body: {
        'title_uz': title.trim(),
        'days_count': planDays,
        'items': payloadItems,
      },
    );
  }

  Consultation _parseConsultation(Map<String, dynamic> json) {
    final dId = (json['dietitian_id'] as num).toInt();
    final statusWire = json['status'] as String? ?? 'scheduled';
    final status = switch (statusWire) {
      'completed' => ConsultationStatus.completed,
      'cancelled' => ConsultationStatus.cancelled,
      _ => ConsultationStatus.upcoming,
    };
    return Consultation(
      id: json['id'].toString(),
      userId: (json['client_user_id'] as num).toInt(),
      clientName: 'Mijoz #${json['client_user_id']}',
      dietitianId: dId,
      dietitianName: _dietitiansCache[dId]?.nameUz ?? 'Dietolog',
      scheduledAt: DateTime.tryParse(json['scheduled_at'] as String? ?? '') ??
          DateTime.now(),
      status: status,
      note: json['topic_uz'] as String?,
    );
  }
}
