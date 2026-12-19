import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diet_tables/presentation/diet_table_home_section.dart';
import '../../diet_tables/presentation/diet_tables_screen.dart';
import '../../diary/models/diary_models.dart';
import '../../diary/presentation/quick_add_sheet.dart';
import '../../marketplace/presentation/marketplace_screen.dart';
import '../../plan/models/plan_models.dart';
import '../../profile/models/profile_models.dart';
import '../../profile/presentation/weight_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenPlan,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenPlan;
  final VoidCallback onOpenProfile;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DailyDiary? _diary;
  MealPlan? _plan;
  List<RecentFood> _recent = const [];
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
        deps.diaryRepository.getRecentFoods(),
      ]);
      if (!mounted) return;
      setState(() {
        _diary = results[0] as DailyDiary;
        _plan = results[1] as MealPlan?;
        _recent = (results[2] as List<RecentFood>).take(3).toList();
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

  Future<void> _addWater(int amountMl) async {
    try {
      await AppScope.read(context).session.logWater(amountMl);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _openWaterSheet() async {
    final amount = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _WaterAmountSheet(),
    );
    if (amount != null && amount > 0 && mounted) {
      await _addWater(amount);
    }
  }

  Future<void> _openWeightSheet() async {
    final session = AppScope.read(context).session;
    final progress = session.progress;
    final current = progress?.currentWeightKg ??
        session.profile?.currentWeightKg ??
        70.0;
    final saved = await showAddWeightSheet(context, initialWeight: current);
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.weightSaved);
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

  Future<void> _openDietTables() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const DietTablesScreen()),
    );
  }

  Future<void> _openDelivery() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MarketplaceScreen()),
    );
    if (mounted) await _load(showLoading: false);
  }

  Future<void> _relog(RecentFood food) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await AppScope.read(context).dependencies.diaryRepository.addEntry(
            nameUz: food.nameUz,
            slot: defaultSlotForNow(),
            weightG: food.weightG,
            kcal: food.kcal,
            proteinG: food.proteinG,
            fatG: food.fatG,
            carbsG: food.carbsG,
            dishId: food.dishId,
          );
      if (!mounted) return;
      showAppSnackBar(context, l10n.entrySaved);
      await _load(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const CardSkeletonList(count: 5)
            : _error != null
                ? AppErrorView(
                    message: _error!,
                    onRetry: () => _load(),
                  )
                : RefreshIndicator(
                    onRefresh: () => _load(showLoading: false),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.greeting(
                                      session.user?.displayName ?? '',
                                    ),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    l10n.todayLabel(formatDayDate(now)),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: context.nutri.muted,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.profileTitle,
                              onPressed: widget.onOpenProfile,
                              icon: const Icon(Icons.account_circle_outlined),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _CaloriesHeroCard(
                          consumedKcal: _diary?.consumedKcal ?? 0,
                          targetKcal: profile?.effectiveTargetKcal ?? 2000,
                          consumedProtein: _diary?.consumedProtein ?? 0,
                          targetProtein: profile?.effectiveProteinG ?? 120,
                          consumedFat: _diary?.consumedFat ?? 0,
                          targetFat: profile?.effectiveFatG ?? 70,
                          consumedCarbs: _diary?.consumedCarbs ?? 0,
                          targetCarbs: profile?.effectiveCarbsG ?? 250,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: _quickAdd,
                                icon: const Icon(Icons.add_rounded),
                                label: Text(l10n.addMeal),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: _openDietTables,
                                icon: const Icon(Icons.grid_view_rounded),
                                label: Text(l10n.dietTableTitle),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _openDelivery,
                            icon: const Icon(Icons.delivery_dining_rounded),
                            label: Text(l10n.deliveryPageTitle),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _QuickMetricCard(
                                icon: Icons.water_drop_outlined,
                                label: l10n.water,
                                value: formatInt(progress?.todayWaterMl ?? 0),
                                unit: 'ml',
                                subtitle: l10n.waterTargetLabel(
                                  formatMl(progress?.targetWaterMl ??
                                      profile?.effectiveWaterMl ??
                                      2000),
                                ),
                                actionLabel: l10n.waterAdd,
                                onAction: () => _addWater(250),
                                onLongPress: _openWaterSheet,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _QuickMetricCard(
                                icon: Icons.monitor_weight_outlined,
                                label: l10n.weight,
                                value: formatDecimalTrimmed(
                                  progress?.currentWeightKg ??
                                      profile?.currentWeightKg ??
                                      0,
                                ),
                                unit: 'kg',
                                subtitle: _weightTrendText(
                                  context,
                                  progress?.weightHistory ?? const [],
                                ),
                                actionLabel: l10n.weightAdd,
                                onAction: _openWeightSheet,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _QuickMetricCard(
                                icon: Icons.local_fire_department_outlined,
                                label: l10n.streak,
                                value:
                                    '${l10n.streakDays(progress?.streakDays ?? 0)}',
                                subtitle: (progress?.streakDays ?? 0) <= 0
                                    ? l10n.streakStart
                                    : l10n.streakContinue,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SectionHeader(
                          title: l10n.todaysPlan,
                          actionLabel: l10n.viewAll,
                          onAction: widget.onOpenPlan,
                        ),
                        _buildPlanSection(context),
                        const SizedBox(height: 18),
                        DietTableHomeSection(profile: profile),
                        const SizedBox(height: 18),
                        SectionHeader(title: l10n.recentMeals),
                        if (_recent.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text(
                              l10n.noRecent,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: context.nutri.muted),
                            ),
                          )
                        else
                          ..._recent.map(
                            (food) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Card(
                                child: ListTile(
                                  dense: true,
                                  leading: Icon(
                                    Icons.restaurant_menu_rounded,
                                    color: context.colors.primary,
                                  ),
                                  title: Text(food.nameUz),
                                  subtitle: Text(
                                    '${formatGrams(food.weightG)} · '
                                    '${formatKcal(food.kcal)}',
                                  ),
                                  trailing: TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _relog(food),
                                    child: Text(l10n.relog),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
      ),
    );
  }

  String _weightTrendText(
    BuildContext context,
    List<WeightLog> history,
  ) {
    final l10n = context.l10n;
    if (history.length < 2) return l10n.weightTrendFlat;
    final latest = history.last.weightKg;
    final previous = history[history.length - 2].weightKg;
    final diff = latest - previous;
    if (diff < -0.05) {
      return l10n.weightTrendDown(formatDecimalTrimmed(diff.abs()));
    }
    if (diff > 0.05) {
      return l10n.weightTrendUp(formatDecimalTrimmed(diff));
    }
    return l10n.weightTrendFlat;
  }

  Widget _buildPlanSection(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final plan = _plan;
    if (plan == null || plan.days.isEmpty) {
      return Card(
        color: context.colors.primaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome_rounded,
                color: context.colors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l10n.noPlanTitle, style: text.titleSmall),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: widget.onOpenPlan,
                child: Text(l10n.goToPlan),
              ),
            ],
          ),
        ),
      );
    }
    final day = plan.days.first;
    if (day.items.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(l10n.todayPlanEmpty, style: text.bodyMedium),
        ),
      );
    }
    return Column(
      children: day.items.map((item) {
        final checked = item.checked;
        final pending = _pendingItemId == item.id.hashCode;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        _slotIcon(item.slot),
                        size: 16,
                        color: context.colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${mealSlotLabel(l10n, item.slot)} · '
                          '${item.nameUz}',
                          style: text.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '${formatGrams(item.weightG)} · '
                        '${formatKcal(item.kcal)}',
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: checked
                        ? AppPill(
                            label: l10n.ateAsPlanned,
                            background: context.nutri.accentContainer,
                            foreground: context.colors.secondary,
                            icon: Icons.check_circle_rounded,
                          )
                        : OutlinedButton.icon(
                            onPressed: pending
                                ? null
                                : () => _logPlanItem(item),
                            icon: pending
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                  ),
                            label: Text(l10n.ateAsPlanned),
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              minimumSize: const Size(48, 36),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  IconData _slotIcon(MealSlot slot) {
    return switch (slot) {
      MealSlot.breakfast => Icons.free_breakfast_outlined,
      MealSlot.lunch => Icons.lunch_dining_outlined,
      MealSlot.dinner => Icons.dinner_dining_outlined,
      MealSlot.snack => Icons.cookie_outlined,
    };
  }
}

class _CaloriesHeroCard extends StatelessWidget {
  const _CaloriesHeroCard({
    required this.consumedKcal,
    required this.targetKcal,
    required this.consumedProtein,
    required this.targetProtein,
    required this.consumedFat,
    required this.targetFat,
    required this.consumedCarbs,
    required this.targetCarbs,
  });

  final double consumedKcal;
  final int targetKcal;
  final double consumedProtein;
  final int targetProtein;
  final double consumedFat;
  final int targetFat;
  final double consumedCarbs;
  final int targetCarbs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final remaining = targetKcal - consumedKcal;
    final over = remaining < 0;
    final ratio = targetKcal <= 0
        ? 0.0
        : (consumedKcal / targetKcal).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(l10n.remainingKcal, style: text.labelLarge)),
                Text(
                  l10n.ofKcal(
                    formatInt(consumedKcal),
                    formatInt(targetKcal),
                  ),
                  style: text.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (over)
              Text(
                l10n.overKcal(formatInt(remaining.abs())),
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: context.nutri.warning,
                ),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    formatInt(remaining),
                    style: text.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text('kcal', style: text.titleMedium),
                ],
              ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor: context.colors.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(
                  over ? context.nutri.warning : context.colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 14),
            MacroProgressBar(
              label: l10n.protein,
              value: consumedProtein,
              target: targetProtein.toDouble(),
              color: context.colors.primary,
            ),
            MacroProgressBar(
              label: l10n.fat,
              value: consumedFat,
              target: targetFat.toDouble(),
              color: context.nutri.fat,
            ),
            MacroProgressBar(
              label: l10n.carbs,
              value: consumedCarbs,
              target: targetCarbs.toDouble(),
              color: context.nutri.accent,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickMetricCard extends StatelessWidget {
  const _QuickMetricCard({
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.onLongPress,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 16, color: context.colors.primary),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      label,
                      style: text.labelMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      value,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (unit != null) ...[
                      const SizedBox(width: 3),
                      Text(unit!, style: text.labelSmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: text.labelSmall?.copyWith(color: context.nutri.muted),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(48, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      alignment: Alignment.centerLeft,
                    ),
                    child: Text(
                      actionLabel!,
                      style: text.labelMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WaterAmountSheet extends StatefulWidget {
  const _WaterAmountSheet();

  @override
  State<_WaterAmountSheet> createState() => _WaterAmountSheetState();
}

class _WaterAmountSheetState extends State<_WaterAmountSheet> {
  final TextEditingController _controller = TextEditingController(text: '250');
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final amount = int.tryParse(_controller.text.trim());
    if (amount == null || amount < 1 || amount > 5000) {
      setState(() => _error = l10n.invalidNumber);
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    const presets = [100, 250, 500, 750, 1000];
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
            Text(l10n.water, style: text.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: presets
                  .map(
                    (ml) => ChoiceChip(
                      label: Text('$ml ml'),
                      selected: _controller.text.trim() == '$ml',
                      onSelected: (_) {
                        _controller.text = '$ml';
                        setState(() => _error = null);
                      },
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'ml',
                prefixIcon: const Icon(Icons.water_drop_outlined),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submit,
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );
  }
}
