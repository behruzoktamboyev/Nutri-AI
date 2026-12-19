import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../chat/presentation/chat_screen.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diary/models/diary_models.dart';
import '../../diary/presentation/quick_add_sheet.dart';
import '../../marketplace/presentation/marketplace_screen.dart';
import '../../plan/models/plan_models.dart';

const Color _cardBorder = Color(0xFFE3EBE5);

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
  DailyDiary? _diary;
  MealPlan? _plan;
  bool _loading = true;
  String? _error;
  bool _busy = false;
  int? _pendingItemId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
      final today = dateOnly(DateTime.now());
      final results = await Future.wait<Object?>([
        deps.diaryRepository.getDiary(today),
        deps.planRepository.getActivePlan(),
      ]);
      if (!mounted) return;
      setState(() {
        _diary = results[0] as DailyDiary;
        _plan = results[1] as MealPlan?;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  Future<void> _quickAdd() async {
    final entry = await showQuickAddSheet(
      context,
      initialSlot: defaultSlotForNow(),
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

  Future<void> _openChat() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const ChatScreen()),
    );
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
    final now = DateTime.now();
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
      backgroundColor: AppPalette.background,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const CardSkeletonList(count: 4)
            : _error != null
                ? AppErrorView(
                    message: _error!,
                    onRetry: () => _load(),
                  )
                : RefreshIndicator(
                    onRefresh: () => _load(showLoading: false),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      children: [
                        _Header(
                          now: now,
                          displayName: session.user?.displayName ?? '',
                          onOpenProfile: widget.onOpenProfile,
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 264,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                right: 0,
                                top: 0,
                                height: 200,
                                child: _HeroCard(
                                  remainingKcal: remainingKcal.toDouble(),
                                  targetKcal: targetKcal.toDouble(),
                                  dietTableLabel:
                                      '${recommendedTable.code} · ${recommendedTable.title}',
                                  onViewStatistics: widget.onOpenDiary,
                                ),
                              ),
                              Positioned(
                                left: 0,
                                right: 0,
                                bottom: 0,
                                height: 74,
                                child: _MacroBreakdownCard(
                                  consumedProtein:
                                      _diary?.consumedProtein ?? 0,
                                  targetProtein:
                                      (profile?.effectiveProteinG ?? 120)
                                          .toDouble(),
                                  consumedFat: _diary?.consumedFat ?? 0,
                                  targetFat:
                                      (profile?.effectiveFatG ?? 70).toDouble(),
                                  consumedCarbs: _diary?.consumedCarbs ?? 0,
                                  targetCarbs:
                                      (profile?.effectiveCarbsG ?? 250)
                                          .toDouble(),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        _DateNavigator(now: now),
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
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppPalette.onSurface,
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
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppPalette.secondary,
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
                        _AiChatCard(onTap: _openChat),
                        const SizedBox(height: 12),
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
                        ),
                      ],
                    ),
                  ),
      ),
    );
  }
}

