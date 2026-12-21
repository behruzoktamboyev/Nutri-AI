import 'dart:convert';

import '../../../app/session_controller.dart';
import '../../chat/domain/ai_language.dart';
import '../../chat/domain/chat_prompt_builder.dart';
import '../../chat/models/chat_models.dart';
import '../../diet_tables/models/kundalik_models.dart';
import '../../profile/models/profile_models.dart';
import 'ingredient.dart';

/// Builds the single structured Mix request sent through the existing chat
/// endpoint. No backend memory or custom endpoint is used.
abstract final class MixRequestBuilder {
  static Future<String> build({
    required SessionController session,
    required List<Ingredient> ingredients,
    required String languageCode,
    required Future<DailyIntakeSnapshot?> Function() loadSnapshot,
    required Future<KundalikData?> Function() loadKundalik,
    required List<AiMemoryItem> memories,
  }) async {
    final profile = session.profile;
    final userId = session.user?.id;
    final snapshot = await loadSnapshot();
    final kundalik = await loadKundalik();
    final lang = AiLanguage.normalize(languageCode);

    final remaining = <String, num?>{
      'kcal': snapshot?.remainingKcal.round(),
      'protein_g': snapshot == null
          ? null
          : (snapshot.targetProtein - snapshot.consumedProtein).round(),
      'fat_g': snapshot == null
          ? null
          : (snapshot.targetFat - snapshot.consumedFat).round(),
      'carbs_g': snapshot == null
          ? null
          : (snapshot.targetCarbs - snapshot.consumedCarbs).round(),
      'water_ml': snapshot == null
          ? null
          : (snapshot.waterTargetMl - snapshot.waterMl),
    };

    final payload = <String, dynamic>{
      'language': lang,
      'ingredients': ingredients
          .map(
            (item) => {
              'id': item.id,
              'slug': item.slug,
              'name_uz': item.nameUz,
              'name_ru': item.nameRu,
              'name_en': item.nameEn,
              'default_grams': item.defaultGrams,
            },
          )
          .toList(),
      'diet_table': kundalik == null
          ? null
          : {
              'id': kundalik.table.id,
              'code': kundalik.table.code,
              'title': kundalik.table.titleUz,
            },
      'remaining_targets': remaining,
      'conditions': _conditions(profile),
      'allergies': profile?.allergies ?? const <String>[],
      'dislikes': profile?.dislikedFoods ?? const <String>[],
      'local_ai_memory': memories
          .map((m) => {'category': m.category.wire, 'content': m.content})
          .toList(),
      'user_id_present': userId != null,
    };

    return '[INGREDIENTS_MIX_REQUEST]\n'
        '${const JsonEncoder.withIndent('  ').convert(payload)}\n'
        '[/INGREDIENTS_MIX_REQUEST]';
  }

  static List<String> _conditions(UserProfile? profile) {
    if (profile == null) return const [];
    final values = <String>[
      ...profile.healthConditions,
      if (profile.healthNotes.trim().isNotEmpty) profile.healthNotes.trim(),
    ];
    return values;
  }
}
