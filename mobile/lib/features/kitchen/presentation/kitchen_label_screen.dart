import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/kitchen_models.dart';

class KitchenLabelScreen extends StatelessWidget {
  const KitchenLabelScreen({super.key, required this.order});

  final KitchenOrder order;

  String _buildShareText(BuildContext context) {
    final l10n = context.l10n;
    final buffer = StringBuffer()
      ..writeln(
        AppScope.read(context).dependencies.portalBackend
                .currentKitchenProfile()
                ?.nameUz ??
            l10n.roleNameKitchen,
      )
      ..writeln('${l10n.orderNumber}: ${order.id}')
      ..writeln('${l10n.orderDate}: ${formatShortDate(order.createdAt)}')
      ..writeln('${l10n.customerLabel}: ${order.customerName}')
      ..writeln('${l10n.phoneLabel}: ${order.customerPhone}')
      ..writeln(
        '${l10n.orderMetaWindow}: '
        '${deliveryWindowLabel(l10n, order.deliveryWindow)}',
      )
      ..writeln('${l10n.orderMetaAddress}: ${order.address}, ${order.zoneName}')
      ..writeln('${l10n.orderItems}:');
    for (final item in order.items) {
      buffer.writeln(
        '${item.nameUz} × ${item.quantity} · ${formatGrams(item.weightG)} · '
        '${formatKcal(item.kcal)} · '
        '${l10n.proteinShort} ${formatInt(item.proteinG)} · '
        '${l10n.fatShort} ${formatInt(item.fatG)} · '
        '${l10n.carbsShort} ${formatInt(item.carbsG)}',
      );
    }
    if (order.customerAllergens.isNotEmpty) {
      buffer.writeln(
        '${l10n.allergensWarning}: ${order.customerAllergens.join(', ')}',
      );
    }
    if (order.comment != null && order.comment!.trim().isNotEmpty) {
      buffer.writeln('${l10n.noteLabel}: ${order.comment}');
    }
    return buffer.toString();
  }

  Future<void> _share(BuildContext context) async {
    final l10n = context.l10n;
    await Clipboard.setData(ClipboardData(text: _buildShareText(context)));
    if (!context.mounted) return;
    showAppSnackBar(context, l10n.copiedToClipboard);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final kitchen = AppScope.read(context)
        .dependencies
        .portalBackend
        .currentKitchenProfile();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.packingLabel)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      kitchen?.nameUz ?? l10n.roleNameKitchen,
                      style: text.titleMedium,
                    ),
                  ),
                  const Divider(height: 24),
                  _LabelRow(
                    label: l10n.orderNumber,
                    value: order.id,
                    bold: true,
                  ),
                  _LabelRow(
                    label: l10n.orderDate,
                    value: '${formatShortDate(order.createdAt)} '
                        '${order.createdAt.hour.toString().padLeft(2, '0')}:'
                        '${order.createdAt.minute.toString().padLeft(2, '0')}',
                  ),
                  _LabelRow(
                    label: l10n.customerLabel,
                    value: '${order.customerName} · ${order.customerPhone}',
                  ),
                  _LabelRow(
                    label: l10n.orderMetaWindow,
                    value: deliveryWindowLabel(l10n, order.deliveryWindow),
                  ),
                  _LabelRow(
                    label: l10n.orderMetaAddress,
                    value: '${order.address}, ${order.zoneName}',
                  ),
                  if (order.comment != null &&
                      order.comment!.trim().isNotEmpty)
                    _LabelRow(label: l10n.noteLabel, value: order.comment!),
                  const Divider(height: 24),
                  Text(l10n.orderItems, style: text.labelLarge),
                  const SizedBox(height: 8),
                  ...order.items.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.nameUz,
                                  style: text.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '× ${item.quantity}',
                                style: text.labelLarge,
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatGrams(item.weightG)} · '
                            '${formatKcal(item.kcal)} · '
                            '${l10n.proteinShort} '
                            '${formatInt(item.proteinG)} · '
                            '${l10n.fatShort} ${formatInt(item.fatG)} · '
                            '${l10n.carbsShort} ${formatInt(item.carbsG)}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: order.customerAllergens.isEmpty
                          ? context.nutri.accentContainer
                          : context.nutri.warningContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          order.customerAllergens.isEmpty
                              ? Icons.check_circle_outline_rounded
                              : Icons.warning_amber_rounded,
                          color: order.customerAllergens.isEmpty
                              ? context.colors.secondary
                              : context.nutri.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            order.customerAllergens.isEmpty
                                ? '${l10n.allergensWarning}: '
                                    '${l10n.noAllergens}'
                                : '${l10n.allergensWarning}: '
                                    '${order.customerAllergens.join(', ')}',
                            style: text.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: order.customerAllergens.isEmpty
                                  ? context.colors.secondary
                                  : context.nutri.warning,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: Text(
                      order.id,
                      style: text.labelSmall?.copyWith(
                        letterSpacing: 4,
                        color: context.nutri.muted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: () => _share(context),
          icon: const Icon(Icons.ios_share_rounded),
          label: Text(l10n.printShare),
        ),
      ),
    );
  }
}

class _LabelRow extends StatelessWidget {
  const _LabelRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: bold
                  ? text.bodyMedium?.copyWith(fontWeight: FontWeight.w700)
                  : text.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
