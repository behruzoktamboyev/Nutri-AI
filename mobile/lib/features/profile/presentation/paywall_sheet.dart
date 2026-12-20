import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';

/// Opens the premium paywall. SUB-01 has no backend endpoints yet, so in mock
/// mode the CTA switches the local demo entitlement to Premium.
Future<bool> showPaywallSheet(BuildContext context, {String? reason}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _PaywallSheet(reason: reason),
  );
  return result ?? false;
}

Future<bool> ensurePremium(BuildContext context, {String? reason}) async {
  final session = AppScope.read(context).session;
  if (session.isPremium) return true;
  return showPaywallSheet(context, reason: reason);
}

class _PaywallSheet extends StatefulWidget {
  const _PaywallSheet({this.reason});

  final String? reason;

  @override
  State<_PaywallSheet> createState() => _PaywallSheetState();
}

class _PaywallSheetState extends State<_PaywallSheet> {
  int _paymentIndex = 0;
  bool _loading = false;

  static const _paymentKeys = ['click', 'payme', 'uzcard', 'humo'];

  Future<void> _activate() async {
    final l10n = context.l10n;
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    await AppScope.read(context).session.activateMockPremium();
    if (!mounted) return;
    Navigator.of(context).pop(true);
    showAppSnackBar(context, l10n.premiumMockSuccess);
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.cancelSubscription),
        content: Text(l10n.cancelSubscriptionConfirm),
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
    setState(() => _loading = true);
    try {
      await AppScope.read(context).session.cancelMockPremium();
      if (!mounted) return;
      Navigator.of(context).pop(false);
      showAppSnackBar(context, l10n.subscriptionCancelled);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final session = AppScope.of(context).session;
    final colors = context.colors;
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
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.workspace_premium_rounded,
                  size: 32,
                  color: colors.primary,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${l10n.appName} ${l10n.premium}',
              textAlign: TextAlign.center,
              style: text.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.premiumPrice,
              textAlign: TextAlign.center,
              style: text.titleMedium?.copyWith(color: colors.primary),
            ),
            if (widget.reason != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.reason!,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: context.nutri.warning),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: colors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.premiumBenefits,
                        style: text.bodyMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (session.isPremium) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.nutri.accentContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: context.nutri.accent.withValues(alpha: 0.45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.verified_rounded,
                          color: colors.secondary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.premiumActive,
                            style: text.titleSmall?.copyWith(
                              color: colors.secondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.renewsOn(formatShortDate(DateTime.now().add(const Duration(days: 30))))} · ${l10n.premiumPrice}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _loading ? null : _cancel,
                  style: TextButton.styleFrom(
                    foregroundColor: context.nutri.muted,
                  ),
                  child: Text(
                    l10n.cancelSubscription,
                    style: text.labelSmall?.copyWith(
                      color: context.nutri.muted,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ] else ...[
              Text(l10n.paymentMethod, style: text.labelLarge),
              const SizedBox(height: 6),
              Column(
                children: List.generate(_paymentKeys.length, (index) {
                  final label = switch (_paymentKeys[index]) {
                    'click' => l10n.payClick,
                    'payme' => l10n.payPayme,
                    'uzcard' => l10n.payUzcard,
                    _ => l10n.payHumo,
                  };
                  return RadioListTile<int>(
                    value: index,
                    groupValue: _paymentIndex,
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _paymentIndex = value);
                      }
                    },
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(label),
                  );
                }),
              ),
              const SizedBox(height: 4),
              Text(l10n.trialMockNote, style: text.bodySmall),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loading ? null : _activate,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n.premiumCta),
              ),
              const SizedBox(height: 4),
              Text(
                l10n.premiumBillingNote,
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
            ],
            const SizedBox(height: 4),
            TextButton(
              onPressed: _loading ? null : () => Navigator.of(context).pop(false),
              child: Text(l10n.paywallClose),
            ),
          ],
        ),
      ),
    );
  }
}
