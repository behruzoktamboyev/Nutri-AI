import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../models/auth_models.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'waitlist_screen.dart';

class _HeroPreview {
  const _HeroPreview({
    required this.tableBadge,
    required this.targetKcalText,
    required this.ringProgress,
    required this.dishName,
    required this.dishKcal,
    required this.statusNote,
  });

  final String tableBadge;
  final String targetKcalText;
  final double ringProgress;
  final String dishName;
  final String dishKcal;
  final String statusNote;
}

/// Editorial Welcome / Auth entry screen matching Nutri AI's deep forest
/// emerald palette, live odometer preview card, and discreet demo sheet.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  static const List<_HeroPreview> _previews = [
    _HeroPreview(
      tableBadge: 'Stol №9',
      targetKcalText: '1 912',
      ringProgress: 0.72,
      dishName: 'Choyxona palov (yengil)',
      dishKcal: '460 kcal',
      statusNote: "Stol №9 · Me'yorida",
    ),
    _HeroPreview(
      tableBadge: 'Stol №1',
      targetKcalText: '1 740',
      ringProgress: 0.64,
      dishName: "Grechka va tovuq ko'kragi",
      dishKcal: '340 kcal',
      statusNote: 'Stol №1 · Tavsiya etiladi',
    ),
    _HeroPreview(
      tableBadge: 'Stol №8',
      targetKcalText: '2 050',
      ringProgress: 0.80,
      dishName: 'Sabzavotli omlet',
      dishKcal: '240 kcal',
      statusNote: 'Stol №8 · Nonushta',
    ),
  ];

  late final AnimationController _cardAmbientController;
  late final AnimationController _entranceController;
  late final AnimationController _sheenController;
  Timer? _cycleTimer;

  late final Animation<double> _topFade;
  late final Animation<Offset> _topSlide;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _copyFade;
  late final Animation<Offset> _copySlide;
  late final Animation<double> _ctaFade;
  late final Animation<Offset> _ctaSlide;

  int _previewIndex = 0;
  bool _pilotInviteOnly = false;
  bool _demoLoading = true;
  bool _primaryPressed = false;
  String? _busyDemoId;
  List<DemoAccount> _demoAccounts = const [];

  @override
  void initState() {
    super.initState();

    _cardAmbientController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();

    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5200),
    )..repeat();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    )..forward();

    _topFade = _fadeInterval(0.00, 0.42);
    _topSlide = _slideInterval(0.00, 0.42);

    _cardFade = _fadeInterval(0.10, 0.58);
    _cardSlide = _slideInterval(0.10, 0.58);

    _copyFade = _fadeInterval(0.24, 0.78);
    _copySlide = _slideInterval(0.24, 0.78);

    _ctaFade = _fadeInterval(0.42, 1.00);
    _ctaSlide = _slideInterval(0.42, 1.00);

    _cycleTimer = Timer.periodic(const Duration(milliseconds: 3600), (_) {
      if (!mounted) return;
      setState(() {
        _previewIndex = (_previewIndex + 1) % _previews.length;
      });
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPilotStatus();
      _loadDemoAccounts();
    });
  }

  Animation<double> _fadeInterval(double start, double end) {
    return CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
  }

  Animation<Offset> _slideInterval(double start, double end) {
    return Tween<Offset>(
      begin: const Offset(0, 12),
      end: Offset.zero,
    ).animate(_fadeInterval(start, end));
  }

  Future<void> _loadPilotStatus() async {
    if (!mounted) return;
    final session = AppScope.read(context).session;
    try {
      final status = await session.getPilotStatus();
      if (!mounted) return;
      setState(() => _pilotInviteOnly = status.pilotInviteOnly);
    } catch (_) {
      // Optional status flag; entry actions continue smoothly without it.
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

  void _openRegister() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RegisterScreen(pilotInviteOnly: _pilotInviteOnly),
      ),
    );
  }

  void _openLogin() {
    HapticFeedback.selectionClick();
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

  Future<void> _openDemoSheet() async {
    HapticFeedback.selectionClick();
    final l10n = context.l10n;
    String? sheetError;

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final colors = sheetContext.colors;
            final text = Theme.of(sheetContext).textTheme;

            Future<void> loginDemo(DemoAccount acc) async {
              if (_busyDemoId != null) return;
              setState(() => _busyDemoId = acc.identifier);
              setSheetState(() => sheetError = null);
              try {
                await AppScope.read(context).session.loginWithPassword(
                      identifier: acc.identifier,
                      password: acc.password,
                    );
                if (sheetContext.mounted &&
                    Navigator.of(sheetContext).canPop()) {
                  Navigator.of(sheetContext).pop();
                }
              } catch (error) {
                if (sheetContext.mounted) {
                  setSheetState(() {
                    sheetError = apiErrorMessage(
                      sheetContext,
                      error,
                      unauthorizedAsInvalidCredentials: true,
                    );
                  });
                }
              } finally {
                if (mounted) {
                  setState(() => _busyDemoId = null);
                }
                if (sheetContext.mounted) {
                  setSheetState(() {});
                }
              }
            }

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.welcomeDemoSheetTitle,
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (sheetError != null) ...[
                      InlineErrorBanner(message: sheetError!),
                      const SizedBox(height: 10),
                    ],
                    if (_demoLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else
                      ..._demoAccounts.map((acc) {
                        final isBusy = _busyDemoId == acc.identifier;
                        final name = (acc.fullName?.trim().isNotEmpty ?? false)
                            ? acc.fullName!.trim()
                            : acc.identifier;
                        final roleTag = _demoRoleTag(l10n, acc);
                        final isPremium =
                            acc.subscriptionTier == SubscriptionTier.premium;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Material(
                            color: colors.surfaceContainerHighest
                                .withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: _busyDemoId == null
                                  ? () => loginDemo(acc)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isPremium
                                            ? colors.primaryContainer
                                            : colors.surface,
                                      ),
                                      child: Icon(
                                        isPremium
                                            ? Icons.workspace_premium_rounded
                                            : Icons.person_outline_rounded,
                                        size: 18,
                                        color: colors.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.titleSmall?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            '${acc.identifier} · $roleTag',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: text.bodySmall?.copyWith(
                                              color: sheetContext.nutri.muted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (isBusy)
                                      const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    else
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: sheetContext.nutri.muted,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _cycleTimer?.cancel();
    _cardAmbientController.dispose();
    _entranceController.dispose();
    _sheenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final nutri = context.nutri;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preview = _previews[_previewIndex];

    final canvasColor =
        isDark ? AppDarkPalette.background : const Color(0xFFF7F8F5);

    return Scaffold(
      backgroundColor: canvasColor,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact = constraints.maxHeight < 680;
            final hPad = constraints.maxWidth < 360 ? 18.0 : 24.0;
            final heroHeight = isCompact ? 178.0 : 196.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                hPad,
                isCompact ? 14 : 20,
                hPad,
                isCompact ? 12 : 18,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: math.max(
                    0,
                    constraints.maxHeight - (isCompact ? 26 : 38),
                  ),
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // 1. Minimal editorial top header
                        _StaggeredSlideFade(
                          fade: _topFade,
                          offset: _topSlide,
                          child: Row(
                            children: [
                              const NutriLogo(size: 30),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color:
                                        colors.outline.withValues(alpha: 0.7),
                                  ),
                                ),
                                child: Text(
                                  l10n.welcomeNewYearBadge,
                                  style: text.labelSmall?.copyWith(
                                    color: nutri.muted,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isCompact ? 18 : 26),

                        // 2. Signature Deep Emerald Hero Preview Card
                        _StaggeredSlideFade(
                          fade: _cardFade,
                          offset: _cardSlide,
                          child: _WelcomeEmeraldHeroCard(
                            height: heroHeight,
                            planLabel: l10n.welcomePlanPreviewTitle,
                            preview: preview,
                            snowAnimation: _cardAmbientController,
                            sheenAnimation: _sheenController,
                          ),
                        ),

                        SizedBox(height: isCompact ? 20 : 28),

                        // 3. Human left-aligned editorial copy
                        _StaggeredSlideFade(
                          fade: _copyFade,
                          offset: _copySlide,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.welcomeKicker,
                                style: text.labelLarge?.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppDarkPalette.primary
                                      : const Color(0xFF165A45),
                                ),
                              ),
                              SizedBox(height: isCompact ? 6 : 8),
                              Text(
                                l10n.welcomeEditorialTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: text.headlineMedium?.copyWith(
                                  fontSize: isCompact ? 24 : 27,
                                  fontWeight: FontWeight.w800,
                                  height: 1.18,
                                  letterSpacing: -0.6,
                                  color: isDark
                                      ? colors.onSurface
                                      : const Color(0xFF111A16),
                                ),
                              ),
                              SizedBox(height: isCompact ? 8 : 10),
                              Text(
                                l10n.welcomeEditorialBody,
                                style: text.bodyMedium?.copyWith(
                                  fontSize: isCompact ? 14 : 14.5,
                                  height: 1.45,
                                  color: isDark
                                      ? nutri.muted
                                      : const Color(0xFF5A6660),
                                ),
                              ),
                            ],
                          ),
                        ),

                        SizedBox(height: isCompact ? 20 : 28),

                        // 4. Thumb-friendly bottom action stack
                        _StaggeredSlideFade(
                          fade: _ctaFade,
                          offset: _ctaSlide,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              AnimatedScale(
                                scale: _primaryPressed ? 0.97 : 1.0,
                                duration: const Duration(milliseconds: 110),
                                curve: Curves.easeOut,
                                child: Material(
                                  color: isDark
                                      ? colors.primary
                                      : AppPalette.primary,
                                  borderRadius: BorderRadius.circular(16),
                                  elevation: 1,
                                  shadowColor: AppPalette.primary
                                      .withValues(alpha: 0.28),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    onTap: _openRegister,
                                    onHighlightChanged: (v) {
                                      if (_primaryPressed != v) {
                                        setState(() => _primaryPressed = v);
                                      }
                                    },
                                    child: SizedBox(
                                      height: 54,
                                      child: Center(
                                        child: Text(
                                          l10n.welcomeStartCta,
                                          style: text.titleMedium?.copyWith(
                                            color: isDark
                                                ? colors.onPrimary
                                                : Colors.white,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 0.1,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Material(
                                color: colors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color:
                                        colors.outline.withValues(alpha: 0.7),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: _openLogin,
                                  child: SizedBox(
                                    height: 52,
                                    child: Center(
                                      child: Text(
                                        l10n.welcomeSignInCta,
                                        style: text.titleMedium?.copyWith(
                                          color: colors.onSurface,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Center(
                                child: TextButton.icon(
                                  onPressed: _openDemoSheet,
                                  style: TextButton.styleFrom(
                                    foregroundColor: nutri.muted,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.person_outline_rounded,
                                    size: 16,
                                  ),
                                  label: Text(
                                    l10n.welcomeQuickDemoTrigger,
                                    style: text.labelLarge?.copyWith(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: nutri.muted,
                                    ),
                                  ),
                                ),
                              ),
                              if (_pilotInviteOnly)
                                Center(
                                  child: TextButton.icon(
                                    onPressed: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => const WaitlistScreen(),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.lock_clock_outlined,
                                      size: 15,
                                    ),
                                    label: Text(l10n.waitlistButton),
                                  ),
                                ),
                            ],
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
    );
  }
}

class _StaggeredSlideFade extends StatelessWidget {
  const _StaggeredSlideFade({
    required this.fade,
    required this.offset,
    required this.child,
  });

  final Animation<double> fade;
  final Animation<Offset> offset;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: fade,
      builder: (context, inner) => Opacity(
        opacity: fade.value,
        child: Transform.translate(
          offset: offset.value,
          child: inner,
        ),
      ),
      child: child,
    );
  }
}

class _WelcomeEmeraldHeroCard extends StatefulWidget {
  const _WelcomeEmeraldHeroCard({
    required this.height,
    required this.planLabel,
    required this.preview,
    required this.snowAnimation,
    required this.sheenAnimation,
  });

  final double height;
  final String planLabel;
  final _HeroPreview preview;
  final Animation<double> snowAnimation;
  final Animation<double> sheenAnimation;

  @override
  State<_WelcomeEmeraldHeroCard> createState() =>
      _WelcomeEmeraldHeroCardState();
}

class _WelcomeEmeraldHeroCardState extends State<_WelcomeEmeraldHeroCard>
    with TickerProviderStateMixin {
  static const Duration _progressDuration = Duration(milliseconds: 900);
  static const Duration _tiltDuration = Duration(milliseconds: 420);
  static const Curve _progressCurve = Curves.easeOutCubic;
  static const Curve _tiltCurve = Curves.easeOutCubic;

  late final AnimationController _progressController;
  late final AnimationController _tiltController;

  double _fromProgress = 0;
  double _toProgress = 0;
  int _fromKcal = 0;
  int _toKcal = 0;
  Offset _tilt = Offset.zero;
  Offset _tiltStart = Offset.zero;

  static int _parseKcal(String text) =>
      int.tryParse(text.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

  double get _animatedProgress {
    final t = _progressCurve.transform(_progressController.value);
    return _fromProgress + ((_toProgress - _fromProgress) * t);
  }

  int get _animatedKcal {
    final t = _progressCurve.transform(_progressController.value);
    return (_fromKcal + ((_toKcal - _fromKcal) * t)).round();
  }

  @override
  void initState() {
    super.initState();
    _toProgress = widget.preview.ringProgress;
    _toKcal = _parseKcal(widget.preview.targetKcalText);
    _progressController = AnimationController(
      vsync: this,
      duration: _progressDuration,
    )..forward();
    _tiltController = AnimationController(
      vsync: this,
      duration: _tiltDuration,
    )..addListener(_onTiltTick);
  }

  @override
  void didUpdateWidget(covariant _WelcomeEmeraldHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preview != widget.preview) {
      _fromProgress = _animatedProgress;
      _fromKcal = _animatedKcal;
      _toProgress = widget.preview.ringProgress;
      _toKcal = _parseKcal(widget.preview.targetKcalText);
      _progressController.forward(from: 0);
    }
  }

  void _onTiltTick() {
    if (!mounted) return;
    final t = _tiltCurve.transform(_tiltController.value);
    setState(() {
      _tilt = Offset.lerp(_tiltStart, Offset.zero, t) ?? Offset.zero;
    });
  }

  void _onPanStart(DragStartDetails details) {
    _tiltController.stop();
  }

  void _onPanUpdate(DragUpdateDetails details) {
    _tiltController.stop();
    setState(() {
      _tilt = Offset(
        (_tilt.dx + (details.delta.dx * 0.0025)).clamp(-0.16, 0.16),
        (_tilt.dy + (details.delta.dy * 0.0025)).clamp(-0.16, 0.16),
      );
    });
  }

  void _resetTilt() {
    if (_tilt == Offset.zero) return;
    _tiltStart = _tilt;
    _tiltController.forward(from: 0);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _tiltController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preview = widget.preview;
    final tiltMatrix = Matrix4.identity()
      ..setEntry(3, 2, 0.001)
      ..rotateX(_tilt.dy)
      ..rotateY(_tilt.dx);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: _onPanStart,
      onPanUpdate: _onPanUpdate,
      onPanEnd: (_) => _resetTilt(),
      onPanCancel: _resetTilt,
      child: Transform(
        alignment: Alignment.center,
        transform: tiltMatrix,
        child: Container(
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0C3225),
                Color(0xFF0E4434),
                Color(0xFF165A45),
              ],
              stops: [0.0, 0.48, 1.0],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0E4434).withValues(alpha: 0.24),
                blurRadius: 22,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Clipped ambient winter snowfall strictly inside the dark emerald card
              IgnorePointer(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _CardSnowfallPainter(
                      animation: widget.snowAnimation,
                    ),
                  ),
                ),
              ),
              // Subtle periodic glass-sheen sweep (~every 5s)
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: widget.sheenAnimation,
                  builder: (context, _) {
                    final t = widget.sheenAnimation.value;
                    if (t > 0.26) return const SizedBox.shrink();
                    final sweep = (t / 0.26) * 2.8 - 1.4;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(sweep - 0.55, -0.5),
                          end: Alignment(sweep + 0.55, 0.5),
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.08),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top label + cross-fading Pevzner table pill
                    Row(
                      children: [
                        Text(
                          widget.planLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        const Spacer(),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 350),
                          child: Container(
                            key: ValueKey(preview.tableBadge),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white.withValues(alpha: 0.14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.18),
                              ),
                            ),
                            child: Text(
                              preview.tableBadge,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.primaryContainer,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    // Middle: animated circular progress arc + target kcal
                    AnimatedBuilder(
                      animation: _progressController,
                      builder: (context, _) {
                        final animatedProgress = _animatedProgress;
                        final animatedKcal = _animatedKcal;
                        final percent =
                            (animatedProgress.clamp(0.0, 1.0) * 100).round();
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 68,
                              height: 68,
                              child: CustomPaint(
                                painter: _MiniHeroRingPainter(
                                  progress: animatedProgress,
                                ),
                                child: Center(
                                  child: Text(
                                    '$percent%',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white.withValues(
                                        alpha: 0.92,
                                      ),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          formatInt(animatedKcal),
                                          maxLines: 1,
                                          softWrap: false,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.7,
                                            color: Colors.white,
                                            height: 1.05,
                                            fontFeatures: [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        'kcal',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppPalette.primaryContainer
                                              .withValues(alpha: 0.85),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 450),
                                    transitionBuilder: (child, anim) =>
                                        FadeTransition(
                                      opacity: anim,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.22),
                                          end: Offset.zero,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: anim,
                                            curve: Curves.easeOutCubic,
                                          ),
                                        ),
                                        child: child,
                                      ),
                                    ),
                                    child: Column(
                                      key: ValueKey(preview.dishName),
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${preview.dishName} · ${preview.dishKcal}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          preview.statusNote,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w500,
                                            color: AppPalette.primaryContainer
                                                .withValues(alpha: 0.82),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniHeroRingPainter extends CustomPainter {
  const _MiniHeroRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 6.5;
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0) {
      final gradient = SweepGradient(
        startAngle: 0,
        endAngle: sweep.clamp(0.25, 2 * math.pi),
        colors: const [
          Color(0xFF42A87C),
          AppPalette.accent,
          Color(0xFFA8F0CB),
        ],
        transform: const GradientRotation(-math.pi / 2),
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..shader = gradient.createShader(rect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniHeroRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _CardSnowflake {
  const _CardSnowflake({
    required this.xFrac,
    required this.yOffset,
    required this.speed,
    required this.radius,
    required this.swayAmp,
    required this.swayPhase,
    required this.alpha,
  });

  final double xFrac;
  final double yOffset;
  final double speed;
  final double radius;
  final double swayAmp;
  final double swayPhase;
  final double alpha;
}

class _CardSnowfallPainter extends CustomPainter {
  _CardSnowfallPainter({required this.animation}) : super(repaint: animation);

  final Animation<double> animation;

  static final List<_CardSnowflake> _flakes = List.generate(20, (i) {
    final h1 = ((i * 73 + 19) % 100) / 100.0;
    final h2 = ((i * 41 + 7) % 100) / 100.0;
    final h3 = ((i * 29 + 53) % 100) / 100.0;
    final depth = i % 3; // 0 = near, 1 = mid, 2 = far
    return _CardSnowflake(
      xFrac: h1,
      yOffset: h2,
      speed: depth == 0 ? 1.0 : (depth == 1 ? 0.72 : 0.48),
      radius: depth == 0 ? 2.1 : (depth == 1 ? 1.5 : 1.05),
      swayAmp: 6.0 + h3 * 8.0,
      swayPhase: h3 * math.pi * 2,
      alpha: depth == 0 ? 0.34 : (depth == 1 ? 0.22 : 0.14),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final paint = Paint()..style = PaintingStyle.fill;
    for (final f in _flakes) {
      final yFrac = (f.yOffset + t * f.speed) % 1.0;
      final y = yFrac * (size.height + 16) - 8;
      final sway =
          math.sin(t * math.pi * 2 * f.speed + f.swayPhase) * f.swayAmp;
      final x = (f.xFrac * size.width + sway).clamp(4.0, size.width - 4.0);
      paint.color = Colors.white.withValues(alpha: f.alpha);
      canvas.drawCircle(Offset(x, y), f.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CardSnowfallPainter oldDelegate) => false;
}
