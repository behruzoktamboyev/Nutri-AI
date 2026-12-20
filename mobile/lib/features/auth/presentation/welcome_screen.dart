import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/auth_models.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'waitlist_screen.dart';

/// First unauthenticated entry screen with New Year 2027 visual polish,
/// high-converting value proposition, and quick judge demo access.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  static const Color _goldLight = Color(0xFFC89B2B);
  static const Color _goldDark = Color(0xFFF3CF6B);

  late final AnimationController _snowController;
  late final AnimationController _entranceController;
  late final AnimationController _shimmerController;

  late final Animation<double> _headerFade;
  late final Animation<Offset> _headerSlide;
  late final Animation<double> _heroFade;
  late final Animation<Offset> _heroSlide;
  late final Animation<double> _trustFade;
  late final Animation<Offset> _trustSlide;
  late final Animation<double> _ctaFade;
  late final Animation<Offset> _ctaSlide;

  bool _pilotInviteOnly = false;
  bool _demoLoading = true;
  bool _ctaPressed = false;
  String? _busyDemoId;
  String? _demoError;
  List<DemoAccount> _demoAccounts = const [];

  @override
  void initState() {
    super.initState();

    _snowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    )..repeat();

    _headerFade = _curvedInterval(0.00, 0.45);
    _headerSlide = _slideInterval(0.00, 0.45);

    _heroFade = _curvedInterval(0.14, 0.65);
    _heroSlide = _slideInterval(0.14, 0.65);

    _trustFade = _curvedInterval(0.32, 0.82);
    _trustSlide = _slideInterval(0.32, 0.82);

    _ctaFade = _curvedInterval(0.48, 1.00);
    _ctaSlide = _slideInterval(0.48, 1.00);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPilotStatus();
      _loadDemoAccounts();
    });
  }

  Animation<double> _curvedInterval(double start, double end) {
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Animation<Offset> _slideInterval(double start, double end) {
    return Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(_curvedInterval(start, end));
  }

  Future<void> _loadPilotStatus() async {
    if (!mounted) return;
    final session = AppScope.read(context).session;
    try {
      final status = await session.getPilotStatus();
      if (!mounted) return;
      setState(() => _pilotInviteOnly = status.pilotInviteOnly);
    } catch (_) {
      // Informative flag only; register/login work without it.
    }
  }

  Future<void> _loadDemoAccounts() async {
    if (!mounted) return;
    final session = AppScope.read(context).session;
    try {
      final accounts = await session.getDemoAccounts();
      if (!mounted) return;
      setState(() {
        _demoAccounts = accounts;
        _demoLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _demoAccounts = const [
          DemoAccount(
            email: 'free@nutriai.uz',
            phoneE164: '+998900000002',
            fullName: 'Aziza Rahmonova',
            role: UserRole.b2c,
            subscriptionTier: SubscriptionTier.free,
            password: 'NutriDemo123!',
          ),
        ];
        _demoLoading = false;
      });
    }
  }

  Future<void> _quickDemoLogin(DemoAccount account) async {
    if (_busyDemoId != null) return;
    setState(() {
      _busyDemoId = account.identifier;
      _demoError = null;
    });
    try {
      await AppScope.read(context).session.loginWithPassword(
            identifier: account.identifier,
            password: account.password,
          );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _demoError = apiErrorMessage(
          context,
          error,
          unauthorizedAsInvalidCredentials: true,
        );
      });
    } finally {
      if (mounted) {
        setState(() => _busyDemoId = null);
      }
    }
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(pilotInviteOnly: _pilotInviteOnly),
      ),
    );
  }

  void _openLogin() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  String _demoRoleTag(AppLocalizations l10n, DemoAccount account) {
    final tier = account.subscriptionTier == SubscriptionTier.premium
        ? l10n.premium
        : l10n.subscriptionFree;
    return switch (account.role) {
      UserRole.b2c => tier,
      UserRole.admin => l10n.roleNameAdmin,
      UserRole.kitchen => l10n.roleNameKitchen,
      UserRole.dietitian => l10n.roleNameDietitian,
      UserRole.b2b => l10n.roleNameB2b,
    };
  }

  @override
  void dispose() {
    _snowController.dispose();
    _entranceController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final nutri = context.nutri;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gold = isDark ? _goldDark : _goldLight;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _WinterBackdrop(isDark: isDark, gold: gold),
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _SnowfallPainter(
                  animation: _snowController,
                  snowColor: isDark
                      ? Colors.white.withValues(alpha: 0.42)
                      : nutri.accent.withValues(alpha: 0.34),
                  sparkColor: gold.withValues(alpha: isDark ? 0.34 : 0.24),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxHeight < 680;
                final hPad = constraints.maxWidth < 360 ? 18.0 : 24.0;

                return SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    hPad,
                    isCompact ? 12 : 20,
                    hPad,
                    isCompact ? 14 : 22,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(
                        0,
                        constraints.maxHeight - (isCompact ? 26 : 42),
                      ),
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Top: Brand logo + New Year 2027 pill badge
                            FadeTransition(
                              opacity: _headerFade,
                              child: SlideTransition(
                                position: _headerSlide,
                                child: Column(
                                  children: [
                                    const NutriLogo(size: 36),
                                    SizedBox(height: isCompact ? 14 : 20),
                                    _SeasonalBadge(
                                      label: l10n.welcomeNewYearBadge,
                                      gold: gold,
                                      isDark: isDark,
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: isCompact ? 16 : 24),

                            // Middle: Headline, subheadline & 3 scannable trust pills
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                FadeTransition(
                                  opacity: _heroFade,
                                  child: SlideTransition(
                                    position: _heroSlide,
                                    child: Column(
                                      children: [
                                        Text(
                                          l10n.welcomeHeroTitle,
                                          textAlign: TextAlign.center,
                                          style: (isCompact
                                                  ? text.headlineSmall
                                                  : text.displaySmall)
                                              ?.copyWith(
                                            fontSize: isCompact ? 25 : 29,
                                            fontWeight: FontWeight.w800,
                                            height: 1.16,
                                            letterSpacing: -0.4,
                                            color: colors.onSurface,
                                          ),
                                        ),
                                        SizedBox(height: isCompact ? 10 : 14),
                                        Text(
                                          l10n.welcomeHeroSubtitle,
                                          textAlign: TextAlign.center,
                                          style: text.bodyLarge?.copyWith(
                                            fontSize: isCompact ? 14.5 : 15.5,
                                            height: 1.45,
                                            color: nutri.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                SizedBox(height: isCompact ? 16 : 22),
                                FadeTransition(
                                  opacity: _trustFade,
                                  child: SlideTransition(
                                    position: _trustSlide,
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _TrustPill(
                                          icon: Icons.medical_information_outlined,
                                          label: l10n.welcomeTrustPevzner,
                                        ),
                                        _TrustPill(
                                          icon: Icons.restaurant_menu_rounded,
                                          label: l10n.welcomeTrustDishes,
                                        ),
                                        _TrustPill(
                                          icon: Icons.auto_awesome_rounded,
                                          label: l10n.welcomeTrustAi,
                                          accentTint: gold,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            SizedBox(height: isCompact ? 18 : 26),

                            // Bottom: Outcome-driven CTA + Secondary Login + Judge Demo Strip
                            FadeTransition(
                              opacity: _ctaFade,
                              child: SlideTransition(
                                position: _ctaSlide,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    _ShimmerCtaButton(
                                      label: l10n.welcomePrimaryCta,
                                      shimmer: _shimmerController,
                                      pressed: _ctaPressed,
                                      enabled: _busyDemoId == null,
                                      onHighlightChanged: (v) {
                                        if (_ctaPressed != v) {
                                          setState(() => _ctaPressed = v);
                                        }
                                      },
                                      onPressed: _openRegister,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            l10n.alreadyHave,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.bodyMedium?.copyWith(
                                              color: nutri.muted,
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: _busyDemoId != null
                                              ? null
                                              : _openLogin,
                                          child: Text(
                                            l10n.loginLink,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (_demoError != null) ...[
                                      const SizedBox(height: 6),
                                      InlineErrorBanner(message: _demoError!),
                                    ],
                                    SizedBox(height: isCompact ? 8 : 12),
                                    _JudgeDemoPanel(
                                      loading: _demoLoading,
                                      busyId: _busyDemoId,
                                      accounts: _demoAccounts,
                                      title: l10n.welcomeDemoQuickLabel,
                                      roleLabelBuilder: (acc) =>
                                          _demoRoleTag(l10n, acc),
                                      onSelect: _quickDemoLogin,
                                    ),
                                    if (_pilotInviteOnly) ...[
                                      const SizedBox(height: 6),
                                      Center(
                                        child: TextButton.icon(
                                          onPressed: _busyDemoId != null
                                              ? null
                                              : () => Navigator.of(context).push(
                                                    MaterialPageRoute<void>(
                                                      builder: (_) =>
                                                          const WaitlistScreen(),
                                                    ),
                                                  ),
                                          icon: const Icon(
                                            Icons.lock_clock_outlined,
                                            size: 16,
                                          ),
                                          label: Text(l10n.waitlistButton),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _WinterBackdrop extends StatelessWidget {
  const _WinterBackdrop({required this.isDark, required this.gold});

  final bool isDark;
  final Color gold;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  const Color(0xFF03150E),
                  const Color(0xFF000000),
                  const Color(0xFF061E14),
                ]
              : [
                  const Color(0xFFEAF5EE),
                  colors.surface,
                  const Color(0xFFF6F9F4),
                ],
          stops: const [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: Container(
              width: 240,
              height: 240,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    gold.withValues(alpha: isDark ? 0.14 : 0.13),
                    gold.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -110,
            left: -80,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    colors.primary.withValues(alpha: isDark ? 0.22 : 0.10),
                    colors.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeasonalBadge extends StatelessWidget {
  const _SeasonalBadge({
    required this.label,
    required this.gold,
    required this.isDark,
  });

  final String label;
  final Color gold;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: isDark
            ? gold.withValues(alpha: 0.10)
            : gold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: gold.withValues(alpha: isDark ? 0.42 : 0.48),
          width: 1,
        ),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? gold : colors.onSurface,
              letterSpacing: 0.1,
            ),
      ),
    );
  }
}

class _TrustPill extends StatelessWidget {
  const _TrustPill({
    required this.icon,
    required this.label,
    this.accentTint,
  });

  final IconData icon;
  final String label;
  final Color? accentTint;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tint = accentTint ?? colors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outline.withValues(alpha: 0.65)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: tint),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerCtaButton extends StatelessWidget {
  const _ShimmerCtaButton({
    required this.label,
    required this.shimmer,
    required this.pressed,
    required this.enabled,
    required this.onHighlightChanged,
    required this.onPressed,
  });

  final String label;
  final Animation<double> shimmer;
  final bool pressed;
  final bool enabled;
  final ValueChanged<bool> onHighlightChanged;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedScale(
      scale: pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Material(
        color: enabled ? colors.primary : colors.primary.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: colors.primary.withValues(alpha: 0.30),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          onHighlightChanged: enabled ? onHighlightChanged : null,
          child: SizedBox(
            height: 54,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: shimmer,
                  builder: (context, _) {
                    // Subtle periodic sweep in the first 38% of the cycle
                    final t = shimmer.value;
                    if (t > 0.38) return const SizedBox.shrink();
                    final sweep = (t / 0.38) * 2.4 - 1.2;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(sweep - 0.55, -0.3),
                          end: Alignment(sweep + 0.55, 0.3),
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.16),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colors.onPrimary,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.1,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _JudgeDemoPanel extends StatelessWidget {
  const _JudgeDemoPanel({
    required this.loading,
    required this.busyId,
    required this.accounts,
    required this.title,
    required this.roleLabelBuilder,
    required this.onSelect,
  });

  final bool loading;
  final String? busyId;
  final List<DemoAccount> accounts;
  final String title;
  final String Function(DemoAccount) roleLabelBuilder;
  final ValueChanged<DemoAccount> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final nutri = context.nutri;
    final text = Theme.of(context).textTheme;

    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (accounts.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outline.withValues(alpha: 0.55)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, size: 15, color: colors.primary),
              const SizedBox(width: 5),
              Text(
                title,
                style: text.labelMedium?.copyWith(
                  color: nutri.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: accounts.map((acc) {
              final isBusy = busyId == acc.identifier;
              final name = (acc.fullName?.trim().isNotEmpty ?? false)
                  ? acc.fullName!.trim().split(' ').first
                  : acc.identifier;
              return ActionChip(
                avatar: isBusy
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        acc.subscriptionTier == SubscriptionTier.premium
                            ? Icons.workspace_premium_rounded
                            : Icons.person_outline_rounded,
                        size: 16,
                        color: colors.primary,
                      ),
                label: Text(
                  '$name · ${roleLabelBuilder(acc)}',
                  style: text.labelMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                backgroundColor: colors.surfaceContainerHighest,
                side: BorderSide(color: colors.outline.withValues(alpha: 0.45)),
                onPressed: busyId == null ? () => onSelect(acc) : null,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _Snowflake {
  const _Snowflake({
    required this.xFrac,
    required this.yOffset,
    required this.speed,
    required this.radius,
    required this.swayAmp,
    required this.swayPhase,
    required this.alpha,
    required this.isSpark,
  });

  final double xFrac;
  final double yOffset;
  final double speed;
  final double radius;
  final double swayAmp;
  final double swayPhase;
  final double alpha;
  final bool isSpark;
}

class _SnowfallPainter extends CustomPainter {
  _SnowfallPainter({
    required this.animation,
    required this.snowColor,
    required this.sparkColor,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final Color snowColor;
  final Color sparkColor;

  static final List<_Snowflake> _flakes = List.generate(26, (i) {
    final r = math.Random(2027 + i * 37);
    return _Snowflake(
      xFrac: r.nextDouble(),
      yOffset: r.nextDouble(),
      speed: i.isEven ? 1.0 : 2.0,
      radius: 1.4 + r.nextDouble() * 2.2,
      swayAmp: 6.0 + r.nextDouble() * 12.0,
      swayPhase: r.nextDouble() * math.pi * 2,
      alpha: 0.35 + r.nextDouble() * 0.55,
      isSpark: i % 6 == 0,
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = animation.value;
    final paint = Paint()..style = PaintingStyle.fill;

    for (final flake in _flakes) {
      final yProgress = (flake.yOffset + t * flake.speed) % 1.0;
      final y = yProgress * (size.height + 20) - 10;
      final sway = math.sin(t * math.pi * 2 + flake.swayPhase) * flake.swayAmp;
      final x = (flake.xFrac * size.width + sway) % size.width;

      if (flake.isSpark) {
        paint.color = sparkColor.withValues(alpha: sparkColor.a * flake.alpha);
        final r = flake.radius * 1.45;
        final path = Path()
          ..moveTo(x, y - r)
          ..quadraticBezierTo(x, y, x + r, y)
          ..quadraticBezierTo(x, y, x, y + r)
          ..quadraticBezierTo(x, y, x - r, y)
          ..quadraticBezierTo(x, y, x, y - r)
          ..close();
        canvas.drawPath(path, paint);
      } else {
        paint.color = snowColor.withValues(alpha: snowColor.a * flake.alpha);
        canvas.drawCircle(Offset(x, y), flake.radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SnowfallPainter oldDelegate) {
    return oldDelegate.snowColor != snowColor ||
        oldDelegate.sparkColor != sparkColor;
  }
}