String _weekdayUz(int weekday) {
  const names = [
    'dushanba',
    'seshanba',
    'chorshanba',
    'payshanba',
    'juma',
    'shanba',
    'yakshanba',
  ];
  return names[(weekday - 1).clamp(0, 6)];
}

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.displayName,
    required this.onOpenProfile,
  });

  final DateTime now;
  final String displayName;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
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
                l10n.todayButton,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppPalette.onSurface,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${formatDayDate(now)}, ${_weekdayUz(now.weekday)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppPalette.onSurfaceMuted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppPalette.surface,
            border: Border.all(color: _cardBorder),
          ),
          child: const Icon(
            Icons.notifications_none_rounded,
            size: 19,
            color: AppPalette.primary,
          ),
        ),
        const SizedBox(width: 6),
        InkWell(
          onTap: onOpenProfile,
          customBorder: const CircleBorder(),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppPalette.primaryContainer,
            ),
            child: Text(
              initial,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppPalette.primary,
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
    required this.remainingKcal,
    required this.targetKcal,
    required this.dietTableLabel,
    required this.onViewStatistics,
  });

  final double remainingKcal;
  final double targetKcal;
  final String dietTableLabel;
  final VoidCallback onViewStatistics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = targetKcal <= 0
        ? 0.0
        : (remainingKcal / targetKcal).clamp(0.0, 1.0).toDouble();
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppPalette.primary, AppPalette.secondary],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -18,
              top: -34,
              child: Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppPalette.secondary.withValues(alpha: 0.62),
                ),
              ),
            ),
            Positioned(
              right: -62,
              bottom: -78,
              child: Container(
                width: 148,
                height: 148,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppPalette.secondary.withValues(alpha: 0.42),
                ),
              ),
            ),
            Positioned(
              left: 14,
              top: 14,
              child: Container(
                width: 176,
                height: 25,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.5),
                  color: Colors.white.withValues(alpha: 0.11),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.restaurant_menu_rounded,
                      size: 14,
                      color: AppPalette.primaryContainer,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        dietTableLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppPalette.primaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 40,
              child: Center(
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CustomPaint(
                        size: const Size(120, 120),
                        painter: _CalorieRingPainter(progress: progress),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatInt(remainingKcal),
                              style: const TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.05,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.homeKcalLeft,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppPalette.primaryContainer,
                              height: 1.1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 15,
              child: Center(
                child: InkWell(
                  onTap: onViewStatistics,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.homeViewStatistics,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppPalette.primaryContainer,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 14,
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
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - 9) / 2;
    final background = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..color = AppPalette.secondary;
    canvas.drawCircle(center, radius, background);
    if (progress > 0) {
      final foreground = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..color = AppPalette.accent;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        foreground,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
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
  });

  final double consumedProtein;
  final double targetProtein;
  final double consumedFat;
  final double targetFat;
  final double consumedCarbs;
  final double targetCarbs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MacroBar(
              label: l10n.protein,
              progress: targetProtein <= 0
                  ? 0
                  : (consumedProtein / targetProtein).clamp(0.0, 1.0),
              color: AppPalette.secondary,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.fat,
              progress: targetFat <= 0
                  ? 0
                  : (consumedFat / targetFat).clamp(0.0, 1.0),
              color: context.nutri.fat,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.carbs,
              progress: targetCarbs <= 0
                  ? 0
                  : (consumedCarbs / targetCarbs).clamp(0.0, 1.0),
              color: AppPalette.accent,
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
  });

  final String label;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final percent = (progress.clamp(0.0, 1.0) * 100).round();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '$label $percent%',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppPalette.onSurface,
            height: 1.1,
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
                Container(color: AppPalette.surfaceVariant),
                FractionallySizedBox(
                  widthFactor: progress.clamp(0.0, 1.0),
                  child: Container(color: color),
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
  const _DateNavigator({required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _cardBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Row(
        children: [
          const Icon(
            Icons.chevron_left_rounded,
            size: 20,
            color: AppPalette.onSurfaceMuted,
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: AppPalette.primary,
                ),
                const SizedBox(width: 7),
                Text(
                  l10n.todayLabel(formatDayDate(now)),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: AppPalette.onSurfaceMuted,
          ),
        ],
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
      color: AppPalette.primary,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            children: [
              const SizedBox(width: 16),
              const Icon(Icons.add_rounded, size: 20, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.addMeal,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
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
      color: AppPalette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppPalette.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shopping_cart_outlined,
                size: 18,
                color: AppPalette.primary,
              ),
              const SizedBox(width: 7),
              Text(
                l10n.bozor,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppPalette.primary,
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
        color: AppPalette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _cardBorder),
      ),
      child: items.isEmpty
          ? Center(
              child: Text(
                l10n.todayPlanEmpty,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppPalette.onSurfaceMuted,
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
                  child: Container(height: 1, color: AppPalette.surfaceVariant),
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
    final isLunch = item.slot == MealSlot.lunch;
    final circleColor = isLunch
        ? context.nutri.infoContainer
        : context.nutri.accentContainer;
    final iconColor = isLunch ? context.nutri.info : AppPalette.primary;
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
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: circleColor,
            ),
            child: Icon(icon, size: 16, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  mealSlotLabel(l10n, item.slot),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppPalette.onSurfaceMuted,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  item.nameUz,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppPalette.onSurface,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: item.checked
                ? context.nutri.accentContainer
                : AppPalette.accentContainer,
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
                      const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: AppPalette.primary,
                      ),
                    const SizedBox(width: 4),
                    Text(
                      l10n.homeEaten,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: AppPalette.primary,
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

class _AiChatCard extends StatelessWidget {
  const _AiChatCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Material(
      color: AppPalette.primaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: _cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppPalette.primary,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    size: 17,
                    color: AppPalette.onPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.homeAiCardTitle,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppPalette.onSurface,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        l10n.homeAiCardSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppPalette.onSurfaceMuted,
                          height: 1.15,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppPalette.primary,
                ),
              ],
            ),
          ),
        ),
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
  });

  final int waterMl;
  final int waterTargetMl;
  final double weightKg;
  final int streakDays;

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
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color foreground;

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
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelLarge?.copyWith(
              color: AppPalette.onSurface,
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
