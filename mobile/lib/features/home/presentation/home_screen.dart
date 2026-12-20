import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_pull_to_refresh.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../shared/widgets/odometer_number.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diary/models/diary_models.dart';
import '../../diary/presentation/quick_add_sheet.dart';
import '../../marketplace/presentation/marketplace_screen.dart';
import '../../plan/models/plan_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenPlan,
    required this.onOpenProfile,
    required this.onOpenDiary,
  });

  final VoidCallback onOpenPlan;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDiary;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _daysAgo = 0;
  DailyDiary? _diary;
  MealPlan? _plan;
  bool _loading = true;
  String? _error;
  bool _busy = false;
  int? _pendingItemId;
  int _replayKey = 0;

  DateTime get _selectedDate =>
      dateOnly(DateTime.now().subtract(Duration(days: _daysAgo)));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _replayCounters() {
    HapticFeedback.lightImpact();
    setState(() => _replayKey++);
  }

  Future<void> _load({bool showLoading = true}) async {
    if (!mounted) return;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final selected = _selectedDate;
      final results = await Future.wait<Object?>([
        deps.diaryRepository.getDiary(selected),
        deps.planRepository.getActivePlan(),
      ]);
      if (!mounted) return;
      setState(() {
        _diary = results[0] as DailyDiary;
        _plan = results[1] as MealPlan?;
        _loading = false;
        _error = null;
        _replayKey++;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  void _shiftDay(int deltaDaysAgo) {
    final next = (_daysAgo + deltaDaysAgo).clamp(0, 365);
    if (next == _daysAgo) return;
    setState(() => _daysAgo = next);
    _load(showLoading: false);
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      helpText: context.l10n.historyTitle,
    );
    if (picked == null || !mounted) return;
    final offset = today.difference(dateOnly(picked)).inDays.clamp(0, 365);
    if (offset == _daysAgo) return;
    setState(() => _daysAgo = offset);
    await _load(showLoading: false);
  }

  Future<void> _quickAdd() async {
    final entry = await showQuickAddSheet(
      context,
      initialSlot: defaultSlotForNow(),
      date: _selectedDate,
    );
    if (entry != null && mounted) {
      showAppSnackBar(context, context.l10n.entrySaved);
      await _load(showLoading: false);
    }
  }

  Future<void> _openDelivery() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MarketplaceScreen()),
    );
    if (mounted) await _load(showLoading: false);
  }

  Future<void> _logPlanItem(PlannedMealItem item) async {
    final plan = _plan;
    if (plan == null || _busy || _pendingItemId != null) return;
    final l10n = context.l10n;
    setState(() => _pendingItemId = item.id.hashCode);
    try {
      final deps = AppScope.read(context).dependencies;
      await deps.diaryRepository.addEntry(
        nameUz: item.nameUz,
        slot: item.slot,
        weightG: item.weightG,
        kcal: item.kcal,
        proteinG: item.proteinG,
        fatG: item.fatG,
        carbsG: item.carbsG,
        source: FoodSource.plan,
        dishId: item.dishId,
      );
      final updated = await deps.planRepository.markChecked(
        plan: plan,
        itemId: item.id,
        checked: true,
      );
      if (!mounted) return;
      setState(() => _plan = updated);
      showAppSnackBar(context, l10n.entrySaved);
      await _load(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _pendingItemId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final profile = session.profile;
    final progress = session.progress;
    final selectedDate = _selectedDate;
    final targetKcal = profile?.effectiveTargetKcal ?? 2000;
    final consumedKcal = _diary?.consumedKcal ?? 0;
    final remainingKcal =
        targetKcal - consumedKcal < 0 ? 0 : targetKcal - consumedKcal;
    final dayItems = (_plan?.days.isNotEmpty ?? false)
        ? _plan!.days.first.items.take(2).toList()
        : const <PlannedMealItem>[];
    final recommendedNumber = recommendedDietTableForProfile(profile);
    final dietCatalog = buildDietTableCatalog(l10n);
    final recommendedTable = dietCatalog.firstWhere(
      (table) => table.number == recommendedNumber,
      orElse: () => dietCatalog.last,
    );
    return Scaffold(
      backgroundColor: context.colors.surface == AppDarkPalette.surface
          ? AppDarkPalette.background
          : Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const CardSkeletonList(count: 4)
            : _error != null
                ? AppErrorView(
                    message: _error!,
                    onRetry: () => _load(),
                  )
                : NutriPullToRefresh(
                    onRefresh: () => _load(showLoading: false),
                    builder: (context, refreshState) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
                      children: [
                        _Header(
                          now: selectedDate,
                          isToday: _daysAgo == 0,
                          displayName: session.user?.displayName ?? '',
                          onOpenProfile: widget.onOpenProfile,
                        ),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: context.colors.outline
                                  .withValues(alpha: 0.55),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: context.colors.shadow
                                    .withValues(alpha: 0.06),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              _HeroCard(
                                consumedKcal: consumedKcal.toDouble(),
                                remainingKcal: remainingKcal.toDouble(),
                                targetKcal: targetKcal.toDouble(),
                                dietTableLabel: recommendedTable.code,
                                refreshState: refreshState,
                                replayKey: _replayKey,
                                onTapRing: _replayCounters,
                                onViewStatistics: widget.onOpenDiary,
                              ),
                              Divider(
                                height: 1,
                                color: context.colors.outline
                                    .withValues(alpha: 0.45),
                              ),
                              SizedBox(
                                height: 74,
                                child: _MacroBreakdownCard(
                                  consumedProtein:
                                      _diary?.consumedProtein ?? 0,
                                  targetProtein:
                                      (profile?.effectiveProteinG ?? 120)
                                          .toDouble(),
                                  consumedFat: _diary?.consumedFat ?? 0,
                                  targetFat: (profile?.effectiveFatG ?? 70)
                                      .toDouble(),
                                  consumedCarbs: _diary?.consumedCarbs ?? 0,
                                  targetCarbs:
                                      (profile?.effectiveCarbsG ?? 250)
                                          .toDouble(),
                                  refreshState: refreshState,
                                  replayKey: _replayKey,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DateNavigator(
                          date: selectedDate,
                          isToday: _daysAgo == 0,
                          onPrevious: () => _shiftDay(1),
                          onNext: _daysAgo == 0 ? null : () => _shiftDay(-1),
                          onTapDate: _pickDate,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              flex: 210,
                              child: _AddMealButton(onTap: _quickAdd),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 132,
                              child: _BozorButton(onTap: _openDelivery),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                l10n.todaysPlan,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: context.colors.onSurface,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: widget.onOpenPlan,
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                child: Text(
                                  l10n.viewAll,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: context.colors.secondary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        _PlanCard(
                          items: dayItems,
                          pendingItemId: _pendingItemId,
                          onEat: _logPlanItem,
                          onOpenPlan: widget.onOpenPlan,
                        ),
                        const SizedBox(height: 14),
                        _QuickStatsRow(
                          waterMl: progress?.todayWaterMl ??
                              progress?.targetWaterMl ??
                              0,
                          waterTargetMl: progress?.targetWaterMl ??
                              profile?.effectiveWaterMl ??
                              2000,
                          weightKg: progress?.currentWeightKg ??
                              profile?.currentWeightKg ??
                              0,
                          streakDays: progress?.streakDays ?? 0,
                          replayKey: _replayKey,
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.isToday,
    required this.displayName,
    required this.onOpenProfile,
  });

  final DateTime now;
  final bool isToday;
  final String displayName;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final trimmed = displayName.trim();
    final initial =
        trimmed.isEmpty ? 'D' : trimmed.substring(0, 1).toUpperCase();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isToday ? l10n.todayButton : formatDayDate(now, lang),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: context.colors.onSurface,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${formatDayDate(now, lang)}, ${formatWeekday(now.weekday, lang)}',
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.nutri.muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onOpenProfile,
          customBorder: const CircleBorder(),
          child: Container(
            width: 34,
            height: 34,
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
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.consumedKcal,
    required this.remainingKcal,
    required this.targetKcal,
    required this.dietTableLabel,
    required this.refreshState,
    required this.replayKey,
    this.onTapRing,
    required this.onViewStatistics,
  });

  final double consumedKcal;
  final double remainingKcal;
  final double targetKcal;
  final String dietTableLabel;
  final PullRefreshState refreshState;
  final int replayKey;
  final VoidCallback? onTapRing;
  final VoidCallback onViewStatistics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = targetKcal <= 0
        ? 0.0
        : (remainingKcal / targetKcal).clamp(0.0, 1.0).toDouble();
    return Container(
      height: 206,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0C3225), AppPalette.primary, AppPalette.secondary],
          stops: [0.0, 0.45, 1.0],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -28,
            top: -42,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Positioned(
            left: -46,
            bottom: -64,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppPalette.accent.withValues(alpha: 0.14),
              ),
            ),
          ),
          Positioned(
            left: 14,
            top: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: Colors.white.withValues(alpha: 0.13),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.16),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.restaurant_menu_rounded,
                    size: 13,
                    color: AppPalette.primaryContainer,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    dietTableLabel,
                    maxLines: 1,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppPalette.primaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 26,
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTapRing,
                child: SizedBox(
                  width: 142,
                  height: 142,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      TweenAnimationBuilder<double>(
                        key: ValueKey('hero-ring-$replayKey'),
                        tween: Tween<double>(begin: 0, end: progress),
                        duration: const Duration(milliseconds: 980),
                        curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                        builder: (context, animatedProgress, _) => CustomPaint(
                          size: const Size(142, 142),
                          painter: _CalorieRingPainter(
                            progress: animatedProgress,
                            refreshState: refreshState,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: PullMetricMotion(
                          state: refreshState,
                          maxOffset: 6,
                          minScale: 0.92,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OdometerNumber(
                                value: formatInt(remainingKcal),
                                replayKey: replayKey,
                                duration: const Duration(milliseconds: 1050),
                                minSpins: 3,
                                maxSpins: 4,
                                enableHaptic: true,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 33,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.8,
                                  color: Colors.white,
                                  height: 1.05,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                l10n.homeKcalLeft,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white.withValues(alpha: 0.85),
                                  height: 1.1,
                                ),
                              ),
                              const SizedBox(height: 3),
                              OdometerNumber(
                                value:
                                    '${formatInt(consumedKcal)} / ${formatInt(targetKcal)}',
                                replayKey: replayKey,
                                duration: const Duration(milliseconds: 920),
                                minSpins: 3,
                                maxSpins: 4,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppPalette.primaryContainer
                                      .withValues(alpha: 0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Center(
              child: InkWell(
                onTap: onViewStatistics,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.homeViewStatistics,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppPalette.primaryContainer,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: AppPalette.primaryContainer,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({
    required this.progress,
    required this.refreshState,
  });

  final double progress;
  final PullRefreshState refreshState;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 9.5;
    final radius = (size.shortestSide - stroke - 10) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle outer halo (glows softly during refresh or completion)
    final haloAlpha = refreshState.justCompleted
        ? 0.34
        : refreshState.refreshing
            ? 0.14 + (0.14 * refreshState.pulseValue)
            : refreshState.pullProgress > 0
                ? 0.08 + (0.18 * refreshState.pullProgress)
                : 0.08;
    canvas.drawCircle(
      center,
      radius + 7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = refreshState.isActive ? 1.8 : 1.0
        ..color = AppPalette.accent.withValues(
          alpha: refreshState.isActive ? haloAlpha : 0.0,
        ),
    );
    canvas.drawCircle(
      center,
      radius + 7,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: haloAlpha),
    );

    // Delicate inner frosted disc
    canvas.drawCircle(
      center,
      radius - 9,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.05),
    );

    // Track ticks for precision dial look (sequentially illuminate on pull)
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const tickCount = 36;
    for (var i = 0; i < tickCount; i++) {
      final frac = i / tickCount;
      final angle = -math.pi / 2 + (2 * math.pi * frac);
      final isMajor = i % 9 == 0;
      var tickAlpha = isMajor ? 0.28 : 0.10;
      if (refreshState.pullProgress > 0 && frac <= refreshState.pullProgress) {
        tickAlpha = 0.55;
      } else if (refreshState.refreshing) {
        final head = refreshState.spinValue;
        final dist = (head - frac) % 1.0;
        if (dist >= 0 && dist < 0.28) {
          tickAlpha = 0.15 + (0.55 * (1.0 - dist / 0.28));
        }
      }
      tickPaint.color = Colors.white.withValues(alpha: tickAlpha);
      final outer = radius + 6.5;
      final inner = radius + (isMajor ? 2.5 : 4.5);
      canvas.drawLine(
        Offset(center.dx + outer * math.cos(angle),
            center.dy + outer * math.sin(angle)),
        Offset(center.dx + inner * math.cos(angle),
            center.dy + inner * math.sin(angle)),
        tickPaint,
      );
    }

    // Background track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    final baseAlpha = refreshState.refreshing
        ? 0.34
        : refreshState.pullProgress > 0
            ? (1.0 - 0.55 * refreshState.pullProgress)
            : 1.0;

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped > 0) {
      final sweep = 2 * math.pi * clamped;
      final gradient = SweepGradient(
        startAngle: 0,
        endAngle: sweep.clamp(0.2, 2 * math.pi),
        colors: [
          const Color(0xFF42A87C).withValues(alpha: baseAlpha),
          AppPalette.accent.withValues(alpha: baseAlpha),
          const Color(0xFFA8F0CB).withValues(alpha: baseAlpha),
        ],
        transform: const GradientRotation(-math.pi / 2),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = gradient.createShader(rect),
      );

      // End cap indicator dot when idle
      if (!refreshState.refreshing && refreshState.pullProgress == 0) {
        final endAngle = -math.pi / 2 + sweep;
        final dotCenter = Offset(
          center.dx + radius * math.cos(endAngle),
          center.dy + radius * math.sin(endAngle),
        );
        canvas.drawCircle(
          dotCenter,
          stroke * 0.34,
          Paint()..color = Colors.white,
        );
      }
    }

    // Pull-charge arc on overscroll pull
    if (!refreshState.refreshing && refreshState.pullProgress > 0.02) {
      final pullSweep = 2 * math.pi * refreshState.pullProgress;
      final pullGradient = SweepGradient(
        startAngle: 0,
        endAngle: pullSweep.clamp(0.25, 2 * math.pi),
        colors: [
          const Color(0xFF42A87C).withValues(alpha: 0.25),
          const Color(0xFFA8F0CB),
          AppPalette.accent,
          Colors.white,
        ],
        transform: const GradientRotation(-math.pi / 2),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        pullSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 1.2
          ..strokeCap = StrokeCap.round
          ..shader = pullGradient.createShader(rect),
      );
      final tipAngle = -math.pi / 2 + pullSweep;
      canvas.drawCircle(
        Offset(
          center.dx + radius * math.cos(tipAngle),
          center.dy + radius * math.sin(tipAngle),
        ),
        stroke * 0.38,
        Paint()..color = Colors.white,
      );
    }

    // 60fps sweeping luminous orbital comet arc while refreshing
    if (refreshState.refreshing) {
      final startAngle = -math.pi / 2 + (refreshState.spinValue * 2 * math.pi);
      const cometSweep = 2 * math.pi * 0.44;
      final cometShader = SweepGradient(
        startAngle: 0,
        endAngle: cometSweep,
        colors: [
          Colors.transparent,
          const Color(0xFF42A87C).withValues(alpha: 0.7),
          AppPalette.accent,
          Colors.white,
        ],
        stops: const [0.0, 0.35, 0.78, 1.0],
        transform: GradientRotation(startAngle),
      ).createShader(rect);

      // Soft outer glow around the active orbital arc
      canvas.drawArc(
        rect,
        startAngle,
        cometSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 5
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFFA8F0CB).withValues(alpha: 0.16),
      );
      canvas.drawArc(
        rect,
        startAngle,
        cometSweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 1.2
          ..strokeCap = StrokeCap.round
          ..shader = cometShader,
      );

      final headAngle = startAngle + cometSweep;
      canvas.drawCircle(
        Offset(
          center.dx + radius * math.cos(headAngle),
          center.dy + radius * math.sin(headAngle),
        ),
        stroke * 0.40,
        Paint()..color = Colors.white,
      );
    } else if (refreshState.justCompleted) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 3
          ..color = const Color(0xFFA8F0CB).withValues(alpha: 0.22),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.refreshState != refreshState;
  }
}

class _MacroBreakdownCard extends StatelessWidget {
  const _MacroBreakdownCard({
    required this.consumedProtein,
    required this.targetProtein,
    required this.consumedFat,
    required this.targetFat,
    required this.consumedCarbs,
    required this.targetCarbs,
    required this.refreshState,
    required this.replayKey,
  });

  final double consumedProtein;
  final double targetProtein;
  final double consumedFat;
  final double targetFat;
  final double consumedCarbs;
  final double targetCarbs;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: context.colors.surface,
      child: Row(
        children: [
          Expanded(
            child: _MacroBar(
              label: l10n.protein,
              progress: targetProtein <= 0
                  ? 0
                  : (consumedProtein / targetProtein).clamp(0.0, 1.0),
              color: context.colors.secondary,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.fat,
              progress: targetFat <= 0
                  ? 0
                  : (consumedFat / targetFat).clamp(0.0, 1.0),
              color: context.nutri.fat,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.carbs,
              progress: targetCarbs <= 0
                  ? 0
                  : (consumedCarbs / targetCarbs).clamp(0.0, 1.0),
              color: context.nutri.accent,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.progress,
    required this.color,
    required this.refreshState,
    required this.replayKey,
  });

  final String label;
  final double progress;
  final Color color;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final percent = (progress.clamp(0.0, 1.0) * 100).round();
    final labelStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: context.colors.onSurface,
      height: 1.1,
    );
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        PullMetricMotion(
          state: refreshState,
          maxOffset: 2.5,
          minScale: 0.95,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$label ', style: labelStyle),
              OdometerNumber(
                value: '$percent%',
                replayKey: replayKey,
                duration: const Duration(milliseconds: 820),
                minSpins: 3,
                maxSpins: 3,
                style: labelStyle,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 86,
          height: 6,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3.5),
            child: Stack(
              children: [
                Container(color: context.colors.surfaceContainerHighest),
                TweenAnimationBuilder<double>(
                  key: ValueKey('macro-bar-$label-$replayKey'),
                  tween: Tween<double>(
                    begin: 0,
                    end: progress.clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 820),
                  curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                  builder: (context, animWidth, _) => FractionallySizedBox(
                    widthFactor: animWidth,
                    child: Container(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.isToday,
    required this.onPrevious,
    required this.onNext,
    required this.onTapDate,
  });

  final DateTime date;
  final bool isToday;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onTapDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final label = isToday
        ? l10n.todayLabel(formatDayDate(date, lang))
        : '${formatDayDate(date, lang)}, ${formatWeekday(date.weekday, lang)}';
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v > 180) {
          onPrevious();
        } else if (v < -180 && onNext != null) {
          onNext!();
        }
      },
      child: Container(
        height: 40,
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: context.colors.outline.withValues(alpha: 0.55),
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              visualDensity: VisualDensity.compact,
              tooltip: l10n.back,
              icon: Icon(
                Icons.chevron_left_rounded,
                size: 22,
                color: context.nutri.muted,
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: onTapDate,
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 32,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: context.colors.primary,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: context.colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onNext,
              visualDensity: VisualDensity.compact,
              tooltip: l10n.continueLabel,
              icon: Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: onNext == null
                    ? context.colors.outline
                    : context.nutri.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddMealButton extends StatelessWidget {
  const _AddMealButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: context.colors.primary,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              const SizedBox(width: 16),
              Icon(Icons.add_rounded, size: 20, color: context.colors.onPrimary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.addMeal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: context.colors.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _BozorButton extends StatelessWidget {
  const _BozorButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: context.colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 18,
                color: context.colors.primary,
              ),
              const SizedBox(width: 7),
              Text(
                l10n.bozor,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: context.colors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.items,
    required this.pendingItemId,
    required this.onEat,
    required this.onOpenPlan,
  });

  final List<PlannedMealItem> items;
  final int? pendingItemId;
  final ValueChanged<PlannedMealItem> onEat;
  final VoidCallback onOpenPlan;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      height: 126,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.outline.withValues(alpha: 0.55),
        ),
      ),
      child: items.isEmpty
          ? Center(
              child: Text(
                l10n.todayPlanEmpty,
                style: TextStyle(
                  fontSize: 13,
                  color: context.nutri.muted,
                ),
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: _PlanRow(
                    item: items[0],
                    pending: pendingItemId == items[0].id.hashCode,
                    onEat: () => onEat(items[0]),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Container(
                    height: 1,
                    color: context.colors.surfaceContainerHighest,
                  ),
                ),
                Expanded(
                  child: items.length > 1
                      ? _PlanRow(
                          item: items[1],
                          pending: pendingItemId == items[1].id.hashCode,
                          onEat: () => onEat(items[1]),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({
    required this.item,
    required this.pending,
    required this.onEat,
  });

  final PlannedMealItem item;
  final bool pending;
  final VoidCallback onEat;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final icon = switch (item.slot) {
      MealSlot.breakfast => Icons.wb_sunny_outlined,
      MealSlot.lunch => Icons.lunch_dining_outlined,
      MealSlot.dinner => Icons.dinner_dining_outlined,
      MealSlot.snack => Icons.cookie_outlined,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          MealThumbnail(
            label: item.nameUz,
            width: 42,
            height: 42,
            radius: 10,
            icon: icon,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  mealSlotLabel(l10n, item.slot),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: context.nutri.muted,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.nameUz,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: context.colors.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: context.nutri.accentContainer,
            borderRadius: BorderRadius.circular(14),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: pending ? null : onEat,
              child: SizedBox(
                width: 74,
                height: 28,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (pending)
                      const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    else
                      Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: context.colors.primary,
                      ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.homeEaten,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: context.colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow({
    required this.waterMl,
    required this.waterTargetMl,
    required this.weightKg,
    required this.streakDays,
    required this.replayKey,
  });

  final int waterMl;
  final int waterTargetMl;
  final double weightKg;
  final int streakDays;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: _QuickStatCard(
            icon: Icons.water_drop_outlined,
            label: l10n.water,
            value: formatMl(waterMl),
            background: context.nutri.infoContainer,
            foreground: context.nutri.info,
            replayKey: replayKey,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickStatCard(
            icon: Icons.monitor_weight_outlined,
            label: l10n.weight,
            value: '${formatDecimalTrimmed(weightKg)} kg',
            background: context.nutri.accentContainer,
            foreground: context.colors.secondary,
            replayKey: replayKey,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickStatCard(
            icon: Icons.local_fire_department_outlined,
            label: l10n.streak,
            value: l10n.streakDays(streakDays),
            background: context.nutri.warningContainer,
            foreground: context.nutri.warning,
            replayKey: replayKey,
          ),
        ),
      ],
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  const _QuickStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
    required this.replayKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color foreground;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: foreground),
          const SizedBox(height: 5),
          OdometerNumber(
            value: value,
            replayKey: replayKey,
            duration: const Duration(milliseconds: 840),
            minSpins: 3,
            maxSpins: 3,
            style: text.labelLarge?.copyWith(
              color: context.colors.onSurface,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
