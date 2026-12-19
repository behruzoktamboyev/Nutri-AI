import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../profile/presentation/paywall_sheet.dart';
import '../models/plan_models.dart';

class GroceryListScreen extends StatefulWidget {
  const GroceryListScreen({super.key, required this.initialPlan});

  final MealPlan initialPlan;

  @override
  State<GroceryListScreen> createState() => _GroceryListScreenState();
}

class _GroceryListScreenState extends State<GroceryListScreen> {
  late MealPlan _plan;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _plan = widget.initialPlan;
  }

  Future<void> _toggle(GroceryItem item) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .toggleGrocery(plan: _plan, groceryName: item.nameUz);
      if (!mounted) return;
      setState(() => _plan = updated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _changeFamily(int next) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .planRepository
          .setFamilySize(plan: _plan, familySize: next);
      if (!mounted) return;
      setState(() => _plan = updated);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final premium = AppScope.of(context).session.isPremium;
    final items = _plan.groceries;
    final checked = items.where((item) => item.checked).length;
    final total = items.length;
    final progress = total == 0 ? 0.0 : checked / total;
    final family = _plan.familySize.clamp(1, 10);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.groceriesTitle)),
      body: !premium
          ? AppEmptyState(
              icon: Icons.lock_outline_rounded,
              title: l10n.planLocked,
              actionLabel: l10n.planPremiumCta,
              onAction: () => showPaywallSheet(context, reason: l10n.planLocked),
            )
          : items.isEmpty
              ? AppEmptyState(
                  icon: Icons.shopping_basket_outlined,
                  title: l10n.groceryEmpty,
                )
              : RefreshIndicator(
                  onRefresh: () async => setState(() {}),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      l10n.groceriesProgress(checked, total),
                                      style: text.titleSmall,
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: l10n.remove,
                                    onPressed: _busy || family <= 1
                                        ? null
                                        : () => _changeFamily(family - 1),
                                    icon: const Icon(Icons.remove_rounded),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                    ),
                                    child: Text(
                                      l10n.familyMultiplier(family),
                                      style: text.labelLarge,
                                    ),
                                  ),
                                  IconButton.filledTonal(
                                    tooltip: l10n.add,
                                    onPressed: _busy || family >= 10
                                        ? null
                                        : () => _changeFamily(family + 1),
                                    icon: const Icon(Icons.add_rounded),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 8,
                                  backgroundColor:
                                      context.colors.surfaceContainerHighest,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...items.map((item) {
                        final scaled = item.amountG * family;
                        final amount = item.unit == 'ml'
                            ? formatGroceryMl(scaled)
                            : formatGroceryAmount(scaled);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Card(
                            child: CheckboxListTile(
                              value: item.checked,
                              onChanged: _busy ? null : (_) => _toggle(item),
                              title: Text(
                                item.nameUz,
                                style: text.bodyLarge?.copyWith(
                                  decoration: item.checked
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: item.checked
                                      ? context.nutri.muted
                                      : context.colors.onSurface,
                                ),
                              ),
                              subtitle: Text(amount, style: text.bodySmall),
                              secondary: Icon(
                                Icons.shopping_basket_outlined,
                                color: context.colors.primary,
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
    );
  }
}
