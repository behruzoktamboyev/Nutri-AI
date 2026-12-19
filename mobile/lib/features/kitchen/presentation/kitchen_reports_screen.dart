import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/kitchen_models.dart';

class KitchenReportsScreen extends StatefulWidget {
  const KitchenReportsScreen({super.key});

  @override
  State<KitchenReportsScreen> createState() => _KitchenReportsScreenState();
}

class _KitchenReportsScreenState extends State<KitchenReportsScreen> {
  late DateTime _start;
  late DateTime _end;
  KitchenReport? _report;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final today = dateOnly(DateTime.now());
    _end = today;
    _start = today.subtract(const Duration(days: 30));
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await AppScope.read(context)
          .dependencies
          .portalBackend
          .buildKitchenReport(start: _start, end: _end);
      if (!mounted) return;
      setState(() {
        _report = report;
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

  Future<void> _pickRange() async {
    final l10n = context.l10n;
    final today = dateOnly(DateTime.now());
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 2, 1, 1),
      lastDate: today,
      initialDateRange: DateTimeRange(start: _start, end: _end),
      helpText: l10n.dateRange,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = dateOnly(picked.start);
      _end = dateOnly(picked.end);
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final report = _report;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportsTitle),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          OutlinedButton.icon(
            onPressed: _pickRange,
            icon: const Icon(Icons.date_range_outlined),
            label: Text(
              '${formatShortDate(_start)} – ${formatShortDate(_end)}',
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            AppErrorView(message: _error!, onRetry: _load)
          else if (report == null)
            AppEmptyState(
              icon: Icons.bar_chart_outlined,
              title: l10n.noReportData,
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: l10n.completedOrders,
                    value: formatInt(report.completedOrders),
                    icon: Icons.receipt_long_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: l10n.commission,
                    value: report.grossUzs == 0
                        ? '0%'
                        : '${(report.commissionUzs / report.grossUzs * 100).round()}%',
                    icon: Icons.percent_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: l10n.grossSales,
                    value: formatUzs(report.grossUzs),
                    icon: Icons.payments_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: l10n.netPayout,
                    value: formatUzs(report.netUzs),
                    icon: Icons.account_balance_wallet_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              color: context.colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    _SummaryRow(
                      label: l10n.grossSales,
                      value: formatUzs(report.grossUzs),
                    ),
                    const SizedBox(height: 6),
                    _SummaryRow(
                      label: l10n.commission,
                      value: '- ${formatUzs(report.commissionUzs)}',
                      color: context.colors.error,
                    ),
                    const Divider(height: 20),
                    _SummaryRow(
                      label: l10n.netPayout,
                      value: formatUzs(report.netUzs),
                      bold: true,
                      color: context.colors.primary,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SectionHeader(title: l10n.orderBreakdown),
            if (report.orders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: AppEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: l10n.noReportData,
                ),
              )
            else
              ...report.orders.map((order) {
                final share = report.grossUzs == 0
                    ? 0
                    : (order.subtotalUzs *
                            report.commissionUzs /
                            report.grossUzs)
                        .round();
                final net = order.subtotalUzs - share;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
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
                              Text(
                                formatUzs(order.subtotalUzs),
                                style: text.labelLarge?.copyWith(
                                  color: context.colors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatShortDate(order.createdAt)} · '
                            '${order.customerName}',
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          ...order.items.map(
                            (item) => Text(
                              '${item.nameUz} × ${item.quantity} · '
                              '${formatUzs(item.priceUzs * item.quantity)}',
                              style: text.bodySmall,
                            ),
                          ),
                          const Divider(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${l10n.commission}: '
                                  '${formatUzs(share)}',
                                  style: text.bodySmall,
                                ),
                              ),
                              Text(
                                '${l10n.netPayout}: ${formatUzs(net)}',
                                style: text.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.color,
    this.bold = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: bold
                ? text.titleSmall
                : text.bodySmall?.copyWith(color: context.nutri.muted),
          ),
        ),
        Text(
          value,
          style: (bold ? text.titleSmall : text.bodyMedium)?.copyWith(
            fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
