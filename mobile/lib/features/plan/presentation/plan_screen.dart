import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/models/diary_models.dart';
import '../../marketplace/presentation/marketplace_screen.dart';
import '../../profile/presentation/paywall_sheet.dart';
import '../models/plan_models.dart';
import 'grocery_list_screen.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plan = await AppScope.read(context)
          .dependencies
          .planRepository
          .getActivePlan();
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _selectedDay = 0;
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

  Future<void> _openGenerator() async {
    final profile = AppScope.of(context).session.profile;
    final generated = await showModalBottomSheet<MealPlan>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _PlanGeneratorSheet(
        initialDays: _plan?.daysCount == 1 ? 1 : 7,
        targetKcal: profile?.effectiveTargetKcal ?? 2000,
        initialBudget: profile?.budgetLevel ?? 'standard',
        initialCooking: profile?.homeCookingHabit ?? 'balanced',
      ),
    );
    if (generated != null && mounted) {
      setState(() {
        _plan = generated;
        _selectedDay = 0;
        _loading = false;
        _error = null;
      });
      showAppSnackBar(context, context.l10n.planUpdated);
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
      showAppSnackBar(context, l10n.planUpdated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggleSource(PlannedMealItem item) async {
    final plan = _plan;
    if (plan == null || _busy) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .toggleSource(plan: plan, itemId: item.id);
      if (!mounted) return;
      setState(() => _plan = updated);
      showAppSnackBar(context, context.l10n.planSourceToggled);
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
        builder: (_) => GroceryListScreen(initialPlan: plan),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openOrderBridge(PlannedMealItem item) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => MarketplaceScreen(initialQuery: item.nameUz),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final premium = session.isPremium;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.planTitle),
        actions: [
          IconButton(
            tooltip: l10n.planGeneratorTitle,
            onPressed: _busy ? null : _openGenerator,
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
          IconButton(
            tooltip: l10n.shoppingList,
            onPressed: _plan == null || _busy ? null : _openGroceries,
            icon: const Icon(Icons.shopping_basket_outlined),
          ),
        ],
      ),
      body: _loading
          ? const CardSkeletonList(count: 4)
          : _error != null
              ? AppErrorView(message: _error!, onRetry: _load)
              : _buildBody(context, premium),
    );
  }

  Widget _buildBody(BuildContext context, bool premium) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final plan = _plan;
    if (plan == null) {
      return AppEmptyState(
        icon: Icons.event_note_rounded,
        title: l10n.noPlan,
        message: l10n.planGeneratorBody,
        actionLabel: l10n.generatePlan,
        onAction: _openGenerator,
      );
    }
    final daysCount = plan.days.length;
    final selectedIndex = _selectedDay.clamp(0, daysCount - 1);
    final day = plan.days[selectedIndex];
    final today = DateTime.now();
    final start = today;
    final end = today.add(Duration(days: daysCount - 1));
    final planLocked = !premium && daysCount > 1;
    final currentDayLocked = !premium && selectedIndex > 0;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.planRange(
                    formatDayDate(start),
                    formatDayDate(end),
                    formatInt(plan.targetKcalPerDay),
                  ),
                  style: text.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _openGenerator,
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: Text(l10n.planDayRegenerate),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: daysCount,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final locked = !premium && index > 0;
                return ChoiceChip(
                  avatar: locked
                      ? const Icon(Icons.lock_outline_rounded, size: 16)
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
          ),
          const SizedBox(height: 12),
          if (planLocked) ...[
            Card(
              color: context.colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.workspace_premium_outlined,
                      color: context.colors.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.planLocked, style: text.bodySmall),
                          const SizedBox(height: 8),
                          FilledButton.tonal(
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
            const SizedBox(height: 12),
          ],
          if (currentDayLocked)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 40,
                      color: context.colors.primary,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.planLocked,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 12),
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
            _DaySummaryCard(day: day, targetKcal: plan.targetKcalPerDay),
            const SizedBox(height: 12),
            ...day.items.map(
              (item) => _PlanItemCard(
                item: item,
                busy: _busy,
                onSwap: () => _swapItem(item),
                onToggleSource: () => _toggleSource(item),
                onOrder: () => _openOrderBridge(item),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _regenerateDay,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l10n.regenerate),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _openGroceries,
                    icon: const Icon(Icons.shopping_basket_outlined),
                    label: Text(l10n.shoppingList),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DaySummaryCard extends StatelessWidget {
  const _DaySummaryCard({required this.day, required this.targetKcal});

  final MealPlanDay day;
  final int targetKcal;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final actual = day.totalKcal;
    final within = targetKcal > 0 &&
        actual >= targetKcal * 0.95 &&
        actual <= targetKcal * 1.05;
    final orderTotal = day.estimatedOrderTotalUzs;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.dayTotal(formatInt(actual), formatInt(targetKcal)),
                    style: text.titleSmall,
                  ),
                ),
                if (within)
                  AppPill(
                    label: l10n.withinTolerance,
                    background: context.nutri.accentContainer,
                    foreground: context.colors.secondary,
                    icon: Icons.check_circle_outline_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'O ${formatGrams(day.totalProtein)} · '
              'Y ${formatGrams(day.totalFat)} · '
              'U ${formatGrams(day.totalCarbs)}',
              style: text.bodySmall,
            ),
            if (orderTotal > 0) ...[
              const SizedBox(height: 4),
              Text(
                '${l10n.priceApprox}: ${formatUzs(orderTotal)}',
                style: text.bodySmall?.copyWith(color: context.colors.primary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlanItemCard extends StatelessWidget {
  const _PlanItemCard({
    required this.item,
    required this.busy,
    required this.onSwap,
    required this.onToggleSource,
    required this.onOrder,
  });

  final PlannedMealItem item;
  final bool busy;
  final VoidCallback onSwap;
  final VoidCallback onToggleSource;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    _slotIcon(item.slot),
                    size: 18,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      mealSlotLabel(l10n, item.slot),
                      style: text.labelLarge,
                    ),
                  ),
                  AppPill(
                    label: item.source == PlanMealSource.home
                        ? l10n.homeLabel
                        : l10n.orderLabel,
                    background: item.source == PlanMealSource.home
                        ? context.colors.surfaceContainerHighest
                        : context.nutri.accentContainer,
                    foreground: item.source == PlanMealSource.home
                        ? context.nutri.muted
                        : context.colors.secondary,
                    icon: item.source == PlanMealSource.home
                        ? Icons.home_outlined
                        : Icons.storefront_outlined,
                  ),
                  IconButton(
                    tooltip: l10n.swap,
                    onPressed: busy ? null : onSwap,
                    icon: const Icon(Icons.swap_horiz_rounded),
                  ),
                ],
              ),
              Text(item.nameUz, style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                '${formatGrams(item.weightG)} · ${formatKcal(item.kcal)}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                'O ${formatGrams(item.proteinG)} · '
                'Y ${formatGrams(item.fatG)} · '
                'U ${formatGrams(item.carbsG)}',
                style: text.bodySmall,
              ),
              if (item.source == PlanMealSource.home &&
                  item.ingredients.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  item.ingredients
                      .map((e) => '${e.nameUz} ${formatGrams(e.amountG)}')
                      .join(' · '),
                  style: text.bodySmall?.copyWith(
                    color: context.nutri.muted,
                  ),
                ),
              ],
              if (item.source == PlanMealSource.order &&
                  item.estimatedPriceUzs > 0) ...[
                const SizedBox(height: 4),
                Text(
                  '${l10n.priceApprox}: ${formatUzs(item.estimatedPriceUzs)}',
                  style: text.bodySmall?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SegmentedButton<PlanMealSource>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        ButtonSegment(
                          value: PlanMealSource.home,
                          icon: const Icon(Icons.home_outlined, size: 16),
                          label: Text(l10n.homeLabel),
                        ),
                        ButtonSegment(
                          value: PlanMealSource.order,
                          icon: const Icon(Icons.storefront_outlined, size: 16),
                          label: Text(l10n.orderLabel),
                        ),
                      ],
                      selected: {item.source},
                      onSelectionChanged: busy
                          ? null
                          : (value) {
                              if (value.first != item.source) onToggleSource();
                            },
                    ),
                  ),
                ],
              ),
              if (item.source == PlanMealSource.order) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: onOrder,
                    icon: const Icon(Icons.storefront_outlined),
                    label: Text(l10n.orderButton),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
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
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .swapItemTo(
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
              '${item.nameUz} · ${formatGrams(item.weightG)} · '
              '${formatKcal(item.kcal)}',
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
                      title: Text(option.nameUz),
                      subtitle: Text(
                        '${formatGrams(option.weightG)} · '
                        '${formatKcal(option.kcal)} · '
                        'O ${formatGrams(option.proteinG)} · '
                        'Y ${formatGrams(option.fatG)} · '
                        'U ${formatGrams(option.carbsG)}',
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
              onSelectionChanged: (value) => setState(() => _budget = value.first),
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
