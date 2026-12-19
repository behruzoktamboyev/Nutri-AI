import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/models/auth_models.dart';
import '../../chat/presentation/chat_screen.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diet_tables/presentation/diet_tables_screen.dart';
import '../../dishes/presentation/dish_search_screen.dart';
import '../../dishes/presentation/my_recipes_screen.dart';
import '../../marketplace/presentation/orders_screen.dart';
import '../models/profile_models.dart';
import 'dietitians_screen.dart';
import 'health_profile_screen.dart';
import 'paywall_sheet.dart';
import 'targets_edit_screen.dart';
import 'weight_history_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _refreshing = false;

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await AppScope.read(context).session.refreshProfileAndProgress();
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _openTargets() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const TargetsEditScreen()),
    );
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.targetsSaved);
    }
  }

  Future<void> _upgrade() async {
    final activated = await showPaywallSheet(context);
    if (activated && mounted) {
      showAppSnackBar(context, context.l10n.subscriptionSuccess);
    }
  }

  Future<void> _openHealth() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const HealthProfileScreen()),
    );
    if (saved == true && mounted) {
      showAppSnackBar(context, context.l10n.healthSaved);
    }
  }

  Future<void> _cancelPremium() async {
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
    try {
      await AppScope.read(context).session.cancelMockPremium();
      if (!mounted) return;
      showAppSnackBar(context, l10n.subscriptionCancelled);
    } catch (error) {
      if (!mounted) return;
      showAppSnackBar(context, apiErrorMessage(context, error));
    }
  }

  Future<void> _logout() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.logout),
        content: Text(l10n.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await AppScope.read(context).session.logout();
  }

  void _open(Widget screen) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final user = session.user;
    final profile = session.profile;
    final progress = session.progress;
    final recommendedTableNumber = recommendedDietTableForProfile(profile);
    final recommendedTable = buildDietTableCatalog(l10n).firstWhere(
      (table) => table.number == recommendedTableNumber,
      orElse: () => buildDietTableCatalog(l10n).last,
    );
    final healthSubtitle = profile == null
        ? null
        : profile.healthConditions.isEmpty
            ? l10n.noChronicConditions
            : profile.healthConditions
                .map((id) => healthConditionLabel(l10n, id))
                .join(', ');
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            if (user != null) _HeaderCard(user: user),
            const SizedBox(height: 12),
            if (user?.role == UserRole.b2c) ...[
              if (profile != null) ...[
                SectionHeader(title: l10n.personalInfo),
                _BioCard(
                  profile: profile,
                  editing: _openTargets,
                ),
                const SizedBox(height: 12),
              ],
              SectionHeader(title: l10n.subscriptionLabel),
              _SubscriptionCard(
                isPremium: session.isPremium,
                premiumPriceLabel: l10n.premiumPrice,
                onUpgrade: _upgrade,
                onCancel: _cancelPremium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Column(
                  children: [
                    _MenuTile(
                      icon: Icons.auto_awesome_rounded,
                      title: l10n.chatTitle,
                      subtitle: l10n.chatSubtitle,
                      onTap: () => _open(const ChatScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.favorite_border_rounded,
                      title: l10n.healthInfoLabel,
                      subtitle: healthSubtitle,
                      onTap: _openHealth,
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.grid_view_rounded,
                      title: l10n.dietTableTitle,
                      subtitle: '${recommendedTable.code} · '
                          '${recommendedTable.title}',
                      onTap: () => _open(const DietTablesScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.monitor_weight_outlined,
                      title: l10n.weightHistory,
                      subtitle: progress == null
                          ? null
                          : '${formatDecimalTrimmed(progress.currentWeightKg)} kg',
                      onTap: () => _open(const WeightHistoryScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.medical_services_outlined,
                      title: l10n.dietitiansLabel,
                      onTap: () => _open(const DietitiansScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.restaurant_menu_outlined,
                      title: l10n.myRecipesTitle,
                      onTap: () => _open(const MyRecipesScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.menu_book_outlined,
                      title: l10n.dishesTitle,
                      onTap: () => _open(const DishSearchScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.receipt_long_outlined,
                      title: l10n.ordersLabel,
                      onTap: () => _open(const OrdersScreen()),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              Card(
                child: Column(
                  children: [
                    _MenuTile(
                      icon: Icons.badge_outlined,
                      title: l10n.roleLabel,
                      subtitle: _roleName(l10n, user?.role),
                    ),
                    if (user != null) ...[
                      const Divider(height: 1),
                      _MenuTile(
                        icon: Icons.mail_outline_rounded,
                        title: l10n.emailLabel,
                        subtitle: user.email ?? l10n.notProvided,
                      ),
                      const Divider(height: 1),
                      _MenuTile(
                        icon: Icons.phone_outlined,
                        title: l10n.phoneLabel,
                        subtitle: user.phoneE164 ?? l10n.notProvided,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            SectionHeader(title: l10n.languageLabel),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.language_rounded,
                      color: context.colors.primary,
                    ),
                    title: Text(l10n.languageUz),
                    trailing: Icon(
                      Icons.check_circle_rounded,
                      color: context.colors.primary,
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    enabled: false,
                    leading: const Icon(Icons.lock_outline_rounded),
                    title: Text(l10n.languageEnglishSoon),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(Icons.logout_rounded, color: context.colors.error),
                title: Text(
                  l10n.logout,
                  style: TextStyle(color: context.colors.error),
                ),
                onTap: _logout,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _roleName(AppLocalizations l10n, UserRole? role) {
    return switch (role) {
      UserRole.b2c => l10n.roleNameB2c,
      UserRole.kitchen => l10n.roleNameKitchen,
      UserRole.dietitian => l10n.roleNameDietitian,
      UserRole.b2b => l10n.roleNameB2b,
      UserRole.admin => l10n.roleNameAdmin,
      null => l10n.notProvided,
    };
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.user});

  final AppUser user;

  String get _initials {
    final parts = user.displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: context.colors.primaryContainer,
                  foregroundColor: context.colors.primary,
                  child: Text(
                    _initials,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.displayName, style: text.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        user.email ?? user.phoneE164 ?? l10n.notProvided,
                        style: text.bodySmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.memberSince(formatShortDate(user.createdAt)),
                        style: text.labelSmall?.copyWith(
                          color: context.nutri.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (user.isPremium)
              AppPill(
                label: l10n.premium,
                background: context.colors.primaryContainer,
                foreground: context.colors.primary,
                icon: Icons.workspace_premium_outlined,
              )
            else
              AppPill(
                label: switch (user.role) {
                  UserRole.b2c => l10n.roleNameB2c,
                  UserRole.kitchen => l10n.roleNameKitchen,
                  UserRole.dietitian => l10n.roleNameDietitian,
                  UserRole.b2b => l10n.roleNameB2b,
                  UserRole.admin => l10n.roleNameAdmin,
                },
                background: context.colors.surfaceContainerHighest,
                foreground: context.colors.onSurface,
                icon: Icons.badge_outlined,
              ),
          ],
        ),
      ),
    );
  }
}

class _BioCard extends StatelessWidget {
  const _BioCard({required this.profile, required this.editing});

  final UserProfile profile;
  final VoidCallback editing;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final gender = profile.gender == Gender.male
        ? l10n.genderMale
        : l10n.genderFemale;
    final goal = switch (profile.goal) {
      NutritionGoal.lose => l10n.goalLose,
      NutritionGoal.maintain => l10n.goalMaintain,
      NutritionGoal.gain => l10n.goalGain,
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 16,
              runSpacing: 10,
              children: [
                _BioStat(
                  label: l10n.aboutAge,
                  value: l10n.yearsShort(profile.age),
                ),
                _BioStat(label: l10n.aboutGender, value: gender),
                _BioStat(
                  label: l10n.aboutHeight,
                  value: l10n.cmShort(profile.heightCm.round()),
                ),
                _BioStat(
                  label: l10n.aboutWeight,
                  value: '${formatDecimalTrimmed(profile.currentWeightKg)} kg',
                ),
                _BioStat(label: l10n.aboutGoal, value: goal),
                _BioStat(
                  label: l10n.aboutHousehold,
                  value: '${profile.householdSize}',
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.targetsSummary,
                    style: text.labelLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: editing,
                  icon: const Icon(Icons.tune_rounded, size: 18),
                  label: Text(l10n.editTargetsTitle),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${l10n.manualKcal}: ${formatInt(profile.effectiveTargetKcal)} kcal · '
              '${l10n.manualProtein}: ${profile.effectiveProteinG} g · '
              '${l10n.manualFat}: ${profile.effectiveFatG} g · '
              '${l10n.manualCarbs}: ${profile.effectiveCarbsG} g',
              style: text.bodySmall,
            ),
            const SizedBox(height: 2),
            Text(
              '${l10n.manualWater}: ${formatMl(profile.effectiveWaterMl)}',
              style: text.bodySmall,
            ),
            if (profile.hasManualOverrides) ...[
              const SizedBox(height: 6),
              AppPill(
                label: l10n.manualTargets,
                background: context.nutri.warningContainer,
                foreground: context.nutri.warning,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BioStat extends StatelessWidget {
  const _BioStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SizedBox(
      width: 96,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.labelSmall?.copyWith(color: context.nutri.muted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.isPremium,
    required this.premiumPriceLabel,
    required this.onUpgrade,
    required this.onCancel,
  });

  final bool isPremium;
  final String premiumPriceLabel;
  final VoidCallback onUpgrade;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final renewDate = formatShortDate(
      DateTime.now().add(const Duration(days: 30)),
    );
    if (isPremium) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: context.colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.workspace_premium_outlined,
                      size: 17,
                      color: context.colors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                l10n.premiumActive,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall,
                              ),
                            ),
                            const SizedBox(width: 6),
                            AppPill(
                              label: l10n.premium,
                              background: context.colors.primaryContainer,
                              foreground: context.colors.primary,
                              icon: Icons.verified_rounded,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${l10n.renewsOn(renewDate)} · $premiumPriceLabel',
                          style: text.labelSmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onCancel,
                  style: TextButton.styleFrom(
                    foregroundColor: context.nutri.muted,
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 24),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
            Row(
              children: [
                Icon(
                  Icons.workspace_premium_outlined,
                  color: context.colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(l10n.subscriptionFree, style: text.titleSmall),
                ),
                Text(
                  premiumPriceLabel,
                  style: text.labelLarge?.copyWith(
                    color: context.colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l10n.subscriptionFreeDesc, style: text.bodySmall),
            const SizedBox(height: 4),
            Text(l10n.premiumBenefits, style: text.bodySmall),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onUpgrade,
                icon: const Icon(Icons.workspace_premium_outlined),
                label: Text(l10n.upgradePremium),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: context.colors.primary),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
