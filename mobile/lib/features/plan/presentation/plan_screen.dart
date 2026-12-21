import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/models/diary_models.dart';
import '../../dishes/domain/cooking_manuals.dart';
import '../../ingredients/presentation/ingredients_page.dart';
import '../../profile/presentation/paywall_sheet.dart';
import '../models/plan_models.dart';

class PlanScreen extends StatefulWidget {
  const PlanScreen({super.key});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  MealPlan? _plan;
  bool _loading = true;
  String? _error;
  int _selectedDay = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final deps = AppScope.read(context).dependencies;
    final userId = AppScope.read(context).session.user?.id;
    final cached = userId == null ? null : deps.cache.readPlan(userId);
    _plan = cached;
    _loading = cached == null;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _load(showLoading: false),
    );
  }

  Future<void> _writePlanCache(MealPlan? plan) async {
    if (plan == null || !mounted) return;
    final userId = AppScope.read(context).session.user?.id;
    if (userId == null) return;
    await AppScope.read(context).dependencies.cache.writePlan(userId, plan);
  }

  Future<void> _load({bool showLoading = true}) async {
    if (!mounted) return;
    if (showLoading && _plan == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final plan = await deps.planRepository.getActivePlan();
      if (!mounted) return;
      setState(() {
        _plan = plan;
        if (plan == null) {
          _selectedDay = 0;
        } else if (_selectedDay >= plan.days.length) {
          _selectedDay = 0;
        }
        _loading = false;
        _error = null;
      });
      await _writePlanCache(plan);
    } catch (error) {
      if (!mounted) return;
      if (_plan == null) {
        setState(() {
          _error = apiErrorMessage(context, error);
          _loading = false;
        });
      }
    }
  }

  Future<void> _generatePlan() async {
    if (_busy) return;
    final session = AppScope.of(context).session;
    final profile = session.profile;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final plan =
          await AppScope.read(context).dependencies.planRepository.generatePlan(
                daysCount: session.isPremium ? 7 : 1,
                targetKcalPerDay: profile?.effectiveTargetKcal ?? 2000,
              );
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _selectedDay = 0;
        _loading = false;
        _error = null;
      });
      await _writePlanCache(plan);
      if (!mounted) return;
      showAppSnackBar(context, l10n.planUpdated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _swapItem(PlannedMealItem item) async {
    final plan = _plan;
    if (plan == null || _busy) return;
    final l10n = context.l10n;
    final premium = await ensurePremium(context, reason: l10n.planLocked);
    if (!premium || !mounted) return;
    final result = await showModalBottomSheet<MealPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _SwapSheet(plan: plan, item: item),
    );
    if (result != null && mounted) {
      setState(() => _plan = result);
      await _writePlanCache(result);
      if (!mounted) return;
      showAppSnackBar(context, l10n.planItemSwapped);
    }
  }

  Future<void> _regenerateDay() async {
    final plan = _plan;
    if (plan == null || _busy) return;
    final l10n = context.l10n;
    final premium = await ensurePremium(context, reason: l10n.planLocked);
    if (!premium || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.planDayRegenerate),
        content: Text(l10n.regenerateConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.regenerate),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .regenerateDay(plan: plan, dayIndex: _selectedDay);
      if (!mounted) return;
      setState(() => _plan = updated);
      await _writePlanCache(updated);
      if (!mounted) return;
      showAppSnackBar(context, l10n.planUpdated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openGroceries() async {
    final plan = _plan;
    if (plan == null) return;
    final l10n = context.l10n;
    final premium = await ensurePremium(context, reason: l10n.planLocked);
    if (!premium || !mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => IngredientsPage(initialPlan: plan),
      ),
    );
    if (mounted) await _load();
  }

  ListView _primaryList(BuildContext context, List<Widget> children) {
    final sc = context.sc;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        sc.gap(12),
        sc.gap(8),
        sc.gap(12),
        sc.gap(12),
      ),
      children: children,
    );
  }

  Widget _fillViewport(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: child,
        ),
      ),
    );
  }

  Future<void> _refresh() => _load(showLoading: false);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final premium = session.isPremium;
    final plan = _plan;
    final Widget content;
    if (_loading && plan == null) {
      content = _primaryList(context, const [CardSkeletonList(count: 4)]);
    } else if (_error != null && plan == null) {
      content = _fillViewport(
        AppErrorView(message: _error!, onRetry: _load),
      );
    } else if (plan == null) {
      content = _fillViewport(
        AppEmptyState(
          icon: Icons.event_note_rounded,
          title: l10n.noPlan,
          message: l10n.planGeneratorBody,
          actionLabel: l10n.generatePlan,
          onAction: _generatePlan,
        ),
      );
    } else {
      content = _buildBody(context, premium, plan);
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.planTitle),
        actions: [
          IconButton(
            tooltip: l10n.planGeneratorTitle,
            onPressed: _busy ? null : _generatePlan,
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        notificationPredicate: (notification) => notification.depth == 0,
        child: content,
      ),
    );
  }

  Widget _buildBody(BuildContext context, bool premium, MealPlan plan) {
    final l10n = context.l10n;
    final sc = context.sc;
    final text = Theme.of(context).textTheme;
    final daysCount = plan.days.length;
    final selectedIndex = _selectedDay.clamp(0, daysCount - 1);
    final day = plan.days[selectedIndex];
    final today = DateTime.now();
    final start = today;
    final end = today.add(Duration(days: daysCount - 1));
    final planLocked = !premium && daysCount > 1;
    final currentDayLocked = !premium && selectedIndex > 0;
    final profile = AppScope.of(context).session.profile;
    final macroTargets = _DailyMacroTargets(
      protein: (profile?.effectiveProteinG ?? 120).toDouble(),
      fat: (profile?.effectiveFatG ?? 70).toDouble(),
      carbs: (profile?.effectiveCarbsG ?? 250).toDouble(),
    );
    final mealBlocks = <Widget>[];
    for (final slot in MealSlot.values) {
      final items = day.items.where((item) => item.slot == slot).toList();
      if (items.isEmpty) continue;
      if (mealBlocks.isNotEmpty) mealBlocks.add(SizedBox(height: sc.gap(8)));
      mealBlocks.add(
        _MealSlotBlock(
          slot: slot,
          items: items,
          targets: macroTargets,
          busy: _busy,
          onSwap: _swapItem,
        ),
      );
    }
    return _primaryList(context, [
      Row(
        children: [
          Expanded(
            child: Text(
              l10n.planRange(
                formatDayDate(
                  start,
                  Localizations.localeOf(context).languageCode,
                ),
                formatDayDate(
                  end,
                  Localizations.localeOf(context).languageCode,
                ),
                formatInt(plan.targetKcalPerDay),
              ),
              style: text.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: _busy ? null : _generatePlan,
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.auto_awesome_rounded, size: 16),
            label: Text(l10n.planGeneratorTitle),
          ),
        ],
      ),
      SizedBox(height: sc.gap(6)),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.only(right: sc.gap(2)),
        child: Row(
          children: [
            for (var index = 0; index < daysCount; index++) ...[
              if (index > 0) SizedBox(width: sc.gap(6)),
              Builder(
                builder: (context) {
                  final locked = !premium && index > 0;
                  return ChoiceChip(
                    labelPadding: EdgeInsets.symmetric(horizontal: sc.gap(4)),
                    avatar: locked
                        ? Icon(
                            Icons.lock_outline_rounded,
                            size: sc.s(15, min: 13, max: 18),
                          )
                        : null,
                    label: Text(l10n.dayLabel(index + 1)),
                    selected: selectedIndex == index,
                    onSelected: (_) async {
                      if (locked) {
                        final opened = await ensurePremium(
                          context,
                          reason: l10n.planLocked,
                        );
                        if (!opened || !mounted) return;
                      }
                      setState(() => _selectedDay = index);
                    },
                  );
                },
              ),
            ],
          ],
        ),
      ),
      SizedBox(height: sc.gap(8)),
      _IngredientsCard(
        onTap: _busy ? null : _openGroceries,
      ),
      SizedBox(height: sc.gap(8)),
      if (planLocked) ...[
        Card(
          color: context.colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.workspace_premium_outlined,
                  color: context.colors.primary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.planLocked, style: text.bodySmall),
                      const SizedBox(height: 6),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () =>
                            showPaywallSheet(context, reason: l10n.planLocked),
                        child: Text(l10n.planPremiumCta),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
      if (currentDayLocked)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: context.colors.primary,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.planLocked,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () =>
                      showPaywallSheet(context, reason: l10n.planLocked),
                  child: Text(l10n.planPremiumCta),
                ),
              ],
            ),
          ),
        )
      else ...[
        ...mealBlocks,
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _busy ? null : _regenerateDay,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(l10n.regenerate),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _openGroceries,
                icon: const Icon(Icons.shopping_basket_outlined, size: 18),
                label: Text(l10n.shoppingList),
              ),
            ),
          ],
        ),
      ],
    ]);
  }
}

