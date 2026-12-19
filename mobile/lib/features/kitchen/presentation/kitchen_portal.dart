import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../marketplace/models/marketplace_models.dart';
import '../../profile/presentation/profile_screen.dart';
import '../models/kitchen_models.dart';
import 'kitchen_label_screen.dart';
import 'kitchen_menu_screen.dart';
import 'kitchen_reports_screen.dart';

class KitchenPortal extends StatefulWidget {
  const KitchenPortal({super.key});

  @override
  State<KitchenPortal> createState() => _KitchenPortalState();
}

class _KitchenPortalState extends State<KitchenPortal> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          KitchenQueueScreen(),
          KitchenMenuScreen(),
          KitchenReportsScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long_rounded),
            label: l10n.roleKitchenOrders,
          ),
          NavigationDestination(
            icon: const Icon(Icons.restaurant_menu_outlined),
            selectedIcon: const Icon(Icons.restaurant_menu_rounded),
            label: l10n.roleKitchenMenu,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart_rounded),
            label: l10n.roleKitchenReports,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: l10n.roleProfile,
          ),
        ],
      ),
    );
  }
}

class KitchenQueueScreen extends StatefulWidget {
  const KitchenQueueScreen({super.key});

  @override
  State<KitchenQueueScreen> createState() => _KitchenQueueScreenState();
}

class _KitchenQueueScreenState extends State<KitchenQueueScreen> {
  List<KitchenOrder> _orders = const [];
  bool _loading = true;
  String? _error;
  String? _busyOrderId;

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
          .portalBackend
          .listKitchenOrders();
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

  Future<void> _advance(KitchenOrder order, OrderStatus status) async {
    if (_busyOrderId != null) return;
    final l10n = context.l10n;
    setState(() => _busyOrderId = order.id);
    try {
      await AppScope.read(context)
          .dependencies
          .portalBackend
          .updateKitchenOrderStatus(order.id, status);
      if (!mounted) return;
      showAppSnackBar(context, l10n.savedSuccess);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busyOrderId = null);
    }
  }

  Future<void> _reject(KitchenOrder order) async {
    if (_busyOrderId != null) return;
    final l10n = context.l10n;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => _RejectDialog(order: order),
    );
    if (reason == null || !mounted) return;
    setState(() => _busyOrderId = order.id);
    try {
      await AppScope.read(context)
          .dependencies
          .portalBackend
          .updateKitchenOrderStatus(
            order.id,
            OrderStatus.rejected,
            rejectReason: reason,
          );
      if (!mounted) return;
      showAppSnackBar(context, l10n.savedSuccess);
      await _load();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _busyOrderId = null);
    }
  }

  void _openLabel(KitchenOrder order) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => KitchenLabelScreen(order: order),
      ),
    );
  }

  List<KitchenOrder> _filter(int tab) {
    return _orders.where((order) {
      return switch (tab) {
        0 => order.status == OrderStatus.pending,
        1 => order.status == OrderStatus.confirmed ||
            order.status == OrderStatus.preparing,
        2 => order.status == OrderStatus.ready,
        3 => order.status == OrderStatus.outForDelivery,
        _ => order.status == OrderStatus.delivered ||
            order.status == OrderStatus.cancelled ||
            order.status == OrderStatus.rejected,
      };
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.kitchenQueue),
          actions: [
            IconButton(
              tooltip: l10n.refresh,
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l10n.kitchenNew),
              Tab(text: l10n.kitchenPreparing),
              Tab(text: l10n.kitchenReady),
              Tab(text: l10n.kitchenDelivering),
              Tab(text: l10n.kitchenHistory),
            ],
          ),
        ),
        body: Column(
          children: [
            const _KitchenInfoBanner(),
            Expanded(
              child: _loading
                  ? const CardSkeletonList(count: 3)
                  : _error != null
                      ? AppErrorView(message: _error!, onRetry: _load)
                      : TabBarView(
                          children: List.generate(5, (tab) {
                            final list = _filter(tab);
                            if (list.isEmpty) {
                              return AppEmptyState(
                                icon: Icons.receipt_long_outlined,
                                title: l10n.noOrders,
                              );
                            }
                            return RefreshIndicator(
                              onRefresh: _load,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  28,
                                ),
                                itemCount: list.length,
                                itemBuilder: (_, index) {
                                  final order = list[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _KitchenOrderCard(
                                      order: order,
                                      busy: _busyOrderId == order.id,
                                      onAccept: () => _advance(
                                        order,
                                        OrderStatus.confirmed,
                                      ),
                                      onReject: () => _reject(order),
                                      onAdvance: (status) =>
                                          _advance(order, status),
                                      onOpenLabel: () => _openLabel(order),
                                    ),
                                  );
                                },
                              ),
                            );
                          }),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KitchenInfoBanner extends StatelessWidget {
  const _KitchenInfoBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final kitchen = AppScope.read(context)
        .dependencies
        .portalBackend
        .currentKitchenProfile();
    if (kitchen == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      color: context.colors.primaryContainer,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Icon(Icons.storefront_outlined, color: context.colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(kitchen.nameUz, style: text.titleSmall),
                Text(
                  '${kitchen.addressUz} · ${kitchen.prepMinutes}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          AppPill(
            label: kitchen.isApproved
                ? l10n.statusActive
                : l10n.statusPendingAdmin,
            background: kitchen.isApproved
                ? context.nutri.accentContainer
                : context.nutri.warningContainer,
            foreground: kitchen.isApproved
                ? context.colors.secondary
                : context.nutri.warning,
            icon: kitchen.isApproved
                ? Icons.verified_outlined
                : Icons.hourglass_bottom_rounded,
          ),
        ],
      ),
    );
  }
}

