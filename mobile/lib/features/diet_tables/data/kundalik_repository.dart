import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../models/kundalik_models.dart';

abstract class KundalikRepository {
  Future<KundalikData> getKundalik(DateTime date);
  Future<FoodCheckResult> checkFood(String query);
}

class ApiKundalikRepository implements KundalikRepository {
  ApiKundalikRepository(this._client);

  final ApiClient _client;

  @override
  Future<KundalikData> getKundalik(DateTime date) async {
    final json = await _client.get(
      '/api/v1/kundalik',
      query: {'date': isoDate(date)},
    );
    return KundalikData.fromJson(json as Map<String, dynamic>);
  }

  @override
  Future<FoodCheckResult> checkFood(String query) async {
    final json = await _client.get(
      '/api/v1/kundalik/check-food',
      query: {'q': query},
    );
    return FoodCheckResult.fromJson(json as Map<String, dynamic>);
  }
}

/// Faithful local mirror for `USE_MOCK_API=true` tests/dev only.
class MockKundalikRepository implements KundalikRepository {
  @override
  Future<KundalikData> getKundalik(DateTime date) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    const table = KundalikTableInfo(
      id: 1,
      code: 'stol_1',
      titleUz: 'Oshqozon yarasi va yuqori kislotali gastrit',
      summaryUz: "Oshqozon shilliq qavatini himoya qiluvchi yumshoq, iliq ratsion.",
      allowedMethods: ['qaynatilgan', "bug'da", 'pyure'],
      bannedMethods: ['qovurilgan', 'dudlangan'],
      clinicalNotesUz: 'Klinik tekshiruv kutilmoqda.',
      verifiedByDietitian: false,
      reviewStatus: 'pending_medical_review',
    );
    List<KundalikItem> allowItems() => const [
          KundalikItem(
            sourceRuleId: 1,
            foodNameUz: "Suli bo'tqasi",
            portionG: 200,
            kcal: 160,
            proteinG: 6,
            fatG: 3,
            carbsG: 28,
            cookingMethod: 'qaynatilgan',
            reasonTag: 'primary_table',
            reasonUz: 'Parhez stoli №1: yumshoq va iliq taom.',
            severity: 'limit',
            verified: false,
          ),
          KundalikItem(
            sourceRuleId: 2,
            foodNameUz: "Bug'da pishirilgan tovuq",
            portionG: 150,
            kcal: 190,
            proteinG: 34,
            fatG: 5,
            carbsG: 0,
            cookingMethod: "bug'da",
            reasonTag: 'primary_table',
            reasonUz: 'Parhez stoli №1: ruxsat etilgan oqsil manbasi.',
            severity: 'limit',
            verified: false,
          ),
        ];
    List<KundalikItem> avoidItems() => const [
          KundalikItem(
            sourceRuleId: 10,
            foodNameUz: 'Qovurilgan taomlar',
            cookingMethod: 'qovurilgan',
            reasonTag: 'primary_table',
            reasonUz: 'Parhez stoli №1: kislotani oshiradi va shilliq qavatni tirnaydi.',
            severity: 'hard',
            verified: false,
          ),
        ];
    const breakfast = KundalikSlot(
      key: 'breakfast',
      titleUz: 'Nonushta',
      startTime: '07:30',
      endTime: '08:30',
      canEat: [],
      limit: [],
      avoid: [],
    );
    final slots = [
      KundalikSlot(
        key: breakfast.key,
        titleUz: breakfast.titleUz,
        startTime: breakfast.startTime,
        endTime: breakfast.endTime,
        canEat: allowItems(),
        limit: const [],
        avoid: avoidItems(),
      ),
      KundalikSlot(
        key: 'lunch',
        titleUz: 'Tushlik',
        startTime: '12:30',
        endTime: '13:30',
        canEat: allowItems(),
        limit: const [],
        avoid: avoidItems(),
      ),
      KundalikSlot(
        key: 'supper',
        titleUz: 'Kechki ovqat',
        startTime: '18:30',
        endTime: '19:30',
        canEat: allowItems(),
        limit: const [],
        avoid: avoidItems(),
      ),
      KundalikSlot(
        key: 'snack_1',
        titleUz: 'Erta tamaddi',
        startTime: '10:00',
        endTime: '10:40',
        canEat: allowItems(),
        limit: const [],
        avoid: avoidItems(),
      ),
    ];
    return KundalikData(
      table: table,
      primaryTableId: 1,
      assignmentReasons: const [
        'Gastrit (kislotalilik yuqori) (faol) — Parhez stoli №1 tanlandi.',
      ],
      needsDietitianReview: false,
      reviewReasons: const [],
      targets: const {
        'target_kcal': 1700,
        'protein_g': 110,
        'fat_g': 55,
        'carbs_g': 190,
        'water_ml': 2200,
      },
      today: const {'consumed_kcal': 0, 'water_ml': 0},
      mealSlots: slots,
      noticeUz:
          "Bu ma'lumotlar umumiy axborot uchun; tibbiy tashxis yoki shifokor retseptini almashtirmaydi.",
      verifiedByDietitian: false,
      reviewStatus: 'pending_medical_review',
    );
  }

  @override
  Future<FoodCheckResult> checkFood(String query) async {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    final lower = query.toLowerCase();
    if (lower.contains('yong') || lower.contains('orox')) {
      return FoodCheckResult(
        query: query,
        matchedNameUz: "Yong'oq",
        verdict: 'forbidden',
        verdictLabelUz: 'Taqiqlanadi',
        reasons: const [
          (
            reasonTag: 'allergy',
            reasonUz: "Allergiya: Yong'oq — bu mahsulot taqiqlanadi.",
            severity: 'hard',
          ),
        ],
        tableId: 1,
      );
    }
    if (lower.contains('qovur') || lower.contains('osh') || lower.contains('palov')) {
      return const FoodCheckResult(
        query: 'osh',
        matchedNameUz: 'Choyxona palov',
        verdict: 'forbidden',
        verdictLabelUz: 'Taqiqlanadi',
        reasons: [
          (
            reasonTag: 'primary_table',
            reasonUz: 'Parhez stoli №1: yog\'li va qovurilgan taomlar cheklanadi.',
            severity: 'hard',
          ),
        ],
        tableId: 1,
      );
    }
    return FoodCheckResult(
      query: query,
      matchedNameUz: query,
      verdict: 'limited',
      verdictLabelUz: 'Cheklangan',
      reasons: const [
        (
          reasonTag: 'primary_table',
          reasonUz: "Parhez stoli №1 ro'yxatida aniq topilmadi — tarkibini tekshiring.",
          severity: 'limit',
        ),
      ],
      safePortionUz: "150 g — qaynatilgan yoki bug'da",
      tableId: 1,
    );
  }
}
