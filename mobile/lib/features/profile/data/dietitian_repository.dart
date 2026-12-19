import '../../../core/mock/mock_store.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../models/dietitian_models.dart';

abstract class DietitianRepository {
  Future<List<Dietitian>> listDietitians();
  Future<List<ConsentGrant>> listConsents(int userId);
  Future<bool> hasConsent({required int userId, required int dietitianId});
  Future<ConsentGrant> grantConsent({
    required int userId,
    required int dietitianId,
  });
  Future<void> revokeConsent({
    required int userId,
    required int dietitianId,
  });
  Future<List<Consultation>> listConsultations({int? userId});
  Future<Consultation> bookConsultation({
    required int userId,
    required int dietitianId,
    required DateTime scheduledAt,
    String? note,
  });
  Future<Consultation> completeConsultation(String id);
  Future<Consultation> cancelConsultation(String id);
  Future<List<DietitianClientDetail>> listClients();
  Future<void> sendPersonalPlan({
    required int userId,
    required String title,
    required int daysCount,
    required List<String> meals,
  });
}

/// Mock dietitian/consultation backend until BE publishes those endpoints.
class MockDietitianRepository implements DietitianRepository {
  MockDietitianRepository(this._store) {
    _seed();
  }

  final MockStore _store;

  static const List<Dietitian> _dietitians = [
    Dietitian(
      id: 1,
      nameUz: 'Dr. Malika Yusupova',
      specialtyUz: 'Klinik dietolog',
      bioUz:
          '10 yillik tajriba. Vazn boshqarish, insulin qarshiligi va '
          'yurak-qon tomir profilaktikasi bo\'yicha maslahat beradi.',
      priceUzs: 120000,
      experienceYears: 10,
    ),
    Dietitian(
      id: 2,
      nameUz: 'Dr. Azizbek Rahimov',
      specialtyUz: 'Sport dietologi',
      bioUz:
          'Oqsilga boy ratsion, mashg\'ulot oldi va keyingi ovqatlanish '
          'hamda tana tarkibini yaxshilash rejalari.',
      priceUzs: 100000,
      experienceYears: 6,
    ),
    Dietitian(
      id: 3,
      nameUz: 'Dr. Nodira Allamuratova',
      specialtyUz: 'Oila va bolalar ovqatlanishi',
      bioUz:
          'Homiladorlik davri, emizikli onalar va bolalar uchun '
          'xavfsiz, mahalliy mahsulotlarga asoslangan ratsion.',
      priceUzs: 140000,
      experienceYears: 8,
    ),
  ];

  final Map<int, Map<int, DateTime>> _consents = {};
  final List<Consultation> _consultations = [];
  final Map<int, List<PersonalPlanSummary>> _plans = {};
  int _nextId = 1;

  void _seed() {
    final now = DateTime.now();
    _consents[2] = {1: now.subtract(const Duration(days: 6))};
    _consents[3] = {1: now.subtract(const Duration(days: 3))};
    final tomorrow = dateOnly(now).add(const Duration(days: 1));
    _consultations.addAll([
      Consultation(
        id: 'cons-${_nextId++}',
        userId: 2,
        clientName: 'Dilnoza Karimova',
        dietitianId: 1,
        dietitianName: 'Dr. Malika Yusupova',
        scheduledAt: tomorrow.add(const Duration(hours: 10)),
        status: ConsultationStatus.upcoming,
        note: 'Haftalik ratsionni ko\'rib chiqish',
      ),
      Consultation(
        id: 'cons-${_nextId++}',
        userId: 3,
        clientName: 'Jasur Toshmatov',
        dietitianId: 1,
        dietitianName: 'Dr. Malika Yusupova',
        scheduledAt: tomorrow
            .add(const Duration(days: 1, hours: 15)),
        status: ConsultationStatus.upcoming,
        note: 'Tushlik tushumini sozlash',
      ),
      Consultation(
        id: 'cons-${_nextId++}',
        userId: 2,
        clientName: 'Dilnoza Karimova',
        dietitianId: 1,
        dietitianName: 'Dr. Malika Yusupova',
        scheduledAt: now.subtract(const Duration(days: 7, hours: 2)),
        status: ConsultationStatus.completed,
        note: 'Boshlang\'ich baholash',
      ),
    ]);
    _plans[2] = [
      PersonalPlanSummary(
        id: 'pp-${_nextId++}',
        userId: 2,
        title: 'Kuzgi vazn boshqarish rejasi',
        daysCount: 7,
        meals: const [
          'Nonushta: Sutli bo\'tqa 280 g',
          'Tushlik: Osh (Palov) 240 g + Achichuk 150 g',
          'Kechki ovqat: Tovuq gril 200 g + Bug\'doyli salat',
        ],
        sentAt: now.subtract(const Duration(days: 3)),
      ),
    ];
  }

  Dietitian _dietitianById(int id) {
    return _dietitians.firstWhere(
      (item) => item.id == id,
      orElse: () => _dietitians.first,
    );
  }

  Future<void> _tick([int ms = 120]) =>
      Future<void>.delayed(Duration(milliseconds: ms));

  @override
  Future<List<Dietitian>> listDietitians() async {
    await _tick();
    return _dietitians;
  }

  @override
  Future<List<ConsentGrant>> listConsents(int userId) async {
    await _tick();
    final map = _consents[userId] ?? const <int, DateTime>{};
    final grants = map.entries
        .map(
          (entry) => ConsentGrant(
            userId: userId,
            dietitianId: entry.key,
            dietitianName: _dietitianById(entry.key).nameUz,
            grantedAt: entry.value,
          ),
        )
        .toList();
    grants.sort((a, b) => b.grantedAt.compareTo(a.grantedAt));
    return grants;
  }