class _KitchenOrderCard extends StatelessWidget {
  const _KitchenOrderCard({
    required this.order,
    required this.busy,
    required this.onAccept,
    required this.onReject,
    required this.onAdvance,
    required this.onOpenLabel,
  });

  final KitchenOrder order;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final ValueChanged<OrderStatus> onAdvance;
  final VoidCallback onOpenLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final hasAllergens =
        order.customerAllergens.any((item) => item.trim().isNotEmpty);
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
                    '${l10n.orderNumber} ${order.id}',
                    style: text.titleSmall,
                  ),
                ),
                AppPill(
                  label: orderStatusLabel(l10n, order.status),
                  background: order.status.isActive
                      ? context.nutri.infoContainer
                      : context.colors.surfaceContainerHighest,
                  foreground: order.status.isActive
                      ? context.nutri.info
                      : context.nutri.muted,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatDayDate(order.createdAt)} · '
              '${_clock(order.createdAt)}',
              style: text.bodySmall,
            ),
            const SizedBox(height: 6),
            Text(
              '${l10n.customerLabel}: ${order.customerName} · '
              '${order.customerPhone}',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 6),
            ...order.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(
                  '${item.nameUz} × ${item.quantity} · '
                  '${formatGrams(item.weightG)} · ${formatKcal(item.kcal)} · '
                  '${l10n.proteinShort} ${formatInt(item.proteinG)} · '
                  '${l10n.fatShort} ${formatInt(item.fatG)} · '
                  '${l10n.carbsShort} ${formatInt(item.carbsG)}',
                  style: text.bodySmall,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AppPill(
                  label: deliveryWindowLabel(l10n, order.deliveryWindow),
                  background: context.colors.surfaceContainerHighest,
                  foreground: context.colors.onSurface,
                  icon: Icons.schedule_rounded,
                ),
                AppPill(
                  label: formatUzs(order.totalUzs),
                  background: context.colors.primaryContainer,
                  foreground: context.colors.primary,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '${order.address} · ${order.zoneName}',
              style: text.bodySmall,
            ),
            if (order.comment != null && order.comment!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${l10n.noteLabel}: ${order.comment}',
                style: text.bodySmall,
              ),
            ],
            if (order.rejectReason != null &&
                order.rejectReason!.trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                '${l10n.rejectReason}: ${order.rejectReason}',
                style: text.bodySmall?.copyWith(color: context.colors.error),
              ),
            ],
            if (hasAllergens) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: context.nutri.warningContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: context.nutri.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${l10n.allergensWarning}: '
                        '${order.customerAllergens.join(', ')}',
                        style: text.bodySmall?.copyWith(
                          color: context.nutri.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (order.status == OrderStatus.pending) ...[
                  FilledButton(
                    onPressed: busy ? null : onAccept,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(l10n.acceptOrder),
                  ),
                  OutlinedButton(
                    onPressed: busy ? null : onReject,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(l10n.rejectOrder),
                  ),
                ],
                if (_nextStatus(order.status) != null)
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () => onAdvance(_nextStatus(order.status)!),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(_nextLabel(l10n, order.status)),
                  ),
                TextButton.icon(
                  onPressed: onOpenLabel,
                  icon: const Icon(Icons.print_outlined, size: 18),
                  label: Text(l10n.packingLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  OrderStatus? _nextStatus(OrderStatus status) {
    return switch (status) {
      OrderStatus.confirmed => OrderStatus.preparing,
      OrderStatus.preparing => OrderStatus.ready,
      OrderStatus.ready => OrderStatus.outForDelivery,
      OrderStatus.outForDelivery => OrderStatus.delivered,
      _ => null,
    };
  }

  String _nextLabel(AppLocalizations l10n, OrderStatus status) {
    return switch (status) {
      OrderStatus.confirmed => l10n.startPreparing,
      OrderStatus.preparing => l10n.markReady,
      OrderStatus.ready => l10n.handToDelivery,
      OrderStatus.outForDelivery => l10n.markDelivered,
      _ => l10n.continueLabel,
    };
  }
}

String _clock(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog({required this.order});

  final KitchenOrder order;

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final l10n = context.l10n;
    final reason = _controller.text.trim();
    if (reason.isEmpty) {
      setState(() => _error = l10n.rejectReasonRequired);
      return;
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.rejectOrder),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${l10n.orderNumber}: ${widget.order.id}'),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: l10n.rejectReason,
              errorText: _error,
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.confirm),
        ),
      ],
    );
  }
}
