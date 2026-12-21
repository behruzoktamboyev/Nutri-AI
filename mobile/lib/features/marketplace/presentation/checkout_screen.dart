import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../models/marketplace_models.dart';
import 'order_detail_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  final FocusNode _addressFocusNode = FocusNode();
  final FocusNode _zoneFocusNode = FocusNode();
  final GlobalKey _addressFieldKey = GlobalKey();
  final GlobalKey _zoneFieldKey = GlobalKey();
  List<DeliveryZone> _zones = const [];
  bool _loadingZones = true;
  String? _zonesError;
  String? _addressError;
  String? _zoneError;
  int? _zoneId;
  DeliveryWindow _window = DeliveryWindow.asap;
  PaymentMethod _payment = PaymentMethod.click;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadZones());
  }

  @override
  void dispose() {
    _addressController.dispose();
    _commentController.dispose();
    _addressFocusNode.dispose();
    _zoneFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadZones() async {
    if (!mounted) return;
    setState(() {
      _loadingZones = true;
      _zonesError = null;
    });
    try {
      final zones = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .getDeliveryZones();
      if (!mounted) return;
      final active = zones.where((zone) => zone.isActive).toList();
      setState(() {
        _zones = active;
        _zoneId = active.isEmpty ? null : active.first.id;
        _loadingZones = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _zonesError = apiErrorMessage(context, error);
        _loadingZones = false;
      });
    }
  }

  DeliveryZone? get _selectedZone {
    for (final zone in _zones) {
      if (zone.id == _zoneId) return zone;
    }
    return null;
  }

  void _focusFirstInvalid({required bool addressInvalid}) {
    final targetContext = addressInvalid
        ? _addressFieldKey.currentContext
        : _zoneFieldKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.25,
      );
    }
    if (addressInvalid) {
      _addressFocusNode.requestFocus();
    } else {
      _zoneFocusNode.requestFocus();
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final l10n = context.l10n;
    final cart = AppScope.read(context).cart;
    final address = _addressController.text.trim();
    final zone = _selectedZone;
    final addressError = address.isEmpty ? l10n.requiredField : null;
    final zoneError = zone == null ? l10n.requiredField : null;
    if (addressError != null || zoneError != null) {
      setState(() {
        _addressError = addressError;
        _zoneError = zoneError;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _focusFirstInvalid(addressInvalid: addressError != null);
      });
      return;
    }
    if (cart.isEmpty) {
      showAppSnackBar(context, l10n.emptyCartTitle);
      return;
    }
    setState(() {
      _submitting = true;
      _addressError = null;
      _zoneError = null;
    });
    try {
      final order = await AppScope.read(context)
          .dependencies
          .marketplaceRepository
          .placeOrder(
            kitchenId: cart.kitchenId!,
            kitchenName: cart.kitchenName!,
            lines: cart.lines,
            zone: zone!,
            address: address,
            window: _window,
            payment: _payment,
            comment: _commentController.text.trim().isEmpty
                ? null
                : _commentController.text.trim(),
          );
      if (!mounted) return;
      cart.clear();
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderDetailScreen(
            orderId: order.id,
            initialOrder: order,
            justPlaced: true,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cart = AppScope.of(context).cart;
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.checkoutTitle)),
        body: AppEmptyState(
          icon: Icons.shopping_cart_outlined,
          title: l10n.emptyCartTitle,
          message: l10n.emptyCartBody,
          actionLabel: l10n.cartEmptyCta,
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    }
    final zone = _selectedZone;
    final delivery = zone?.deliveryFeeUzs ?? 0;
    final total = cart.subtotalUzs + delivery;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.checkoutTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 140),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 18,
                        color: context.colors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          cart.kitchenName ?? '',
                          style: text.titleSmall,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 20),
                  ...cart.lines.map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              '${context.foodName(line.item.nameUz)} × ${line.quantity}',
                              style: text.bodyMedium,
                            ),
                          ),
                          Text(
                            formatUzs(line.lineTotalUzs),
                            style: text.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(l10n.subtotal, style: text.bodyMedium),
                      ),
                      Text(
                        formatUzs(cart.subtotalUzs),
                        style: text.titleSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            key: _addressFieldKey,
            controller: _addressController,
            focusNode: _addressFocusNode,
            textInputAction: TextInputAction.next,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.addressLabel,
              hintText: l10n.addressHint,
              prefixIcon: const Icon(Icons.location_on_outlined),
              errorText: _addressError,
            ),
            onChanged: (value) {
              if (_addressError != null && value.trim().isNotEmpty) {
                setState(() => _addressError = null);
              }
            },
          ),
          const SizedBox(height: 12),
          if (_loadingZones)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_zonesError != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InlineErrorBanner(message: _zonesError!),
                TextButton(
                  onPressed: _loadZones,
                  child: Text(l10n.retry),
                ),
              ],
            )
          else
            DropdownButtonFormField<int>(
              key: _zoneFieldKey,
              focusNode: _zoneFocusNode,
              value: _zoneId,
              decoration: InputDecoration(
                labelText: l10n.deliveryZone,
                prefixIcon: const Icon(Icons.map_outlined),
                errorText: _zoneError,
              ),
              items: _zones
                  .map(
                    (item) => DropdownMenuItem<int>(
                      value: item.id,
                      child: Text(
                        '${item.name} · ${formatUzs(item.deliveryFeeUzs)} · '
                        '~${item.estimatedMinutes} daq',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _zoneId = value;
                  if (value != null) _zoneError = null;
                });
              },
            ),
          if (_zones.isNotEmpty && zone != null) ...[
            const SizedBox(height: 6),
            Text(
              '${l10n.deliveryEta}: ~${zone.estimatedMinutes} daq',
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            ),
          ],
          const SizedBox(height: 14),
          Text(l10n.deliveryWindow, style: text.labelLarge),
          const SizedBox(height: 8),
          SegmentedButton<DeliveryWindow>(
            segments: [
              ButtonSegment(
                value: DeliveryWindow.asap,
                label: Text(l10n.windowAsap),
              ),
              ButtonSegment(
                value: DeliveryWindow.lunch,
                label: Text(l10n.windowLunch),
              ),
              ButtonSegment(
                value: DeliveryWindow.dinner,
                label: Text(l10n.windowDinner),
              ),
            ],
            selected: {_window},
            onSelectionChanged: (value) =>
                setState(() => _window = value.first),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _commentController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: l10n.commentLabel,
              hintText: l10n.orderCommentHint,
              prefixIcon: const Icon(Icons.notes_rounded),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.paymentMethod, style: text.labelLarge),
          const SizedBox(height: 6),
          ...PaymentMethod.values.map(
            (method) => Card(
              margin: const EdgeInsets.only(bottom: 6),
              child: RadioListTile<PaymentMethod>(
                value: method,
                groupValue: _payment,
                onChanged: (value) {
                  if (value != null) setState(() => _payment = value);
                },
                title: Text(paymentMethodLabel(l10n, method)),
                dense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l10n.subtotal)),
                      Text(formatUzs(cart.subtotalUzs)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: Text(l10n.deliveryFee)),
                      Text(formatUzs(delivery)),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.total,
                          style: text.titleSmall,
                        ),
                      ),
                      Text(
                        formatUzs(total),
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
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: FilledButton.icon(
          onPressed: _submitting || _loadingZones ? null : _submit,
          icon: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.check_circle_outline_rounded),
          label: Text(
            _submitting ? l10n.saving : l10n.confirmOrder,
          ),
        ),
      ),
    );
  }
}
