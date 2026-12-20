import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/chat_models.dart';

class AiMemoryScreen extends StatefulWidget {
  const AiMemoryScreen({super.key});

  @override
  State<AiMemoryScreen> createState() => _AiMemoryScreenState();
}

class _AiMemoryScreenState extends State<AiMemoryScreen> {
  AiMemoryPayload? _payload;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data =
          await AppScope.read(context).dependencies.chatRepository.getMemory();
      if (!mounted) return;
      setState(() {
        _payload = data;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  Future<void> _addOrEdit([AiMemoryItem? existing]) async {
    final l10n = context.l10n;
    final controller = TextEditingController(text: existing?.content ?? '');
    final saved = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(existing == null ? "Xotira qo'shish" : "Xotirani tahrirlash"),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 4,
          maxLength: 500,
          decoration: const InputDecoration(
            hintText:
                "Masalan: Kechqurun 20:00 dan keyin shirinlik va non yemayman",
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
              Navigator.of(dialogContext).pop(text);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
    controller.dispose();
    if (saved == null || saved.isEmpty || !mounted) return;
    try {
      final repo = AppScope.read(context).dependencies.chatRepository;
      if (existing == null) {
        await repo.addMemory(saved);
      } else {
        await repo.updateMemory(existing.id, saved);
      }
      if (!mounted) return;
      showAppSnackBar(
        context,
        existing == null ? "Xotira saqlandi" : "Xotira yangilandi",
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _delete(AiMemoryItem item) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Xotirani o'chirish"),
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
    if (confirmed != true || !mounted) return;
    try {
      await AppScope.read(context)
          .dependencies
          .chatRepository
          .deleteMemory(item.id);
      if (!mounted) return;
      showAppSnackBar(context, "Xotira o'chirildi");
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  List<String> _fallbackProfileSummary() {
    final profile = AppScope.read(context).session.profile;
    if (profile == null) return const [];
    final goal = switch (profile.goal.wire) {
      'lose' => "Vazn yo'qotish",
      'gain' => 'Vazn olish',
      _ => 'Vaznni saqlash',
    };
    return [
      'Maqsad: $goal',
      "Kunlik me'yor: ${formatInt(profile.effectiveTargetKcal)} kcal "
          '(O ${profile.effectiveProteinG} g, Y ${profile.effectiveFatG} g, '
          'U ${profile.effectiveCarbsG} g, Suv ${formatMl(profile.effectiveWaterMl)})',
      if (profile.allergies.isNotEmpty)
        "Allergiyalar: ${profile.allergies.join(', ')}",
      if (profile.dislikedFoods.isNotEmpty)
        "Yoqtirmaydigan taomlar: ${profile.dislikedFoods.join(', ')}",
      if (profile.medications.trim().isNotEmpty)
        'Dorilar: ${profile.medications.trim()}',
      if (profile.healthNotes.trim().isNotEmpty)
        "Salomatlik qaydlari: ${profile.healthNotes.trim()}",
    ];
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final payload = _payload;
    final summary = (payload?.summaryLines.isNotEmpty ?? false)
        ? payload!.summaryLines
        : _fallbackProfileSummary();
    final memories = payload?.memories ?? const <AiMemoryItem>[];

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('AI xotira'),
        actions: [
          IconButton(
            tooltip: "Qo'shish",
            onPressed: _loading || _error != null ? null : () => _addOrEdit(),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const CardSkeletonList(count: 4)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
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
                                "AI maslahatchi siz bilan suhbatlashganda quyidagi ma'lumotlar va "
                                "saqlangan qaydlaringizni doim yodda tutadi.",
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
                        const SectionHeader(title: "Avtomatik ma'lumotlar"),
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                      SectionHeader(
                        title: 'Saqlangan qaydlar (${memories.length})',
                      ),
                      if (memories.isEmpty)
                        AppEmptyState(
                          icon: Icons.auto_awesome_outlined,
                          title: "Hozircha shaxsiy qaydlar yo'q",
                          message:
                              "Odatlaringiz, afzalliklaringiz yoki eslatmalarni qo'shing.",
                          actionLabel: "Qayd qo'shish",
                          onAction: () => _addOrEdit(),
                        )
                      else
                        ...memories.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  6,
                                  12,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.content,
                                            style: text.bodyMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            formatShortDate(item.updatedAt),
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
                                              const Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(context.l10n.edit),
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
                                              Text(context.l10n.delete),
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
                ),
      floatingActionButton: _loading || _error != null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _addOrEdit(),
              backgroundColor: context.colors.primary,
              foregroundColor: context.colors.onPrimary,
              icon: const Icon(Icons.add_rounded),
              label: const Text("Qo'shish"),
            ),
    );
  }
}
