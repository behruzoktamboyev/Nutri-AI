import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/marketplace_models.dart';
import 'order_detail_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  List<FoodOrder> _orders = const [];
  bool _loading = true;
  String? _error;
  int _tab = 0;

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
      final orders = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .getOrders();
      if (!mounted) return;
      setState(() {
        _orders = orders;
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

  List<FoodOrder> get _filtered {
    return _orders.where((order) {
      return switch (_tab) {
        0 => order.status.isActive,
        1 => order.status == OrderStatus.delivered,
        _ => order.status == OrderStatus.cancelled ||
            order.status == OrderStatus.rejected,
      };
    }).toList();
  }

  Future<void> _openOrder(FoodOrder order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OrderDetailScreen(
          orderId: order.id,
          initialOrder: order,
        ),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ordersTitle),
        actions: [
          IconButton(
            tooltip: l10n.retry,
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(l10n.orderActive)),
                ButtonSegment(value: 1, label: Text(l10n.orderDelivered)),
                ButtonSegment(value: 2, label: Text(l10n.orderCancelled)),
              ],
              selected: {_tab},
              onSelectionChanged: (value) => setState(() => _tab = value.first),
            ),
          ),
          Expanded(
            child: _loading
                ? const CardSkeletonList(count: 4)
                : _error != null
                    ? AppErrorView(message: _error!, onRetry: _load)
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _filtered.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height:
                                        MediaQuery.sizeOf(context).height * 0.45,
                                    child: AppEmptyState(
                                      icon: Icons.receipt_long_outlined,
                                      title: l10n.orderEmpty,
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  4,
                                  16,
                                  24,
                                ),
                                itemCount: _filtered.length,
                                itemBuilder: (context, index) => _OrderCard(
                                  order: _filtered[index],
                                  onTap: () => _openOrder(_filtered[index]),
                                ),
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final FoodOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final summary = order.items
        .map((item) => '${context.foodName(item.nameUz)} × ${item.quantity}')
        .join(', ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(order.kitchenName, style: text.titleSmall),
                    ),
                    NutritionStatusPill(status: order.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${order.id} · ${formatShortDate(order.createdAt)} · '
                  '${order.createdAt.hour.toString().padLeft(2, '0')}:'
                  '${order.createdAt.minute.toString().padLeft(2, '0')}',
                  style: text.bodySmall?.copyWith(color: context.nutri.muted),
                ),
                const SizedBox(height: 6),
                Text(
                  summary,
                  style: text.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        formatUzs(order.totalUzs),
                        style: text.titleSmall?.copyWith(
                          color: context.colors.primary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: context.nutri.muted,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
