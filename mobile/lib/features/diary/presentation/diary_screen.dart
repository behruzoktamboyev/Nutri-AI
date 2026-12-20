import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/kinetic_cylinder_number.dart';
import '../../../core/widgets/nutri_progress_ring.dart';
import '../../../core/widgets/nutri_pull_to_refresh.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diet_tables/models/kundalik_models.dart';
import '../../diet_tables/presentation/kundalik_guidance_panel.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../models/diary_models.dart';
import 'diary_history_screen.dart';
import 'quick_add_sheet.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key, this.onOpenProfile});

  final VoidCallback? onOpenProfile;

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  int _daysAgo = 0;
  DailyDiary? _diary;
  KundalikData? _kundalik;
  List<FoodOrder> _ordersForDate = const [];
  String? _kundalikError;
  bool _onboardingIncomplete = false;
  bool _loading = true;
  String? _error;

  DateTime get _date =>
      dateOnly(DateTime.now().subtract(Duration(days: _daysAgo)));

  @override
  void initState() {
    super.initState();
    _daysAgo = AppScope.read(context).session.selectedDay ?? 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final deps = AppScope.read(context).dependencies;
      final diary = await deps.diaryRepository.getDiary(_date);
      KundalikData? guidance;
      String? guidanceError;
      var incomplete = false;
      try {
        guidance = await deps.kundalikRepository.getKundalik(_date);
      } on ApiException catch (error) {
        if (error.code == 'ONBOARDING_INCOMPLETE') {
          incomplete = true;
          guidanceError = error.message;
        } else {
          guidanceError = apiErrorMessage(context, error);
        }
      } catch (error) {
        guidanceError = apiErrorMessage(context, error);
      }
      List<FoodOrder> sameDayOrders = const [];
      try {
        final orders = await deps.marketplaceRepository.getOrders();
        final targetDay = isoDate(_date);
        sameDayOrders = orders
            .where((o) =>
                isoDate(o.createdAt) == targetDay &&
                o.status != OrderStatus.cancelled &&
                o.status != OrderStatus.rejected)
            .toList();
      } catch (_) {
        // Order lookup is supplemental for slot-locking.
      }
      if (!mounted) return;
      setState(() {
        _diary = diary;
        _kundalik = guidance;
        _ordersForDate = sameDayOrders;
        _kundalikError = guidanceError;
        _onboardingIncomplete = incomplete;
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

  Future<void> _logSuggested(MealSlot slot, KundalikItem item) async {
    final l10n = context.l10n;
    try {
      await AppScope.read(context).dependencies.diaryRepository.addEntry(
            nameUz: item.foodNameUz,
            slot: slot,
            weightG: (item.portionG != null && item.portionG! > 0)
                ? item.portionG!
                : 150,
            kcal: item.kcal ?? 0,
            proteinG: item.proteinG ?? 0,
            fatG: item.fatG ?? 0,
            carbsG: item.carbsG ?? 0,
            source: FoodSource.manual,
            dishId: item.dishId,
            date: _date,
          );
      if (!mounted) return;
      showAppSnackBar(context, l10n.entrySaved);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _openHistory() async {
    final result = await Navigator.of(context).push<int>(
      MaterialPageRoute<int>(builder: (_) => const DiaryHistoryScreen()),
    );
    if (result != null && mounted) {
      setState(() => _daysAgo = result);
      await _load();
    }
  }

  Future<void> _quickAdd(MealSlot? slot) async {
    final entry = await showQuickAddSheet(
      context,
      initialSlot: slot ?? defaultSlotForNow(),
      date: _date,
    );
    if (entry != null && mounted) {
      showAppSnackBar(context, context.l10n.entrySaved);
      await _load();
    }
  }

  Future<void> _editEntry(FoodLogEntry entry) async {
    final l10n = context.l10n;
    final nameController = TextEditingController(text: entry.nameUz);
    final weightController = TextEditingController(
      text: entry.weightG.round().toString(),
    );
    final kcalController = TextEditingController(
      text: entry.kcal.round().toString(),
    );
    final proteinController = TextEditingController(
      text: formatDecimalTrimmed(entry.proteinG),
    );
    final fatController = TextEditingController(
      text: formatDecimalTrimmed(entry.fatG),
    );
    final carbsController = TextEditingController(
      text: formatDecimalTrimmed(entry.carbsG),
    );
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        String? error;
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              title: Text(l10n.editEntry),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error != null) ...[
                      InlineErrorBanner(message: error!),
                      const SizedBox(height: 8),
                    ],
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(labelText: l10n.entryName),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: weightController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                InputDecoration(labelText: l10n.portionWeight),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: kcalController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly
                            ],
                            decoration:
                                InputDecoration(labelText: l10n.entryKcal),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: proteinController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                InputDecoration(labelText: l10n.entryProtein),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: fatController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                InputDecoration(labelText: l10n.entryFat),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: carbsController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration:
                                InputDecoration(labelText: l10n.entryCarbs),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: () {
                    final weight =
                        double.tryParse(weightController.text.trim());
                    final kcal = double.tryParse(kcalController.text.trim());
                    if (nameController.text.trim().isEmpty ||
                        weight == null ||
                        weight <= 0 ||
                        kcal == null ||
                        kcal < 0) {
                      setDialogState(() => error = l10n.mandatoryFieldsError);
                      return;
                    }
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );
    if (saved == true && mounted) {
      final updated = entry.copyWith(
        nameUz: nameController.text.trim(),
        weightG: double.parse(weightController.text.trim()),
        kcal: double.parse(kcalController.text.trim()),
        proteinG: double.tryParse(
              proteinController.text.trim().replaceAll(',', '.'),
            ) ??
            0,
        fatG: double.tryParse(
              fatController.text.trim().replaceAll(',', '.'),
            ) ??
            0,
        carbsG: double.tryParse(
              carbsController.text.trim().replaceAll(',', '.'),
            ) ??
            0,
      );
      try {
        await AppScope.read(context)
            .dependencies
            .diaryRepository
            .updateEntry(updated, date: _date);
        if (!mounted) return;
        showAppSnackBar(context, l10n.savedEntry);
        await _load();
      } catch (error) {
        if (!mounted) return;
        showAppSnackBar(context, apiErrorMessage(context, error));
      }
    }
    nameController.dispose();
    weightController.dispose();
    kcalController.dispose();
    proteinController.dispose();
    fatController.dispose();
    carbsController.dispose();
  }

  Future<void> _deleteEntry(FoodLogEntry entry) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteEntry),
        content: Text(entry.nameUz),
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
          .diaryRepository
          .removeEntry(entry.id, date: _date);
      if (!mounted) return;
      showAppSnackBar(context, l10n.entryDeleted);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final profile = session.profile;
    final targetKcal = (profile?.effectiveTargetKcal ?? 2000).toDouble();
    final targetProtein = (profile?.effectiveProteinG ?? 120).toDouble();
    final targetFat = (profile?.effectiveFatG ?? 70).toDouble();
    final targetCarbs = (profile?.effectiveCarbsG ?? 250).toDouble();
    final text = Theme.of(context).textTheme;
    final diary = _diary ?? DailyDiary(date: _date, entries: const []);
    final displayName = session.user?.displayName ?? '';
    final trimmedName = displayName.trim();
    final initial =
        trimmedName.isEmpty ? 'D' : trimmedName.substring(0, 1).toUpperCase();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const CardSkeletonList(count: 4)
            : _error != null
                ? AppErrorView(message: _error!, onRetry: _load)
                : NutriPullToRefresh(
                    onRefresh: _load,
                    builder: (context, pullOffset, heroOpacity, refreshing,
                            pullProgress) =>
                        ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                      children: [
                        PullFadeHeader(
                          pullOffset: pullOffset,
                          opacity: (refreshing || pullProgress > 0) &&
                                  heroOpacity < 0.9
                              ? 0.9
                              : heroOpacity,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _DiaryTopHeader(
                                date: _date,
                                isToday: _daysAgo == 0,
                                initial: initial,
                                calendarTooltip: l10n.historyTitle,
                                onOpenCalendar: _openHistory,
                                onOpenProfile: widget.onOpenProfile,
                              ),
                              const SizedBox(height: 10),
                              _buildGoalCard(
                                context,
                                diary,
                                targetKcal,
                                refreshing: refreshing,
                                pullProgress: pullProgress,
                              ),
                              const SizedBox(height: 8),
                              _buildMacrosCard(
                                context,
                                diary,
                                targetProtein,
                                targetFat,
                                targetCarbs,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_kundalik != null) ...[
                          KundalikGuidancePanel(
                            data: _kundalik!,
                            diary: diary,
                            activeOrders: _ordersForDate,
                            onLogSuggested: _logSuggested,
                            onEditEntry: _editEntry,
                            onDeleteEntry: _deleteEntry,
                            onAddToSlot: _quickAdd,
                          ),
                        ] else if (_onboardingIncomplete) ...[
                          Card(
                            color: context.nutri.warningContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.kundalikIncomplete,
                                    style: text.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _kundalikError ?? l10n.inviteRequired,
                                    style: text.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ] else if (_kundalikError != null) ...[
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _kundalikError!,
                                      style: text.bodySmall,
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _load,
                                    child: Text(l10n.retry),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    ),
                  ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: FilledButton.icon(
            onPressed: () => _quickAdd(null),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.quickAdd),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalCard(
    BuildContext context,
    DailyDiary diary,
    double targetKcal, {
    required bool refreshing,
    required double pullProgress,
  }) {
    final l10n = context.l10n;
    final consumed = diary.consumedKcal;
    final remaining = targetKcal - consumed;
    final kcalProgress =
        targetKcal <= 0 ? 0.0 : (consumed / targetKcal).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Center(
          child: _RingStat(
            progress: kcalProgress,
            size: 108,
            strokeWidth: 9,
            color:
                remaining >= 0 ? context.colors.primary : context.nutri.warning,
            centerTop: formatInt(consumed),
            centerBottom: '/ ${formatInt(targetKcal)} kcal',
            label: remaining >= 0
                ? l10n.remainingShort(formatInt(remaining))
                : l10n.overKcal(formatInt(remaining.abs())),
            pullProgress: pullProgress,
            refreshing: refreshing,
          ),
        ),
      ),
    );
  }

  Widget _buildMacrosCard(
    BuildContext context,
    DailyDiary diary,
    double targetProtein,
    double targetFat,
    double targetCarbs,
  ) {
    final l10n = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
        child: Row(
          children: [
            _MacroRingStat(
              label: l10n.protein,
              value: diary.consumedProtein,
              target: targetProtein,
              color: context.colors.secondary,
            ),
            _MacroRingStat(
              label: l10n.fat,
              value: diary.consumedFat,
              target: targetFat,
              color: context.nutri.fat,
            ),
            _MacroRingStat(
              label: l10n.carbs,
              value: diary.consumedCarbs,
              target: targetCarbs,
              color: context.nutri.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _RingStat extends StatelessWidget {
  const _RingStat({
    required this.progress,
    required this.size,
    required this.color,
    required this.centerTop,
    required this.centerBottom,
    required this.label,
    this.strokeWidth = 7,
    this.pullProgress = 0,
    this.refreshing = false,
  });

  final double progress;
  final double size;
  final Color color;
  final String centerTop;
  final String centerBottom;
  final String label;
  final double strokeWidth;
  final double pullProgress;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final valueStyle = (text.titleLarge ?? const TextStyle()).copyWith(
      fontSize: size >= 100 ? 26 : 14,
      fontWeight: FontWeight.w800,
      height: 1,
      color: context.colors.onSurface,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: NutriProgressRing(
            progress: progress,
            size: size,
            strokeWidth: strokeWidth,
            color: color,
            trackColor: context.colors.surfaceContainerHighest,
            activityColor: color,
            active: refreshing || pullProgress > 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size * 0.72),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: KineticCylinderNumber(
                      text: centerTop,
                      style: valueStyle,
                      pullProgress: pullProgress,
                      refreshing: refreshing,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  centerBottom,
                  style: text.labelSmall?.copyWith(
                    fontSize: size >= 100 ? 11 : 9,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: text.labelMedium?.copyWith(
            fontSize: size >= 100 ? 11 : 10,
            color: context.nutri.muted,
          ),
        ),
      ],
    );
  }
}

class _MacroRingStat extends StatelessWidget {
  const _MacroRingStat({
    required this.label,
    required this.value,
    required this.target,
    required this.color,
  });

  final String label;
  final double value;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final progress = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 6,
                    color: context.colors.surfaceContainerHighest,
                  ),
                ),
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 6,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: Colors.transparent,
                  ),
                ),
                Text(
                  '${(progress * 100).round()}%',
                  style: text.labelSmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                    color: context.colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall
                ?.copyWith(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          Text(
            '${formatInt(value)}/${formatInt(target)} g',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(fontSize: 9),
          ),
        ],
      ),
    );
  }
}

class _DiaryTopHeader extends StatelessWidget {
  const _DiaryTopHeader({
    required this.date,
    required this.isToday,
    required this.initial,
    required this.calendarTooltip,
    required this.onOpenCalendar,
    this.onOpenProfile,
  });

  final DateTime date;
  final bool isToday;
  final String initial;
  final String calendarTooltip;
  final VoidCallback onOpenCalendar;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isToday ? l10n.todayButton : formatDayDate(date, lang),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: context.colors.onSurface,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${formatDayDate(date, lang)}, ${formatWeekday(date.weekday, lang)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.nutri.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        Tooltip(
          message: calendarTooltip,
          child: InkWell(
            onTap: onOpenCalendar,
            customBorder: const CircleBorder(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.surface,
                border: Border.all(
                  color: context.colors.outline.withValues(alpha: 0.55),
                ),
              ),
              child: Icon(
                Icons.calendar_month_outlined,
                size: 19,
                color: context.colors.primary,
              ),
            ),
          ),
        ),
        if (onOpenProfile != null) ...[
          const SizedBox(width: 8),
          InkWell(
            onTap: onOpenProfile,
            customBorder: const CircleBorder(),
            child: Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.primaryContainer,
              ),
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: context.colors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
