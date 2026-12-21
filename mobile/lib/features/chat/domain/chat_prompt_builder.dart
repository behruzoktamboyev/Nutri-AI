import 'dart:async';
import 'dart:math' as math;

import '../../../app/app_dependencies.dart';
import '../../../core/utils/formatters.dart';
import '../../diary/models/diary_models.dart';
import '../../profile/models/profile_models.dart';
import '../models/chat_models.dart';
import 'ai_language.dart';

class DailyIntakeMeal {
  const DailyIntakeMeal({
    required this.slot,
    required this.name,
    required this.grams,
    required this.kcal,
  });

  final String slot;
  final String name;
  final double grams;
  final double kcal;
}

class DailyIntakeSnapshot {
  const DailyIntakeSnapshot({
    required this.date,
    required this.consumedKcal,
    required this.targetKcal,
    required this.remainingKcal,
    required this.consumedProtein,
    required this.targetProtein,
    required this.consumedFat,
    required this.targetFat,
    required this.consumedCarbs,
    required this.targetCarbs,
    required this.waterMl,
    required this.waterTargetMl,
    required this.meals,
  });

  final DateTime date;
  final double consumedKcal;
  final double targetKcal;
  final double remainingKcal;
  final double consumedProtein;
  final double targetProtein;
  final double consumedFat;
  final double targetFat;
  final double consumedCarbs;
  final double targetCarbs;
  final int waterMl;
  final int waterTargetMl;
  final List<DailyIntakeMeal> meals;

  String toPromptText() {
    final buffer = StringBuffer()
      ..writeln('Date: ${isoDate(date)}')
      ..writeln(
        'Calories: consumed ${consumedKcal.round()} / goal ${targetKcal.round()} kcal; '
        'remaining ${remainingKcal.round()} kcal',
      )
      ..writeln(
        'Protein: consumed ${consumedProtein.round()} / goal ${targetProtein.round()} g',
      )
      ..writeln(
          'Fat: consumed ${consumedFat.round()} / goal ${targetFat.round()} g')
      ..writeln(
        'Carbs: consumed ${consumedCarbs.round()} / goal ${targetCarbs.round()} g',
      )
      ..writeln('Water: consumed $waterMl / goal $waterTargetMl ml')
      ..writeln('Logged meals (${meals.length}):');
    if (meals.isEmpty) {
      buffer.writeln('- none');
    } else {
      for (final meal in meals.take(30)) {
        buffer.writeln(
          '- ${meal.slot}: ${meal.name} (${meal.grams.round()} g, ${meal.kcal.round()} kcal)',
        );
      }
    }
    return buffer.toString().trim();
  }
}

abstract final class ChatPromptBuilder {
  static const int _maxPromptLength = 1900;

  static Future<DailyIntakeSnapshot> buildTodaySnapshot({
    required AppDependencies deps,
    required int? userId,
    required UserProfile? profile,
    required ProfileProgress? progress,
    DateTime? now,
  }) async {
    final today = dateOnly(now ?? DateTime.now());
    var diary = userId == null ? null : deps.cache.readDiary(userId, today);
    var waterMl = progress?.todayWaterMl ?? 0;
    var waterTargetMl =
        progress?.targetWaterMl ?? profile?.effectiveWaterMl ?? 0;

    final fresh = await Future.wait<Object?>([
      _fetchDiary(deps, today),
      _fetchWater(deps, today),
    ]);
    final freshDiary = fresh[0] as DailyDiary?;
    final freshWater = fresh[1] as WaterSummary?;
    if (freshDiary != null) {
      diary = freshDiary;
      if (userId != null) {
        await deps.cache.writeDiary(userId, freshDiary);
      }
    }
    if (freshWater != null) {
      waterMl = freshWater.totalMl;
      waterTargetMl = freshWater.targetMl;
    }

    final consumedKcal = diary?.consumedKcal ?? 0;
    final targetKcal = (profile?.effectiveTargetKcal ?? 2000).toDouble();
    final meals = <DailyIntakeMeal>[
      if (diary != null)
        for (final entry in diary.entries)
          DailyIntakeMeal(
            slot: entry.mealSlot.wire,
            name: entry.nameUz,
            grams: entry.weightG,
            kcal: entry.kcal,
          ),
    ];
    return DailyIntakeSnapshot(
      date: today,
      consumedKcal: consumedKcal.toDouble(),
      targetKcal: targetKcal,
      remainingKcal: math.max(0, targetKcal - consumedKcal).toDouble(),
      consumedProtein: (diary?.consumedProtein ?? 0).toDouble(),
      targetProtein: (profile?.effectiveProteinG ?? 120).toDouble(),
      consumedFat: (diary?.consumedFat ?? 0).toDouble(),
      targetFat: (profile?.effectiveFatG ?? 70).toDouble(),
      consumedCarbs: (diary?.consumedCarbs ?? 0).toDouble(),
      targetCarbs: (profile?.effectiveCarbsG ?? 250).toDouble(),
      waterMl: waterMl,
      waterTargetMl: waterTargetMl,
      meals: meals,
    );
  }

