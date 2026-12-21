import 'package:flutter/material.dart';

import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Localized in-app legal information shown until final legal copy or a live
/// policy URL is ready.
// TODO: replace with final legal text or live policy URL
class TermsPrivacyScreen extends StatelessWidget {
  const TermsPrivacyScreen({super.key});

  List<_LegalSection> _sections(AppLocalizations l10n) {
    return [
      _LegalSection(
        icon: Icons.description_outlined,
        title: l10n.termsPrivacyUseTitle,
        body: l10n.termsPrivacyUseBody,
      ),
      _LegalSection(
        icon: Icons.privacy_tip_outlined,
        title: l10n.termsPrivacyPrivacyTitle,
        body: l10n.termsPrivacyPrivacyBody,
      ),
      _LegalSection(
        icon: Icons.favorite_border_rounded,
        title: l10n.termsPrivacyHealthTitle,
        body: l10n.termsPrivacyHealthBody,
      ),
      _LegalSection(
        icon: Icons.auto_awesome_outlined,
        title: l10n.termsPrivacyAiTitle,
        body: l10n.termsPrivacyAiBody,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final sections = _sections(l10n);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.termsPrivacyTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.colors.primaryContainer,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: context.colors.primary.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    size: 22,
                    color: context.colors.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.termsPrivacyIntro,
                      style: text.bodyMedium?.copyWith(
                        color: context.colors.onPrimaryContainer,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final section in sections) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            section.icon,
                            size: 19,
                            color: context.colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              section.title,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        section.body,
                        style: text.bodyMedium?.copyWith(height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Text(
              l10n.termsPrivacyFooter,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(color: context.nutri.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegalSection {
  const _LegalSection({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}