class _DailyMacroTargets {
  const _DailyMacroTargets({
    required this.protein,
    required this.fat,
    required this.carbs,
  });

  final double protein;
  final double fat;
  final double carbs;
}

class _IngredientsCard extends StatelessWidget {
  const _IngredientsCard({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    return Material(
      borderRadius: BorderRadius.circular(sc.radius(18)),
      clipBehavior: Clip.antiAlias,
      color: Colors.transparent,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0C3225), AppPalette.primary],
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sc.gap(14),
              vertical: sc.gap(13),
            ),
            child: Row(
              children: [
                Container(
                  width: sc.s(42, min: 38, max: 48),
                  height: sc.s(42, min: 38, max: 48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(sc.radius(13)),
                  ),
                  child: Icon(
                    Icons.shopping_basket_rounded,
                    color: Colors.white,
                    size: sc.s(23, min: 20, max: 27),
                  ),
                ),
                SizedBox(width: sc.gap(12)),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.shoppingList,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                      SizedBox(height: sc.gap(3)),
                      Text(
                        l10n.planIngredientsHint,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.74),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: sc.gap(8)),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: sc.s(22, min: 19, max: 26),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MealSlotBlock extends StatelessWidget {
  const _MealSlotBlock({
    required this.slot,
    required this.items,
    required this.targets,
    required this.busy,
    required this.onSwap,
  });

  final MealSlot slot;
  final List<PlannedMealItem> items;
  final _DailyMacroTargets targets;
  final bool busy;
  final ValueChanged<PlannedMealItem> onSwap;

  IconData get _icon => switch (slot) {
        MealSlot.breakfast => Icons.wb_sunny_outlined,
        MealSlot.lunch => Icons.lunch_dining_outlined,
        MealSlot.dinner => Icons.dinner_dining_outlined,
        MealSlot.snack => Icons.cookie_outlined,
      };

  Color _tint(BuildContext context) => switch (slot) {
        MealSlot.breakfast => context.nutri.warningContainer,
        MealSlot.lunch => context.nutri.infoContainer,
        MealSlot.dinner => context.nutri.accentContainer,
        MealSlot.snack => context.colors.surfaceVariant,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final accent = _tint(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 0, 2, 5),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: accent,
                  shape: BoxShape.circle,
                ),
                child: Icon(_icon, size: 15, color: context.colors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  mealSlotLabel(l10n, slot),
                  style: text.titleSmall,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${items.length}',
                  style: text.labelSmall?.copyWith(
                    color: context.nutri.muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 6),
          _PlanMealCard(
            item: items[i],
            slot: slot,
            targets: targets,
            busy: busy,
            onSwap: () => onSwap(items[i]),
          ),
        ],
      ],
    );
  }
}