  static Future<DailyDiary?> _fetchDiary(
    AppDependencies deps,
    DateTime date,
  ) async {
    try {
      return await deps.diaryRepository
          .getDiary(date)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return null;
    }
  }

  static Future<WaterSummary?> _fetchWater(
    AppDependencies deps,
    DateTime date,
  ) async {
    try {
      return await deps.profileRepository
          .getWaterSummary(date: date)
          .timeout(const Duration(seconds: 4));
    } catch (_) {
      return null;
    }
  }

  static String formatMemoryBlock(List<AiMemoryItem> memories) {
    if (memories.isEmpty) return '';
    final sorted = [...memories]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final buffer = StringBuffer('[LOCAL_USER_MEMORY]\n');
    var used = 0;
    for (final memory in sorted) {
      final line = '- (${memory.category.wire}) ${memory.content}';
      if (used + line.length > 900) break;
      buffer.writeln(line);
      used += line.length;
    }
    return buffer.toString().trim();
  }

  static String buildChatPrompt({
    required String languageCode,
    required String userMessage,
    required List<AiMemoryItem> memories,
    DailyIntakeSnapshot? snapshot,
  }) {
    final memoryBlock = formatMemoryBlock(memories);
    var snapshotBlock = snapshot == null
        ? ''
        : '[TODAY_INTAKE_SNAPSHOT]\n${snapshot.toPromptText()}';
    final userBlock = '[USER_MESSAGE]\n$userMessage';
    final rule = '[SYSTEM_LANGUAGE_RULE]\n'
        '${AiLanguage.strictRule(languageCode)}\n'
        '[/SYSTEM_LANGUAGE_RULE]';

    String compose(String memory, String snapshot) {
      final parts = <String>[
        rule,
        if (snapshot.trim().isNotEmpty) snapshot.trim(),
        if (memory.trim().isNotEmpty) memory.trim(),
        userBlock,
      ];
      return parts.join('\n\n');
    }

    var prompt = compose(memoryBlock, snapshotBlock);
    if (prompt.length <= _maxPromptLength) return prompt;

    // Preserve the language rule and user message; compact context as needed.
    snapshotBlock = _trimBlock(snapshotBlock, 650);
    prompt = compose(memoryBlock, snapshotBlock);
    if (prompt.length <= _maxPromptLength) return prompt;

    final remainingForContext =
        _maxPromptLength - rule.length - userBlock.length - 6;
    final half = math.max(0, remainingForContext ~/ 2);
    final compactMemory = _trimBlock(memoryBlock, half);
    final compactSnapshot = _trimBlock(
      snapshotBlock,
      math.max(0, remainingForContext - compactMemory.length),
    );
    prompt = compose(compactMemory, compactSnapshot);
    if (prompt.length <= _maxPromptLength) return prompt;
    return compose('', '');
  }

  static String _trimBlock(String block, int maxChars) {
    if (block.length <= maxChars) return block;
    if (maxChars <= 0) return '';
    final lines = block.split('\n');
    final kept = <String>[];
    var used = 0;
    for (final line in lines) {
      if (used + line.length + 1 > maxChars) break;
      kept.add(line);
      used += line.length + 1;
    }
    final result = kept.join('\n').trim();
    if (result.isNotEmpty) return result;
    return block.substring(0, math.min(block.length, maxChars));
  }

  static String buildWithLocalMemories({
    required String languageCode,
    required String prompt,
    required List<AiMemoryItem> memories,
  }) {
    final memoryBlock = formatMemoryBlock(memories);
    if (memoryBlock.isEmpty) {
      return AiLanguage.wrapPrompt(languageCode, prompt);
    }
    var wrapped = AiLanguage.wrapPrompt(
      languageCode,
      '$memoryBlock\n\n$prompt',
    );
    if (wrapped.length <= _maxPromptLength) return wrapped;
    final wrapperLength = AiLanguage.wrapPrompt(languageCode, '').length;
    final allowance = math.max(
      0,
      _maxPromptLength - wrapperLength - prompt.length - 4,
    );
    final trimmed = _trimBlock(memoryBlock, allowance);
    wrapped = AiLanguage.wrapPrompt(
      languageCode,
      trimmed.isEmpty ? prompt : '$trimmed\n\n$prompt',
    );
    if (wrapped.length <= _maxPromptLength) return wrapped;
    final base = AiLanguage.wrapPrompt(languageCode, prompt);
    return base.length <= _maxPromptLength
        ? base
        : base.substring(0, _maxPromptLength);
  }
}
