import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../profile/models/profile_models.dart';
import '../models/chat_models.dart';

class AiMemoryScreen extends StatefulWidget {
  const AiMemoryScreen({super.key});

  @override
  State<AiMemoryScreen> createState() => _AiMemoryScreenState();
}

class _AiMemoryScreenState extends State<AiMemoryScreen> {
  int _userId = 0;
  List<AiMemoryItem> _memories = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _load() {
    if (!mounted) return;
    final scope = AppScope.read(context);
    final userId = scope.session.user?.id ?? 0;
    final memories = userId == 0
        ? const <AiMemoryItem>[]
        : scope.dependencies.aiMemoryStore.readMemories(userId);
    setState(() {
      _userId = userId;
      _memories = memories;
    });
  }

  String _categoryLabel(AppLocalizations l10n, AiMemoryCategory category) {
    return switch (category) {
      AiMemoryCategory.dislike => l10n.aiMemoryCategoryDislike,
      AiMemoryCategory.like => l10n.aiMemoryCategoryLike,
      AiMemoryCategory.allergy => l10n.aiMemoryCategoryAllergy,
      AiMemoryCategory.dietHabit => l10n.aiMemoryCategoryDietHabit,
      AiMemoryCategory.healthFact => l10n.aiMemoryCategoryHealthFact,
      AiMemoryCategory.general => l10n.aiMemoryCategoryGeneral,
    };
  }

  Future<void> _addOrEdit([AiMemoryItem? existing]) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: existing?.content ?? '');
    var selectedCategory = existing?.category ?? AiMemoryCategory.general;
    final result = await showDialog<_MemoryEditResult>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? l10n.aiMemoryAdd : l10n.aiMemoryEditTitle,
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: controller,
                  autofocus: true,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: InputDecoration(hintText: l10n.aiMemoryHint),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<AiMemoryCategory>(
                  value: selectedCategory,
                  decoration: InputDecoration(
                    labelText: l10n.aiMemoryCategory,
                  ),
                  items: AiMemoryCategory.values
                      .map(
                        (category) => DropdownMenuItem<AiMemoryCategory>(
                          value: category,
                          child: Text(_categoryLabel(l10n, category)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedCategory = value);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                final text = controller.text.trim();
                if (text.isEmpty) return;
                Navigator.of(dialogContext).pop(
                  _MemoryEditResult(content: text, category: selectedCategory),
                );
              },
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (result == null || !mounted || _userId == 0) return;
    final store = AppScope.read(context).dependencies.aiMemoryStore;
    if (existing == null) {
      await store.addMemory(
        _userId,
        content: result.content,
        category: result.category,
      );
    } else {
      await store.updateMemory(
        _userId,
        id: existing.id,
        content: result.content,
        category: result.category,
      );
    }
    if (!mounted) return;
    _load();
    showAppSnackBar(
      context,
      existing == null ? l10n.aiMemorySavedToast : l10n.aiMemoryUpdatedToast,
    );
  }

  Future<void> _delete(AiMemoryItem item) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.aiMemoryDeleteTitle),
        content: Text(item.content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _userId == 0) return;
    await AppScope.read(context)
        .dependencies
        .aiMemoryStore
        .deleteMemory(_userId, item.id);
    if (!mounted) return;
    _load();
    showAppSnackBar(context, l10n.aiMemoryDeletedToast);
  }

  List<String> _profileSummary(AppLocalizations l10n) {
    final profile = AppScope.read(context).session.profile;
    if (profile == null) return const [];
    final goal = switch (profile.goal) {
      NutritionGoal.lose => l10n.goalLose,
      NutritionGoal.maintain => l10n.goalMaintain,
      NutritionGoal.gain => l10n.goalGain,
    };
    return [
      '${l10n.goalLabel}: $goal',
      '${l10n.dailyKcal}: ${formatInt(profile.effectiveTargetKcal)} kcal · '
          '${l10n.protein} ${profile.effectiveProteinG} g · '
          '${l10n.fat} ${profile.effectiveFatG} g · '
          '${l10n.carbs} ${profile.effectiveCarbsG} g · '
          '${l10n.dailyWater} ${formatInt(profile.effectiveWaterMl)} ml',
      if (profile.allergies.isNotEmpty)
        '${l10n.allergiesLabel}: ${profile.allergies.join(', ')}',
      if (profile.dislikedFoods.isNotEmpty)
        '${l10n.dislikedLabel}: ${profile.dislikedFoods.join(', ')}',
      if (profile.healthNotes.trim().isNotEmpty)
        '${l10n.healthNotesLabel}: ${profile.healthNotes.trim()}',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final summary = _profileSummary(l10n);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.aiMemoryTitle),
        actions: [
          IconButton(
            tooltip: l10n.aiMemoryAdd,
            onPressed: () => _addOrEdit(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: context.colors.primaryContainer,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: context.colors.primary.withValues(alpha: 0.20),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.psychology_alt_rounded,
                  color: context.colors.primary,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.aiMemoryIntro,
                    style: text.bodySmall?.copyWith(
                      color: context.colors.onPrimaryContainer,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 16),
            SectionHeader(title: l10n.aiMemoryProfileSummaryTitle),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary
                      .map(
                        (line) => Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Icon(
                                  Icons.circle,
                                  size: 6,
                                  color: context.colors.secondary,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  line,
                                  style: text.bodyMedium?.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SectionHeader(title: l10n.aiMemorySavedTitle(_memories.length)),
          if (_memories.isEmpty)
            AppEmptyState(
              icon: Icons.auto_awesome_outlined,
              title: l10n.aiMemoryEmptyTitle,
              message: l10n.aiMemoryEmptyMessage,
              actionLabel: l10n.aiMemoryAdd,
              onAction: () => _addOrEdit(),
            )
          else
            ..._memories.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AppPill(
                                label: _categoryLabel(l10n, item.category),
                                background: context.colors.primaryContainer,
                                foreground: context.colors.primary,
                              ),
                              const SizedBox(height: 6),
                              Text(item.content, style: text.bodyMedium),
                              const SizedBox(height: 4),
                              Text(
                                l10n.aiMemoryUpdatedOn(
                                  formatShortDate(item.updatedAt),
                                ),
                                style: text.labelSmall?.copyWith(
                                  color: context.nutri.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _addOrEdit(item);
                            } else if (value == 'delete') {
                              _delete(item);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  const Icon(Icons.edit_outlined, size: 18),
                                  const SizedBox(width: 8),
                                  Text(l10n.edit),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(l10n.delete),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addOrEdit(),
        backgroundColor: context.colors.primary,
        foregroundColor: context.colors.onPrimary,
        icon: const Icon(Icons.add_rounded),
        label: Text(l10n.aiMemoryAdd),
      ),
    );
  }
}

class _MemoryEditResult {
  const _MemoryEditResult({required this.content, required this.category});

  final String content;
  final AiMemoryCategory category;
}