class _PlanMealCard extends StatelessWidget {
  const _PlanMealCard({
    required this.item,
    required this.slot,
    required this.targets,
    required this.busy,
    required this.onSwap,
  });

  final PlannedMealItem item;
  final MealSlot slot;
  final _DailyMacroTargets targets;
  final bool busy;
  final VoidCallback onSwap;

  IconData get _icon => switch (slot) {
        MealSlot.breakfast => Icons.wb_sunny_outlined,
        MealSlot.lunch => Icons.lunch_dining_outlined,
        MealSlot.dinner => Icons.dinner_dining_outlined,
        MealSlot.snack => Icons.cookie_outlined,
      };

  int _macroPercent(double value, double target) {
    if (target <= 0 || value <= 0) return 0;
    return ((value / target) * 100).round();
  }

  void _openDetails(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final displayName = context.foodName(
      item.nameUz,
      nameRu: item.nameRu,
      nameEn: item.nameEn,
    );
    final steps = CookingManuals.resolve(name: item.nameUz);
    final proteinPercent = _macroPercent(item.proteinG, targets.protein);
    final fatPercent = _macroPercent(item.fatG, targets.fat);
    final carbsPercent = _macroPercent(item.carbsG, targets.carbs);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.68,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
          children: [
            MealThumbnail(
              label: displayName,
              width: double.infinity,
              height: 156,
              radius: 16,
              icon: _icon,
            ),
            const SizedBox(height: 10),
            Text(displayName, style: text.titleLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _DetailStat(
                  label: l10n.portion,
                  value: context.nutrition.grams(item.weightG),
                ),
                _DetailStat(
                  label: l10n.historyChartKcal,
                  value: context.nutrition.kcal(item.kcal),
                ),
                _DetailStat(
                  label: l10n.protein,
                  value: context.nutrition.grams(item.proteinG),
                ),
                _DetailStat(
                  label: l10n.fat,
                  value: context.nutrition.grams(item.fatG),
                ),
                _DetailStat(
                  label: l10n.carbs,
                  value: context.nutrition.grams(item.carbsG),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${l10n.protein} $proteinPercent% · '
              '${l10n.fat} $fatPercent% · '
              '${l10n.carbs} $carbsPercent%',
              style: text.bodySmall?.copyWith(
                color: context.nutri.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (item.ingredients.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(l10n.ingredientsTitle, style: text.titleSmall),
              const SizedBox(height: 6),
              ...item.ingredients.map(
                (ing) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      MealThumbnail(
                        label: context.foodName(
                          ing.nameUz,
                          nameRu: ing.nameRu,
                          nameEn: ing.nameEn,
                        ),
                        width: 28,
                        height: 28,
                        radius: 7,
                        icon: Icons.eco_outlined,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.foodName(
                            ing.nameUz,
                            nameRu: ing.nameRu,
                            nameEn: ing.nameEn,
                          ),
                          style: text.bodySmall,
                        ),
                      ),
                      Text(
                        context.nutrition.grams(ing.amountG),
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (steps.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(l10n.stepsTitle, style: text.titleSmall),
              const SizedBox(height: 8),
              ...List.generate(steps.length, (i) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 11,
                        backgroundColor: context.colors.primaryContainer,
                        child: Text(
                          '${i + 1}',
                          style: text.labelSmall?.copyWith(
                            color: context.colors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: Text(steps[i], style: text.bodySmall)),
                    ],
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    final text = Theme.of(context).textTheme;
    final proteinPercent = _macroPercent(item.proteinG, targets.protein);
    final fatPercent = _macroPercent(item.fatG, targets.fat);
    final carbsPercent = _macroPercent(item.carbsG, targets.carbs);
    final displayName = context.foodName(
      item.nameUz,
      nameRu: item.nameRu,
      nameEn: item.nameEn,
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _openDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.all(sc.gap(4)),
              child: MealThumbnail(
                label: displayName,
                width: double.infinity,
                height: sc.s(134, min: 118, max: 156),
                radius: sc.radius(14),
                icon: _icon,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                sc.gap(10),
                sc.gap(1),
                sc.gap(6),
                sc.gap(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  SizedBox(height: sc.gap(3)),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          '${l10n.protein} $proteinPercent% · '
                          '${l10n.fat} $fatPercent% · '
                          '${l10n.carbs} $carbsPercent%',
                          style: text.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Tooltip(
                        message: l10n.swap,
                        child: TextButton.icon(
                          onPressed: busy ? null : onSwap,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.symmetric(
                              horizontal: sc.gap(8),
                            ),
                            minimumSize: Size(0, sc.tap(40)),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            visualDensity: VisualDensity.compact,
                          ),
                          icon: Icon(
                            Icons.swap_horiz_rounded,
                            size: sc.s(17, min: 15, max: 20),
                          ),
                          label: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: sc.s(86)),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                l10n.swap,
                                maxLines: 1,
                                style: text.labelMedium,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailStat extends StatelessWidget {
  const _DetailStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: context.colors.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: text.labelSmall?.copyWith(color: context.nutri.muted),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _SwapSheet extends StatefulWidget {
  const _SwapSheet({required this.plan, required this.item});

  final MealPlan plan;
  final PlannedMealItem item;

  @override
  State<_SwapSheet> createState() => _SwapSheetState();
}

class _SwapSheetState extends State<_SwapSheet> {
  bool _loading = false;
  String? _error;

  Future<void> _swapRandom() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .swapItem(plan: widget.plan, itemId: widget.item.id);
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  Future<void> _chooseAlternative(PlannedMealItem template) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final updated =
          await AppScope.read(context).dependencies.planRepository.swapItemTo(
                plan: widget.plan,
                itemId: widget.item.id,
                template: template,
              );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final repo = AppScope.read(context).dependencies.planRepository;
    final item = widget.item;
    final alternatives = repo
        .alternativesFor(item.slot)
        .where((option) => option.nameUz != item.nameUz)
        .toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.swapTitle, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${context.foodName(item.nameUz, nameRu: item.nameRu, nameEn: item.nameEn)} · '
              '${context.nutrition.grams(item.weightG)} · '
              '${context.nutrition.kcal(item.kcal)}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            if (_error != null) ...[
              InlineErrorBanner(message: _error!),
              const SizedBox(height: 10),
            ],
            if (alternatives.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.noAlternatives, style: text.bodyMedium),
              )
            else
              ...alternatives.map(
                (option) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      enabled: !_loading,
                      title: Text(
                        context.foodName(
                          option.nameUz,
                          nameRu: option.nameRu,
                          nameEn: option.nameEn,
                        ),
                      ),
                      subtitle: Text(
                        '${context.nutrition.grams(option.weightG)} · '
                        '${context.nutrition.kcal(option.kcal)} · '
                        '${l10n.protein} ${context.nutrition.grams(option.proteinG)} · '
                        '${l10n.fat} ${context.nutrition.grams(option.fatG)} · '
                        '${l10n.carbs} ${context.nutrition.grams(option.carbsG)}',
                      ),
                      trailing: const Icon(Icons.swap_horiz_rounded),
                      onTap: () => _chooseAlternative(option),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _loading ? null : _swapRandom,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.shuffle_rounded),
              label: Text(l10n.swapRandom),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.withinTolerance,
              textAlign: TextAlign.center,
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _PlanGeneratorSheet extends StatefulWidget {
  const _PlanGeneratorSheet({
    required this.initialDays,
    required this.targetKcal,
    required this.initialBudget,
    required this.initialCooking,
  });

  final int initialDays;
  final int targetKcal;
  final String initialBudget;
  final String initialCooking;

  @override
  State<_PlanGeneratorSheet> createState() => _PlanGeneratorSheetState();
}

class _PlanGeneratorSheetState extends State<_PlanGeneratorSheet> {
  late final TextEditingController _kcalController;
  late int _days;
  late String _budget;
  late String _cooking;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _days = widget.initialDays == 1 ? 1 : 7;
    _kcalController = TextEditingController(text: widget.targetKcal.toString());
    _budget = widget.initialBudget;
    _cooking = widget.initialCooking;
  }

  @override
  void dispose() {
    _kcalController.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final l10n = context.l10n;
    final target = int.tryParse(_kcalController.text.trim());
    if (target == null || target < 800 || target > 6000) {
      setState(() => _error = l10n.invalidNumber);
      return;
    }
    if (_days > 1) {
      final premium = await ensurePremium(context, reason: l10n.planLocked);
      if (!premium || !mounted) return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plan = await AppScope.read(context)
          .dependencies
          .planRepository
          .generatePlan(daysCount: _days, targetKcalPerDay: target);
      if (!mounted) return;
      Navigator.of(context).pop(plan);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.planGeneratorTitle, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(l10n.planGeneratorBody, style: text.bodySmall),
            const SizedBox(height: 14),
            if (_error != null) ...[
              InlineErrorBanner(message: _error!),
              const SizedBox(height: 10),
            ],
            SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 1, label: Text(l10n.oneDay)),
                ButtonSegment(
                  value: 7,
                  icon: const Icon(Icons.workspace_premium_outlined, size: 16),
                  label: Text(l10n.weekPlan),
                ),
              ],
              selected: {_days},
              onSelectionChanged: (value) =>
                  setState(() => _days = value.first),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _kcalController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.dailyKcal,
                suffixText: 'kcal',
                prefixIcon: const Icon(Icons.local_fire_department_outlined),
              ),
            ),
            const SizedBox(height: 14),
            Text(l10n.homeCookingLabel, style: text.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'mostly_home',
                  label: Text(l10n.habitMostlyHome),
                ),
                ButtonSegment(
                  value: 'balanced',
                  label: Text(l10n.habitBalanced),
                ),
                ButtonSegment(
                  value: 'mostly_order',
                  label: Text(l10n.habitMostlyOrder),
                ),
              ],
              selected: {_cooking},
              onSelectionChanged: (value) =>
                  setState(() => _cooking = value.first),
            ),
            const SizedBox(height: 14),
            Text(l10n.budgetLabel, style: text.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'economy',
                  label: Text(l10n.budgetEconomy),
                ),
                ButtonSegment(
                  value: 'standard',
                  label: Text(l10n.budgetStandard),
                ),
                ButtonSegment(
                  value: 'flexible',
                  label: Text(l10n.budgetFlexible),
                ),
              ],
              selected: {_budget},
              onSelectionChanged: (value) =>
                  setState(() => _budget = value.first),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.resultNote,
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _loading ? null : _generate,
              icon: _loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_awesome_rounded),
              label: Text(_loading ? l10n.generatingPlan : l10n.generatePlan),
            ),
          ],
        ),
      ),
    );
  }
}