  @override
  Future<bool> hasConsent({
    required int userId,
    required int dietitianId,
  }) async {
    return _consents[userId]?.containsKey(dietitianId) ?? false;
  }

  @override
  Future<ConsentGrant> grantConsent({
    required int userId,
    required int dietitianId,
  }) async {
    await _tick(200);
    final dietitian = _dietitianById(dietitianId);
    final now = DateTime.now();
    _consents.putIfAbsent(userId, () => {})[dietitianId] = now;
    return ConsentGrant(
      userId: userId,
      dietitianId: dietitianId,
      dietitianName: dietitian.nameUz,
      grantedAt: now,
    );
  }

  @override
  Future<void> revokeConsent({
    required int userId,
    required int dietitianId,
  }) async {
    await _tick(200);
    _consents[userId]?.remove(dietitianId);
  }

  @override
  Future<List<Consultation>> listConsultations({int? userId}) async {
    await _tick();
    final list = _consultations
        .where((item) => userId == null || item.userId == userId)
        .toList();
    list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  @override
  Future<Consultation> bookConsultation({
    required int userId,
    required int dietitianId,
    required DateTime scheduledAt,
    String? note,
  }) async {
    await _tick(300);
    if (!(_consents[userId]?.containsKey(dietitianId) ?? false)) {
      throw const ApiException(
        code: 'CONSENT_REQUIRED',
        message: 'Avval rozilikni tasdiqlang.',
        statusCode: 403,
      );
    }
    final dietitian = _dietitianById(dietitianId);
    final user = _store.users[userId];
    final consultation = Consultation(
      id: 'cons-${_nextId++}',
      userId: userId,
      clientName: user?.displayName ?? '',
      dietitianId: dietitianId,
      dietitianName: dietitian.nameUz,
      scheduledAt: scheduledAt,
      status: ConsultationStatus.upcoming,
      note: note?.trim().isEmpty ?? true ? null : note!.trim(),
    );
    _consultations.add(consultation);
    return consultation;
  }

  @override
  Future<Consultation> completeConsultation(String id) async {
    await _tick(200);
    final index = _consultations.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Konsultatsiya topilmadi.',
        statusCode: 404,
      );
    }
    final updated =
        _consultations[index].copyWith(status: ConsultationStatus.completed);
    _consultations[index] = updated;
    return updated;
  }

  @override
  Future<Consultation> cancelConsultation(String id) async {
    await _tick(200);
    final index = _consultations.indexWhere((item) => item.id == id);
    if (index == -1) {
      throw const ApiException(
        code: 'NOT_FOUND',
        message: 'Konsultatsiya topilmadi.',
        statusCode: 404,
      );
    }
    final updated =
        _consultations[index].copyWith(status: ConsultationStatus.cancelled);
    _consultations[index] = updated;
    return updated;
  }

  @override
  Future<List<DietitianClientDetail>> listClients() async {
    await _tick(180);
    final result = <DietitianClientDetail>[];
    final userIds = _consents.keys.toList()..sort();
    for (final userId in userIds) {
      if (!(_consents[userId]?.containsKey(1) ?? false)) continue;
      final detail = _buildClient(userId);
      if (detail != null) result.add(detail);
    }
    return result;
  }

  DietitianClientDetail? _buildClient(int userId) {
    final profile = _store.profiles[userId];
    final user = _store.users[userId];
    if (profile == null || user == null) return null;
    final target = profile.effectiveTargetKcal;
    final history = _store.diaryHistory(userId, 7, target);
    final loggedDays = history.where((day) => day.hasEntries).toList();
    final adherent = loggedDays.where((day) {
      final delta = (day.kcal - target).abs();
      return delta <= target * 0.15;
    }).length;
    final adherence = history.isEmpty
        ? 0
        : ((adherent / history.length) * 100).round().clamp(0, 100);
    final weights = [...?_store.weights[userId]]
      ..sort((a, b) => a.loggedDate.compareTo(b.loggedDate));
    final diary = _store.diaryFor(userId, dateOnly(DateTime.now()));
    return DietitianClientDetail(
      userId: userId,
      fullName: user.displayName,
      goal: profile.goal,
      targetKcal: profile.effectiveTargetKcal,
      targetProteinG: profile.effectiveProteinG,
      targetFatG: profile.effectiveFatG,
      targetCarbsG: profile.effectiveCarbsG,
      currentWeightKg: profile.currentWeightKg,
      targetWeightKg: profile.targetWeightKg,
      weightHistory: weights,
      adherencePercent: adherence,
      diaryEntries: diary.entries,
      plans: List.unmodifiable(_plans[userId] ?? const []),
      allergies: profile.allergies,
    );
  }

  @override
  Future<void> sendPersonalPlan({
    required int userId,
    required String title,
    required int daysCount,
    required List<String> meals,
  }) async {
    await _tick(300);
    if (title.trim().isEmpty || meals.isEmpty) {
      throw const ApiException(
        code: 'VALIDATION_ERROR',
        message: 'Reja nomi va taomlarni to\'ldiring.',
        statusCode: 422,
      );
    }
    final plan = PersonalPlanSummary(
      id: 'pp-${_nextId++}',
      userId: userId,
      title: title.trim(),
      daysCount: daysCount,
      meals: List.unmodifiable(meals),
      sentAt: DateTime.now(),
    );
    _plans.putIfAbsent(userId, () => []).insert(0, plan);
  }
}
