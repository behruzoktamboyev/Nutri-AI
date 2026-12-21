import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_pull_to_refresh.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../core/widgets/profile_avatar_badge.dart';
import '../../../shared/widgets/odometer_number.dart';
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
  int _replayKey = 0;

  DateTime get _date =>
      dateOnly(DateTime.now().subtract(Duration(days: _daysAgo)));

  DailyDiary? _readCachedDiary() {
    final session = AppScope.read(context).session;
    final userId = session.user?.id;
    if (userId == null) return null;
    return AppScope.read(context).dependencies.cache.readDiary(
          userId,
          _date,
        );
  }

  void _setSelectedDaysAgo(int next) {
    setState(() {
      _daysAgo = next;
      final cached = _readCachedDiary();
      _diary = cached;
      _loading = cached == null;
      _error = null;
      _kundalik = null;
      _kundalikError = null;
    });
  }

  @override
  void initState() {
    super.initState();
    _daysAgo = AppScope.read(context).session.selectedDay ?? 0;
    final cached = _readCachedDiary();
    _diary = cached;
    _loading = cached == null;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _load(showLoading: false),
    );
  }

  void _replayCounters() {
    HapticFeedback.lightImpact();
    setState(() => _replayKey++);
  }

  Future<void> _load({bool showLoading = true}) async {
    await Future.wait([
      _loadDiary(showLoading: showLoading),
      _loadGuidance(),
      _loadOrders(),
    ]);
  }

  Future<void> _loadDiary({bool showLoading = false}) async {
    if (!mounted) return;
    if (showLoading && _diary == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final date = _date;
      final diary = await deps.diaryRepository.getDiary(date);
      if (!mounted) return;
      setState(() {
        _diary = diary;
        _loading = false;
        _error = null;
        _replayKey++;
      });
      final userId = AppScope.read(context).session.user?.id;
      if (userId != null) {
        await deps.cache.writeDiary(userId, diary);
      }
    } catch (error) {
      if (!mounted) return;
      if (_diary == null) {
        setState(() {
          _error = apiErrorMessage(context, error);
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadGuidance() async {
    if (!mounted) return;
    final l10n = context.l10n;
    final session = AppScope.read(context).session;
    try {
      final deps = AppScope.read(context).dependencies;
      final guidance = await deps.kundalikRepository.getKundalik(_date);
      if (!mounted) return;
      setState(() {
        _kundalik = guidance;
        _kundalikError = null;
        _onboardingIncomplete = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.code == 'ONBOARDING_INCOMPLETE') {
        final completedLocally = session.hasCompletedOnboardingLocally;
        setState(() {
          _onboardingIncomplete = !completedLocally;
          _kundalikError = completedLocally ? l10n.errorGeneric : error.message;
        });
      } else {
        setState(() {
          _kundalikError = apiErrorMessageWithL10n(l10n, error);
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _kundalikError = apiErrorMessageWithL10n(l10n, error);
      });
    }
  }

  Future<void> _loadOrders() async {
    if (!mounted) return;
    try {
      final deps = AppScope.read(context).dependencies;
      final orders = await deps.marketplaceRepository.getOrders();
      if (!mounted) return;
      final targetDay = isoDate(_date);
      final sameDayOrders = orders
          .where(
            (o) =>
                isoDate(o.createdAt) == targetDay &&
                o.status != OrderStatus.cancelled &&
                o.status != OrderStatus.rejected,
          )
          .toList();
      setState(() => _ordersForDate = sameDayOrders);
    } catch (_) {
      // Order lookup is supplemental for slot-locking.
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
      _setSelectedDaysAgo(result);
      await _load(showLoading: false);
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
        content: Text(
          context.foodName(
            entry.nameUz,
            nameRu: entry.nameRu,
            nameEn: entry.nameEn,
          ),
        ),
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

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: NutriPullToRefresh(
          onRefresh: () => _load(showLoading: false),
          builder: (context, refreshState) => ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            children: [
              _DiaryTopHeader(
                date: _date,
                calendarTooltip: l10n.historyTitle,
                onOpenCalendar: _openHistory,
                onOpenProfile: widget.onOpenProfile,
              ),
              if (_error != null && _diary == null) ...[
                const SizedBox(height: 8),
                InlineErrorBanner(message: _error!),
              ] else if (_loading && _diary == null) ...[
                const SizedBox(height: 8),
                const LinearProgressIndicator(minHeight: 2),
              ],
              const SizedBox(height: 10),
              _buildGoalCard(
                context,
                diary,
                targetKcal,
                refreshState,
              ),
              const SizedBox(height: 8),
              _buildMacrosCard(
                context,
                diary,
                targetProtein,
                targetFat,
                targetCarbs,
                refreshState,
              ),
              const SizedBox(height: 12),
              if (_kundalik != null) ...[
                KundalikGuidancePanel(
                  data: _kundalik!,
                  diary: diary,
                  activeOrders: _ordersForDate,
                  replayKey: _replayKey,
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
                          onPressed: () => _loadGuidance(),
                          child: Text(l10n.retry),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ] else if (_kundalik == null) ...[
                const CardSkeletonList(count: 1),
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
    double targetKcal,
    PullRefreshState refreshState,
  ) {
    final l10n = context.l10n;
    final consumed = diary.consumedKcal;
    final remaining = targetKcal - consumed;
    final kcalProgress =
        targetKcal <= 0 ? 0.0 : (consumed / targetKcal).clamp(0.0, 1.0);
    final sc = context.sc;
    final ringSize = math.min(
      sc.s(126, min: 108, max: 146),
      MediaQuery.sizeOf(context).width * 0.62,
    );
    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: sc.gap(12),
          vertical: sc.gap(10),
        ),
        child: Center(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _replayCounters,
            child: _RingStat(
              progress: kcalProgress,
              size: ringSize,
              strokeWidth: sc.stroke(9),
              color: context.colors.primary,
              centerTop: formatInt(consumed),
              centerBottom: '/ ${formatInt(targetKcal)} kcal',
              label: remaining >= 0
                  ? l10n.remainingShort(formatInt(remaining))
                  : l10n.overKcal(formatInt(remaining.abs())),
              refreshState: refreshState,
              replayKey: _replayKey,
            ),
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
    PullRefreshState refreshState,
  ) {
    final l10n = context.l10n;
    final sc = context.sc;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(sc.gap(10)),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final cellWidth = (constraints.maxWidth - sc.gap(8) * 2) / 3;
            final ringSize = math.min(
              sc.s(56, min: 48, max: 68),
              cellWidth * 0.72,
            );
            return Row(
              children: [
                _MacroRingStat(
                  label: l10n.protein,
                  value: diary.consumedProtein,
                  target: targetProtein,
                  color: context.colors.secondary,
                  refreshState: refreshState,
                  replayKey: _replayKey,
                  ringSize: ringSize,
                ),
                SizedBox(width: sc.gap(8)),
                _MacroRingStat(
                  label: l10n.fat,
                  value: diary.consumedFat,
                  target: targetFat,
                  color: context.nutri.fat,
                  refreshState: refreshState,
                  replayKey: _replayKey,
                  ringSize: ringSize,
                ),
                SizedBox(width: sc.gap(8)),
                _MacroRingStat(
                  label: l10n.carbs,
                  value: diary.consumedCarbs,
                  target: targetCarbs,
                  color: context.nutri.accent,
                  refreshState: refreshState,
                  replayKey: _replayKey,
                  ringSize: ringSize,
                ),
              ],
            );
          },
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
    this.refreshState = PullRefreshState.idle,
    this.replayKey = 0,
  });

  final double progress;
  final double size;
  final Color color;
  final String centerTop;
  final String centerBottom;
  final String label;
  final double strokeWidth;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<double>(
                key: ValueKey('diary-goal-ring-$replayKey'),
                tween: Tween<double>(begin: 0, end: progress),
                duration: const Duration(milliseconds: 980),
                curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                builder: (context, animProgress, _) => CustomPaint(
                  size: Size(size, size),
                  painter: _DiaryRingPainter(
                    progress: animProgress,
                    strokeWidth: strokeWidth,
                    trackColor: context.colors.surfaceContainerHighest,
                    color: color,
                    refreshState: refreshState,
                  ),
                ),
              ),
              SizedBox(
                width: size * 0.72,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: PullMetricMotion(
                    state: refreshState,
                    maxOffset: 5,
                    minScale: 0.92,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        OdometerNumber(
                          value: centerTop,
                          replayKey: replayKey,
                          duration: const Duration(milliseconds: 1050),
                          minSpins: 3,
                          maxSpins: 4,
                          enableHaptic: true,
                          textAlign: TextAlign.center,
                          style: text.titleLarge?.copyWith(
                            fontSize: size >= 100 ? 26 : 14,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        OdometerNumber(
                          value: centerBottom,
                          replayKey: replayKey,
                          duration: const Duration(milliseconds: 920),
                          minSpins: 3,
                          maxSpins: 4,
                          textAlign: TextAlign.center,
                          style: text.labelSmall?.copyWith(
                            fontSize: size >= 100 ? 11 : 9,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: context.sc.gap(5)),
        PullMetricMotion(
          state: refreshState,
          maxOffset: 2.5,
          minScale: 0.96,
          child: OdometerNumber(
            value: label,
            replayKey: replayKey,
            duration: const Duration(milliseconds: 900),
            minSpins: 3,
            maxSpins: 3,
            textAlign: TextAlign.center,
            style: text.labelMedium?.copyWith(
              fontSize: size >= 100 ? 11 : 10,
              color: context.nutri.muted,
            ),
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
    required this.ringSize,
    this.refreshState = PullRefreshState.idle,
    this.replayKey = 0,
  });

  final String label;
  final double value;
  final double target;
  final Color color;
  final double ringSize;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sc = context.sc;
    final progress = target <= 0 ? 0.0 : (value / target).clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: ringSize,
            height: ringSize,
            child: Stack(
              alignment: Alignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  key: ValueKey('diary-macro-ring-$label-$replayKey'),
                  tween: Tween<double>(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 820),
                  curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                  builder: (context, animProgress, _) => CustomPaint(
                    size: Size.square(ringSize),
                    painter: _DiaryRingPainter(
                      progress: animProgress,
                      strokeWidth: sc.stroke(6),
                      trackColor: context.colors.surfaceContainerHighest,
                      color: color,
                      refreshState: refreshState,
                    ),
                  ),
                ),
                SizedBox(
                  width: ringSize * 0.7,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: PullMetricMotion(
                      state: refreshState,
                      maxOffset: 3,
                      minScale: 0.92,
                      child: OdometerNumber(
                        value: '${(progress * 100).round()}%',
                        replayKey: replayKey,
                        duration: const Duration(milliseconds: 820),
                        minSpins: 3,
                        maxSpins: 3,
                        textAlign: TextAlign.center,
                        style: text.labelSmall?.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: context.colors.onSurface,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: sc.gap(3)),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: PullMetricMotion(
              state: refreshState,
              maxOffset: 2,
              minScale: 0.95,
              child: OdometerNumber(
                value: '${formatInt(value)}/${formatInt(target)} g',
                replayKey: replayKey,
                duration: const Duration(milliseconds: 820),
                minSpins: 3,
                maxSpins: 3,
                textAlign: TextAlign.center,
                style: text.labelSmall?.copyWith(fontSize: 9, height: 1.25),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiaryRingPainter extends CustomPainter {
  const _DiaryRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.color,
    required this.refreshState,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color color;
  final PullRefreshState refreshState;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Base track circle. Fresh Paint instances guarantee no stale shader,
    // color filter, or tint survives from a previous refresh frame.
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = trackColor
      ..colorFilter = null
      ..shader = null;
    canvas.drawCircle(center, radius, trackPaint);

    final progressValue = progress.clamp(0.0, 1.0);
    final pull = refreshState.pullProgress.clamp(0.0, 1.0);
    final double startAngle;
    final double sweepProgress;
    if (refreshState.refreshing) {
      startAngle = -math.pi / 2 + (refreshState.spinValue * 2 * math.pi);
      sweepProgress = progressValue;
    } else if (pull > 0) {
      startAngle = -math.pi / 2;
      sweepProgress = progressValue + ((1.0 - progressValue) * pull);
    } else {
      startAngle = -math.pi / 2;
      sweepProgress = progressValue;
    }

    final arcAlpha = refreshState.refreshing
        ? 0.72 + (0.28 * refreshState.pulseValue)
        : pull > 0
            ? 1.0 - (0.18 * pull)
            : 1.0;
    final sweep = 2 * math.pi * sweepProgress.clamp(0.0, 1.0);
    if (sweep > 0) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: arcAlpha)
        ..colorFilter = null
        ..shader = null;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        arcPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DiaryRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.color != color ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.refreshState.pullProgress != refreshState.pullProgress ||
        oldDelegate.refreshState.refreshing != refreshState.refreshing ||
        oldDelegate.refreshState.spinValue != refreshState.spinValue ||
        oldDelegate.refreshState.pulseValue != refreshState.pulseValue;
  }
}

class _DiaryTopHeader extends StatelessWidget {
  const _DiaryTopHeader({
    required this.date,
    required this.calendarTooltip,
    required this.onOpenCalendar,
    this.onOpenProfile,
  });

  final DateTime date;
  final String calendarTooltip;
  final VoidCallback onOpenCalendar;
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final sc = context.sc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatDayDate(date, lang),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: context.colors.onSurface,
                    height: 1.2,
                  ),
                ),
              ),
              SizedBox(height: sc.gap(3)),
              Text(
                formatWeekdayCapitalized(date.weekday, lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.nutri.muted,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        Tooltip(
          message: calendarTooltip,
          child: InkResponse(
            onTap: onOpenCalendar,
            radius: sc.tap(44) / 2,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: sc.tap(44),
              height: sc.tap(44),
              child: Center(
                child: Container(
                  width: sc.s(36, min: 32, max: 42),
                  height: sc.s(36, min: 32, max: 42),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.colors.surface,
                    border: Border.all(
                      color: context.colors.outline.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Icon(
                    Icons.calendar_month_outlined,
                    size: sc.s(18, min: 16, max: 22),
                    color: context.colors.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (onOpenProfile != null) ...[
          const SizedBox(width: 4),
          ProfileAvatarBadge(onTap: onOpenProfile),
        ],
      ],
    );
  }
}
