import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../diary/presentation/diary_screen.dart';
import '../models/marketplace_models.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
    this.justPlaced = false,
  });

  final String orderId;
  final FoodOrder? initialOrder;
  final bool justPlaced;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  FoodOrder? _order;
  bool _loading = true;
  String? _error;
  bool _cancelling = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    if (_order != null) _loading = false;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _refresh(showLoading: _order == null));
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        final order = _order;
        if (!mounted || order == null || !order.status.isActive) return;
        _refresh(showLoading: false);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _refresh({bool showLoading = true}) async {
    if (showLoading && mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final orders = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .getOrders();
      if (!mounted) return;
      final updated = orders.where((order) => order.id == widget.orderId);
      setState(() {
        _order = updated.isEmpty ? null : updated.first;
        _loading = false;
        _error = updated.isEmpty ? context.l10n.orderNotFound : null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (_order == null) _error = apiErrorMessage(context, error);
        _loading = false;
      });
    }
  }

  Future<void> _cancelOrder() async {
    final order = _order;
    if (order == null || _cancelling) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.orderCancelConfirm),
        content: Text(
          '${l10n.orderNumber}: ${order.id}\n${l10n.total}: '
          '${formatUzs(order.totalUzs)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.no),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      final updated = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .cancelOrder(order.id);
      if (!mounted) return;
      setState(() {
        _order = updated;
        _cancelling = false;
      });
      showAppSnackBar(context, l10n.orderCancelledSuccess);
    } catch (error) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _openSupportNote() async {
    final order = _order;
    if (order == null) return;
    final l10n = context.l10n;
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _SupportNoteSheet(orderId: order.id),
    );
    if (sent == true && mounted) {
      showAppSnackBar(context, l10n.supportNoteSent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderDetails),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: () => _refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _loading && _order == null
          ? const CardSkeletonList(count: 4)
          : _error != null && _order == null
              ? AppErrorView(message: _error!, onRetry: _refresh)
              : _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final order = _order;
    if (order == null) {
      return AppEmptyState(
        icon: Icons.receipt_long_outlined,
        title: l10n.orderNotFound,
      );
    }
    final cancellable = order.status == OrderStatus.pending ||
        order.status == OrderStatus.confirmed ||
        order.status == OrderStatus.preparing;
    return RefreshIndicator(
      onRefresh: () => _refresh(showLoading: false),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (widget.justPlaced) ...[
            Card(
              color: context.nutri.accentContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: context.colors.secondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.orderSuccessTitle,
                            style: text.titleSmall?.copyWith(
                              color: context.colors.secondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.orderSuccessBody(order.id),
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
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
                          order.kitchenName,
                          style: text.titleMedium,
                        ),
                      ),
                      NutritionStatusPill(status: order.status),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${l10n.orderNumber}: ${order.id}',
                    style: text.bodySmall,
                  ),
                  Text(
                    '${l10n.orderDate}: ${formatShortDate(order.createdAt)} · '
                    '${formatClock(order.createdAt)}',
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (!order.status.isActive)
            _StatusBanner(status: order.status)
          else
            _OrderTimeline(status: order.status),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.orderItems, style: text.titleSmall),
                  const Divider(height: 18),
                  ...order.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MealThumbnail(
                            label: context.foodName(item.nameUz),
                            width: 44,
                            height: 44,
                            radius: 10,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${context.foodName(item.nameUz)} × ${item.quantity}',
                                        style: text.bodyLarge,
                                      ),
                                    ),
                                    Text(
                                      formatUzs(item.priceUzs * item.quantity),
                                      style: text.bodyLarge,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${context.nutrition.grams(item.weightG)} · '
                                  '${context.nutrition.kcal(item.kcal)} · '
                                  '${context.nutrition.macrosLine(protein: item.proteinG, fat: item.fatG, carbs: item.carbsG)}',
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 8),
                  _TotalRow(label: l10n.subtotal, value: order.subtotalUzs),
                  const SizedBox(height: 4),
                  _TotalRow(
                    label: l10n.deliveryFee,
                    value: order.deliveryFeeUzs,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.total, style: text.titleSmall),
                      ),
                      Text(
                        formatUzs(order.totalUzs),
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.colors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _InfoRow(
                    icon: Icons.location_on_outlined,
                    label: l10n.orderAddress,
                    value: '${order.address} · ${order.zoneName}',
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    label: l10n.deliveryWindow,
                    value: deliveryWindowLabel(l10n, order.deliveryWindow),
                  ),
                  const SizedBox(height: 8),
                  _InfoRow(
                    icon: Icons.payments_outlined,
                    label: l10n.paymentLabel,
                    value: paymentMethodLabel(l10n, order.paymentMethod),
                  ),
                  if (order.comment != null &&
                      order.comment!.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    _InfoRow(
                      icon: Icons.notes_rounded,
                      label: l10n.commentLabel,
                      value: order.comment!,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (order.status == OrderStatus.delivered) ...[
            const SizedBox(height: 12),
            Card(
              color: context.nutri.accentContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(
                      Icons.restaurant_menu_rounded,
                      color: context.colors.secondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.autoLogged,
                        style: text.bodyMedium?.copyWith(
                          color: context.colors.secondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder: (_) => const DiaryScreen(),
                          ),
                        );
                      },
                      child: Text(l10n.edit),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            _OrderReviewCard(orderId: order.id),
          ],
          if (cancellable || order.status.isActive) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _openSupportNote,
              icon: const Icon(Icons.support_agent_rounded),
              label: Text(l10n.orderSupportNote),
            ),
            if (cancellable) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _cancelling ? null : _cancelOrder,
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.colors.error,
                ),
                icon: _cancelling
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cancel_outlined),
                label: Text(l10n.orderCancelled),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

