import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../app/intro_launch_screen.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../auth/models/auth_models.dart';
import '../../chat/presentation/ai_memory_screen.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diet_tables/presentation/diet_tables_screen.dart';
import '../../dishes/presentation/dish_search_screen.dart';
import '../../marketplace/presentation/orders_screen.dart';
import '../models/profile_models.dart';
import 'appearance_scale_screen.dart';
import 'dietitians_screen.dart';
import 'health_profile_screen.dart';
import 'paywall_sheet.dart';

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

  Future<void> _openSubscription() async {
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

  void _openIntroReplay() {
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (context, animation, secondaryAnimation) =>
            const IntroLaunchScreen(replayOnly: true),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return ColoredBox(
            color: const Color(0xFF000000),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final user = session.user;
    final profile = session.profile;
    final recommendedTableNumber = recommendedDietTableForProfile(profile);
    final recommendedTable = buildDietTableCatalog(l10n).firstWhere(
      (table) => table.number == recommendedTableNumber,
      orElse: () => buildDietTableCatalog(l10n).last,
    );
    final healthSubtitle = profile == null
        ? null
        : profile.healthConditions.isEmpty
            ? '${l10n.noChronicConditions} · ${formatDecimalTrimmed(profile.currentWeightKg)} kg'
            : '${profile.healthConditions.map((id) => healthConditionLabel(l10n, id)).join(', ')}'
                ' · ${formatDecimalTrimmed(profile.currentWeightKg)} kg';

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.profileTitle),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            if (user != null)
              _ExtendedProfileHero(
                user: user,
                profile: user.role == UserRole.b2c ? profile : null,
                onTapStatus:
                    user.role == UserRole.b2c ? _openSubscription : null,
              ),
            const SizedBox(height: 16),
            if (user?.role == UserRole.b2c) ...[
              Card(
                child: Column(
                  children: [
                    _MenuTile(
                      icon: Icons.format_size_rounded,
                      title: l10n.appearanceScaleTitle,
                      subtitle: l10n.appearanceScaleSubtitle,
                      onTap: () => _open(const AppearanceScaleScreen()),
                    ),
                    const Divider(height: 1),
                    _MenuTile(
                      icon: Icons.psychology_alt_outlined,
                      title: l10n.aiMemoryTitle,
                      subtitle: l10n.aiMemorySubtitle,
                      onTap: () => _open(const AiMemoryScreen()),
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
                      icon: Icons.medical_services_outlined,
                      title: l10n.dietitiansLabel,
                      onTap: () => _open(const DietitiansScreen()),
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
            SectionHeader(title: l10n.themeLabel),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: const Icon(Icons.light_mode_outlined, size: 18),
                      label: Text(l10n.themeLight),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: const Icon(Icons.dark_mode_outlined, size: 18),
                      label: Text(l10n.themeDark),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon:
                          const Icon(Icons.brightness_auto_outlined, size: 18),
                      label: Text(l10n.themeSystem),
                    ),
                  ],
                  selected: {session.themeMode},
                  onSelectionChanged: (selected) =>
                      session.setThemeMode(selected.first),
                ),
              ),
            ),
            const SizedBox(height: 16),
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
                    trailing: session.locale.languageCode == 'uz'
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: context.colors.primary,
                          )
                        : null,
                    onTap: () => session.setLocale(const Locale('uz')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.translate_rounded,
                      color: context.colors.primary,
                    ),
                    title: Text(l10n.languageEnglish),
                    trailing: session.locale.languageCode == 'en'
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: context.colors.primary,
                          )
                        : null,
                    onTap: () => session.setLocale(const Locale('en')),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.translate_rounded,
                      color: context.colors.primary,
                    ),
                    title: Text(l10n.languageRussian),
                    trailing: session.locale.languageCode == 'ru'
                        ? Icon(
                            Icons.check_circle_rounded,
                            color: context.colors.primary,
                          )
                        : null,
                    onTap: () => session.setLocale(const Locale('ru')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: _MenuTile(
                icon: Icons.play_circle_outline_rounded,
                title: "Intro animatsiyani ko'rish",
                onTap: _openIntroReplay,
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading:
                    Icon(Icons.logout_rounded, color: context.colors.error),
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

class _ExtendedProfileHero extends StatelessWidget {
  const _ExtendedProfileHero({
    required this.user,
    required this.profile,
    this.onTapStatus,
  });

  final AppUser user;
  final UserProfile? profile;
  final VoidCallback? onTapStatus;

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
    final isPremium = user.isPremium;
    final gradientColors = isPremium
        ? const [
            Color(0xFF0A2E22),
            Color(0xFF134B37),
            Color(0xFF1E6E52),
          ]
        : [
            const Color(0xFF134736),
            context.colors.secondary,
          ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1F0F3D2E),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (isPremium)
            const Positioned.fill(
              child: CustomPaint(
                painter: _PremiumPatternPainter(),
              ),
            )
          else
            Positioned(
              right: -32,
              top: -36,
              child: Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
            child: Column(
              children: [
                // Centered PFP with Premium ring
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: isPremium
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xFFF6D365),
                              Color(0xFFFDA085),
                              Color(0xFFFFE29F),
                            ],
                          )
                        : null,
                    color:
                        isPremium ? null : Colors.white.withValues(alpha: 0.25),
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: const Color(0xFF0E382A),
                    foregroundColor: Colors.white,
                    child: Text(
                      _initials,
                      style: text.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.displayName,
                  textAlign: TextAlign.center,
                  style: text.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email ?? user.phoneE164 ?? l10n.notProvided,
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.memberSince(formatShortDate(user.createdAt)),
                  textAlign: TextAlign.center,
                  style: text.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.62),
                  ),
                ),
                const SizedBox(height: 10),
                _PremiumStatusBadge(
                  isPremium: isPremium,
                  label:
                      isPremium ? 'PRO · ${l10n.premium}' : l10n.upgradePremium,
                  onTap: onTapStatus,
                ),
                if (profile != null) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.16),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _HeroBioStat(
                                label: l10n.aboutAge,
                                value: l10n.yearsShort(profile!.age),
                              ),
                            ),
                            Expanded(
                              child: _HeroBioStat(
                                label: l10n.aboutGender,
                                value: profile!.gender == Gender.male
                                    ? l10n.genderMale
                                    : l10n.genderFemale,
                              ),
                            ),
                            Expanded(
                              child: _HeroBioStat(
                                label: l10n.aboutHeight,
                                value: l10n.cmShort(profile!.heightCm.round()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Divider(
                          height: 1,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _HeroBioStat(
                                label: l10n.aboutWeight,
                                value:
                                    '${formatDecimalTrimmed(profile!.currentWeightKg)} kg',
                              ),
                            ),
                            Expanded(
                              child: _HeroBioStat(
                                label: l10n.aboutGoal,
                                value: switch (profile!.goal) {
                                  NutritionGoal.lose => l10n.goalLose,
                                  NutritionGoal.maintain => l10n.goalMaintain,
                                  NutritionGoal.gain => l10n.goalGain,
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumStatusBadge extends StatelessWidget {
  const _PremiumStatusBadge({
    required this.isPremium,
    required this.label,
    this.onTap,
  });

  final bool isPremium;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: isPremium
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF6D365),
                  Color(0xFFE5A93C),
                ],
              )
            : null,
        color: isPremium ? null : Colors.white.withValues(alpha: 0.16),
        border: Border.all(
          color: isPremium
              ? Colors.white.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.25),
        ),
        boxShadow: isPremium
            ? const [
                BoxShadow(
                  color: Color(0x33F6D365),
                  blurRadius: 12,
                  offset: Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isPremium
                ? Icons.workspace_premium_rounded
                : Icons.auto_awesome_outlined,
            size: 16,
            color: isPremium ? const Color(0xFF2D1E00) : Colors.white,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: isPremium ? 0.5 : 0.1,
              color: isPremium ? const Color(0xFF2D1E00) : Colors.white,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 4),
            Icon(
              Icons.chevron_right_rounded,
              size: 16,
              color: isPremium ? const Color(0xFF2D1E00) : Colors.white,
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: content,
      ),
    );
  }
}

class _HeroBioStat extends StatelessWidget {
  const _HeroBioStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

/// Telegram-style faded repeated icon watermark pattern for Premium headers.
class _PremiumPatternPainter extends CustomPainter {
  const _PremiumPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const stepX = 46.0;
    const stepY = 44.0;
    final paint = Paint()
      ..color = const Color(0xFFF6D365).withValues(alpha: 0.11)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    var row = 0;
    for (double y = 8; y < size.height + stepY; y += stepY) {
      final offsetX = row.isEven ? 0.0 : stepX * 0.5;
      var col = 0;
      for (double x = -10 + offsetX; x < size.width + stepX; x += stepX) {
        final center = Offset(x, y);
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.rotate(((row + col) % 3 - 1) * 0.28);
        final kind = (row * 3 + col) % 3;
        if (kind == 0) {
          _drawSparkle(canvas, 7.5, paint);
        } else if (kind == 1) {
          _drawDiamond(canvas, 5.5, strokePaint);
        } else {
          _drawCrownDot(canvas, 6.5, paint);
        }
        canvas.restore();
        col++;
      }
      row++;
    }
  }

  void _drawSparkle(Canvas canvas, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final radius = i.isEven ? r : r * 0.32;
      final angle = (math.pi / 4) * i;
      final dx = radius * math.cos(angle);
      final dy = radius * math.sin(angle);
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawDiamond(Canvas canvas, double r, Paint paint) {
    final path = Path()
      ..moveTo(0, -r)
      ..lineTo(r, 0)
      ..lineTo(0, r)
      ..lineTo(-r, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _drawCrownDot(Canvas canvas, double r, Paint paint) {
    final path = Path()
      ..moveTo(-r, r * 0.55)
      ..lineTo(-r * 0.85, -r * 0.35)
      ..lineTo(-r * 0.3, r * 0.1)
      ..lineTo(0, -r * 0.65)
      ..lineTo(r * 0.3, r * 0.1)
      ..lineTo(r * 0.85, -r * 0.35)
      ..lineTo(r, r * 0.55)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
