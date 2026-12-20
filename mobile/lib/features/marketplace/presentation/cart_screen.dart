import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/marketplace_models.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _openingCheckout = false;

  Future<void> _confirmClear() async {
    final l10n = context.l10n;
    final cart = AppScope.read(context).cart;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.clearCart),
        content: Text(l10n.emptyCartBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.clearCart),
          ),
        ],
      ),
    );
    if (confirmed == true) cart.clear();
  }

  Future<void> _openCheckout() async {
    if (_openingCheckout) return;
    setState(() => _openingCheckout = true);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const CheckoutScreen()),
    );
    if (mounted) setState(() => _openingCheckout = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cart = AppScope.of(context).cart;
    return ListenableBuilder(
      listenable: cart,
      builder: (context, _) {
        final lines = cart.lines;
        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.cartTitle),
            actions: [
              if (lines.isNotEmpty)
                IconButton(
                  tooltip: l10n.clearCart,
                  onPressed: _confirmClear,
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
            ],
          ),
          body: lines.isEmpty
              ? AppEmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: l10n.emptyCartTitle,
                  message: l10n.emptyCartBody,
                  actionLabel: l10n.cartEmptyCta,
                  onAction: () => Navigator.of(context).maybePop(),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 130),
                  children: [
                    if (cart.kitchenName != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.storefront_outlined,
                              size: 18,
                              color: context.colors.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                cart.kitchenName!,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ...lines.map(
                      (line) => _CartLineCard(
                        line: line,
                        onDecrement: () => cart.updateQuantity(
                          line.item.id,
                          line.quantity - 1,
                        ),
                        onIncrement: () => cart.updateQuantity(
                          line.item.id,
                          line.quantity + 1,
                        ),
                        onRemove: () {
                          cart.remove(line.item.id);
                          showAppSnackBar(context, l10n.cartItemRemoved);
                        },
                      ),
                    ),
                  ],
                ),
          bottomNavigationBar: lines.isEmpty
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.subtotal,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            formatUzs(cart.subtotalUzs),
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed:
                              _openingCheckout ? null : _openCheckout,
                          icon: const Icon(Icons.check_circle_outline_rounded),
                          label: Text(l10n.checkout),
                        ),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

class _CartLineCard extends StatelessWidget {
  const _CartLineCard({
    required this.line,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  final CartLine line;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final item = line.item;
    final canIncrement =
        line.quantity < item.remainingStock && line.quantity < item.dailyStockQty;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MealThumbnail(
                    label: item.nameUz,
                    imageUrl: item.imageUrl,
                    width: 48,
                    height: 48,
                    radius: 10,
                    icon: Icons.restaurant_rounded,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.nameUz,
                      style: text.titleSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.remove,
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Text(
                '${formatGrams(item.weightG)} · '
                '${formatKcal(item.kcal)} · '
                'O ${formatGrams(item.proteinG)} · '
                'Y ${formatGrams(item.fatG)} · '
                'U ${formatGrams(item.carbsG)}',
                style: text.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Text(
                    formatUzs(item.priceUzs),
                    style: text.titleSmall?.copyWith(
                      color: context.colors.primary,
                    ),
                  ),
                  const Spacer(),
                  IconButton.filledTonal(
                    tooltip: l10n.remove,
                    visualDensity: VisualDensity.compact,
                    onPressed: onDecrement,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${line.quantity}',
                      style: text.titleSmall,
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: l10n.add,
                    visualDensity: VisualDensity.compact,
                    onPressed: canIncrement ? onIncrement : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  formatUzs(line.lineTotalUzs),
                  style: text.labelLarge,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