String formatClock(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(label, style: text.bodyMedium)),
        Text(formatUzs(value), style: text.bodyMedium),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: context.nutri.muted),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: text.labelMedium?.copyWith(color: context.nutri.muted),
              ),
              const SizedBox(height: 2),
              Text(value, style: text.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final cancelled = status == OrderStatus.cancelled;
    final title =
        cancelled ? l10n.orderCancelledTitle : l10n.orderRejectedTitle;
    final color = cancelled ? context.nutri.muted : context.colors.error;
    final background = cancelled
        ? context.colors.surfaceContainerHighest
        : context.colors.errorContainer;
    return Card(
      color: background,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              cancelled ? Icons.block_rounded : Icons.cancel_outlined,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: text.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderTimeline extends StatelessWidget {
  const _OrderTimeline({required this.status});

  final OrderStatus status;

  static const List<OrderStatus> _steps = [
    OrderStatus.pending,
    OrderStatus.confirmed,
    OrderStatus.preparing,
    OrderStatus.ready,
    OrderStatus.outForDelivery,
    OrderStatus.delivered,
  ];

  static IconData _iconFor(OrderStatus step) {
    return switch (step) {
      OrderStatus.pending => Icons.schedule_rounded,
      OrderStatus.confirmed => Icons.verified_outlined,
      OrderStatus.preparing => Icons.soup_kitchen_outlined,
      OrderStatus.ready => Icons.inventory_2_outlined,
      OrderStatus.outForDelivery => Icons.delivery_dining_outlined,
      OrderStatus.delivered => Icons.task_alt_rounded,
      _ => Icons.circle_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final currentIndex = _steps.indexOf(status);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.orderTimeline, style: text.titleSmall),
            const SizedBox(height: 12),
            ...List.generate(_steps.length, (index) {
              final step = _steps[index];
              final done = index <= currentIndex;
              final isCurrent = index == currentIndex;
              final color =
                  done ? context.colors.primary : context.colors.outline;
              final background = done
                  ? context.colors.primaryContainer
                  : context.colors.surfaceContainerHighest;
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: background,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            done ? Icons.check_rounded : _iconFor(step),
                            size: 16,
                            color: color,
                          ),
                        ),
                        if (index < _steps.length - 1)
                          Expanded(
                            child: Container(
                              width: 2,
                              margin: const EdgeInsets.symmetric(vertical: 2),
                              color: index < currentIndex
                                  ? context.colors.primary
                                  : context.colors.outlineVariant,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          bottom: index < _steps.length - 1 ? 14 : 0,
                          top: 4,
                        ),
                        child: Text(
                          orderStatusLabel(l10n, step),
                          style: text.bodyMedium?.copyWith(
                            fontWeight:
                                isCurrent ? FontWeight.w700 : FontWeight.w500,
                            color: done
                                ? context.colors.onSurface
                                : context.nutri.muted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _OrderReviewCard extends StatefulWidget {
  const _OrderReviewCard({required this.orderId});

  final String orderId;

  @override
  State<_OrderReviewCard> createState() => _OrderReviewCardState();
}

class _OrderReviewCardState extends State<_OrderReviewCard> {
  final TextEditingController _commentController = TextEditingController();
  int _rating = 0;
  bool _portionAccurate = false;
  bool _submitting = false;
  bool _submitted = false;
  String? _error;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final l10n = context.l10n;
    if (_rating < 1) {
      setState(() => _error = l10n.ratingLabel);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .submitReview(
            orderId: widget.orderId,
            rating: _rating,
            portionAccurate: _portionAccurate,
            comment: _commentController.text.trim().isEmpty
                ? null
                : _commentController.text.trim(),
          );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
      });
      showAppSnackBar(context, l10n.reviewThanks);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = apiErrorMessage(context, error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    if (_submitted) {
      return Card(
        color: context.nutri.accentContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.rate_review_outlined, color: context.colors.secondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.reviewThanks,
                  style: text.bodyMedium?.copyWith(
                    color: context.colors.secondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.reviewTitle, style: text.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: List.generate(5, (index) {
                final star = index + 1;
                return IconButton(
                  tooltip: '$star / 5',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    setState(() {
                      _rating = star;
                      _error = null;
                    });
                  },
                  icon: Icon(
                    star <= _rating
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: context.nutri.warning,
                  ),
                );
              }),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _portionAccurate,
              onChanged: (value) =>
                  setState(() => _portionAccurate = value ?? false),
              title: Text(l10n.portionAccuracy, style: text.bodySmall),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _commentController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: l10n.reviewComment,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: Text(
                  _submitting ? l10n.saving : l10n.submitReview,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportNoteSheet extends StatefulWidget {
  const _SupportNoteSheet({required this.orderId});

  final String orderId;

  @override
  State<_SupportNoteSheet> createState() => _SupportNoteSheetState();
}

class _SupportNoteSheetState extends State<_SupportNoteSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final l10n = context.l10n;
    if (_controller.text.trim().isEmpty) {
      setState(() => _error = l10n.requiredField);
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .sendSupportNote(
            orderId: widget.orderId,
            message: _controller.text,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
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
            Text(l10n.orderSupportTitle, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${l10n.orderNumber}: ${widget.orderId}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: l10n.orderSupportHint,
                prefixIcon: const Icon(Icons.support_agent_rounded),
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              InlineErrorBanner(message: _error!),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _sending ? null : _send,
              child: Text(_sending ? l10n.sending : l10n.sendNote),
            ),
          ],
        ),
      ),
    );
  }
}
