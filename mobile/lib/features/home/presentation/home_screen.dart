import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_scope.dart';
import '../../../core/l10n/l10n_ext.dart';
import '../../../core/scaling/app_scale_tokens.dart';
import '../../../core/storage/app_data_cache.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/error_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/labels.dart';
import '../../../core/widgets/nutri_pull_to_refresh.dart';
import '../../../core/widgets/nutri_widgets.dart';
import '../../../core/widgets/profile_avatar_badge.dart';
import '../../../shared/widgets/odometer_number.dart';
import '../../diet_tables/domain/diet_table_catalog.dart';
import '../../diary/models/diary_models.dart';
import '../../diary/presentation/quick_add_sheet.dart';
import '../../marketplace/presentation/marketplace_screen.dart';
import '../../marketplace/presentation/order_detail_screen.dart';
import '../../profile/presentation/dietitians_screen.dart';
import '../models/home_status_models.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onOpenProfile,
    required this.onOpenDiary,
  });

  final VoidCallback onOpenProfile;
  final VoidCallback onOpenDiary;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _daysAgo = 0;
  DailyDiary? _diary;
  ActiveOrderStatus? _orderStatus;
  UpcomingAppointment? _appointment;
  bool _loadingDiary = true;
  bool _loadingOrder = true;
  bool _loadingAppointment = true;
  String? _diaryError;
  String? _orderError;
  String? _appointmentError;
  int _replayKey = 0;

  DateTime get _selectedDate =>
      dateOnly(DateTime.now().subtract(Duration(days: _daysAgo)));

  AppDataCache get _cache => AppScope.read(context).dependencies.cache;

  int? get _userId => AppScope.read(context).session.user?.id;

  DailyDiary? _readCachedDiary() {
    final userId = _userId;
    return userId == null ? null : _cache.readDiary(userId, _selectedDate);
  }

  @override
  void initState() {
    super.initState();
    final cachedDiary = _readCachedDiary();
    _diary = cachedDiary;
    _loadingDiary = cachedDiary == null;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _load(showLoading: false),
    );
  }

  void _replayCounters() {
    HapticFeedback.lightImpact();
    setState(() => _replayKey++);
  }

  Future<void> _load({bool showLoading = true}) async {
    await Future.wait([
      _loadDiary(showLoading: showLoading),
      _loadOrder(showLoading: showLoading),
      _loadAppointment(showLoading: showLoading),
    ]);
  }

  Future<void> _loadDiary({bool showLoading = false}) async {
    if (!mounted) return;
    if (showLoading && _diary == null) {
      setState(() {
        _loadingDiary = true;
        _diaryError = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final diary = await deps.diaryRepository.getDiary(_selectedDate);
      if (!mounted) return;
      setState(() {
        _diary = diary;
        _loadingDiary = false;
        _diaryError = null;
        _replayKey++;
      });
      final userId = _userId;
      if (userId != null) {
        await _cache.writeDiary(userId, diary);
      }
    } catch (error) {
      if (!mounted) return;
      if (_diary == null) {
        setState(() {
          _diaryError = apiErrorMessage(context, error);
          _loadingDiary = false;
        });
      }
    }
  }

  Future<void> _loadOrder({bool showLoading = false}) async {
    if (!mounted) return;
    if (showLoading && _orderStatus == null) {
      setState(() {
        _loadingOrder = true;
        _orderError = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final order = await deps.orderRepository.getActiveOrder();
      if (!mounted) return;
      setState(() {
        _orderStatus = order;
        _loadingOrder = false;
        _orderError = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (_orderStatus == null) {
        setState(() {
          _orderError = apiErrorMessage(context, error);
          _loadingOrder = false;
        });
      }
    }
  }

  Future<void> _loadAppointment({bool showLoading = false}) async {
    if (!mounted) return;
    if (showLoading && _appointment == null) {
      setState(() {
        _loadingAppointment = true;
        _appointmentError = null;
      });
    }
    try {
      final deps = AppScope.read(context).dependencies;
      final appointment =
          await deps.appointmentRepository.getUpcomingAppointment();
      if (!mounted) return;
      setState(() {
        _appointment = appointment;
        _loadingAppointment = false;
        _appointmentError = null;
      });
    } catch (error) {
      if (!mounted) return;
      if (_appointment == null) {
        setState(() {
          _appointmentError = apiErrorMessage(context, error);
          _loadingAppointment = false;
        });
      }
    }
  }

  void _shiftDay(int deltaDaysAgo) {
    final next = (_daysAgo + deltaDaysAgo).clamp(0, 365);
    if (next == _daysAgo) return;
    setState(() {
      _daysAgo = next;
      final cached = _readCachedDiary();
      _diary = cached;
      _loadingDiary = cached == null;
      _diaryError = null;
    });
    _loadDiary();
  }

  Future<void> _pickDate() async {
    final today = dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: today.subtract(const Duration(days: 365)),
      lastDate: today,
      helpText: context.l10n.historyTitle,
    );
    if (picked == null || !mounted) return;
    final offset = today.difference(dateOnly(picked)).inDays.clamp(0, 365);
    if (offset == _daysAgo) return;
    setState(() {
      _daysAgo = offset;
      final cached = _readCachedDiary();
      _diary = cached;
      _loadingDiary = cached == null;
      _diaryError = null;
    });
    await _loadDiary();
  }

  Future<void> _quickAdd() async {
    final entry = await showQuickAddSheet(
      context,
      initialSlot: defaultSlotForNow(),
      date: _selectedDate,
    );
    if (entry != null && mounted) {
      showAppSnackBar(context, context.l10n.entrySaved);
      await _load(showLoading: false);
    }
  }

  Future<void> _openDelivery() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MarketplaceScreen()),
    );
    if (mounted) await _load(showLoading: false);
  }

  Future<void> _openOrderDetails(ActiveOrderStatus order) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => OrderDetailScreen(orderId: order.id),
      ),
    );
    if (mounted) await _loadOrder();
  }

  Future<void> _openAppointmentDetails() async {
    final appointment = _appointment;
    if (appointment == null) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _AppointmentDetailsSheet(appointment: appointment),
    );
  }

  Future<void> _openBooking() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const DietitiansScreen()),
    );
    if (mounted) await _loadAppointment(showLoading: true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final session = AppScope.of(context).session;
    final profile = session.profile;
    final progress = session.progress;
    final selectedDate = _selectedDate;
    final targetKcal = profile?.effectiveTargetKcal ?? 2000;
    final consumedKcal = _diary?.consumedKcal ?? 0;
    final remainingKcal =
        targetKcal - consumedKcal < 0 ? 0 : targetKcal - consumedKcal;
    final recommendedNumber = recommendedDietTableForProfile(profile);
    final dietCatalog = buildDietTableCatalog(l10n);
    final recommendedTable = dietCatalog.firstWhere(
      (table) => table.number == recommendedNumber,
      orElse: () => dietCatalog.last,
    );
    return Scaffold(
      backgroundColor: context.colors.surface == AppDarkPalette.surface
          ? AppDarkPalette.background
          : Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: NutriPullToRefresh(
          onRefresh: () => _load(showLoading: false),
          builder: (context, refreshState) => ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              _Header(
                now: selectedDate,
                onOpenProfile: widget.onOpenProfile,
              ),
              const SizedBox(height: 12),
              if (_diaryError != null && _diary == null) ...[
                InlineErrorBanner(message: _diaryError!),
                const SizedBox(height: 8),
              ] else if (_loadingDiary && _diary == null) ...[
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              ],
              Container(
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: context.colors.outline.withValues(alpha: 0.55),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: context.colors.shadow.withValues(alpha: 0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    _HeroCard(
                      consumedKcal: consumedKcal.toDouble(),
                      remainingKcal: remainingKcal.toDouble(),
                      targetKcal: targetKcal.toDouble(),
                      dietTableLabel: recommendedTable.code,
                      refreshState: refreshState,
                      replayKey: _replayKey,
                      onTapRing: _replayCounters,
                      onViewStatistics: widget.onOpenDiary,
                    ),
                    Divider(
                      height: 1,
                      color: context.colors.outline.withValues(alpha: 0.45),
                    ),
                    _MacroBreakdownCard(
                      consumedProtein: _diary?.consumedProtein ?? 0,
                      targetProtein:
                          (profile?.effectiveProteinG ?? 120).toDouble(),
                      consumedFat: _diary?.consumedFat ?? 0,
                      targetFat: (profile?.effectiveFatG ?? 70).toDouble(),
                      consumedCarbs: _diary?.consumedCarbs ?? 0,
                      targetCarbs: (profile?.effectiveCarbsG ?? 250).toDouble(),
                      refreshState: refreshState,
                      replayKey: _replayKey,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              _DateNavigator(
                date: selectedDate,
                onPrevious: () => _shiftDay(1),
                onNext: _daysAgo == 0 ? null : () => _shiftDay(-1),
                onTapDate: _pickDate,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 210,
                    child: _AddMealButton(onTap: _quickAdd),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 132,
                    child: _BozorButton(onTap: _openDelivery),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _OrderStatusCard(
                order: _orderStatus,
                loading: _loadingOrder,
                error: _orderError,
                onRetry: () => _loadOrder(showLoading: true),
                onOpenDetails: _openOrderDetails,
                onOrder: _openDelivery,
              ),
              const SizedBox(height: 8),
              _AppointmentCard(
                appointment: _appointment,
                loading: _loadingAppointment,
                error: _appointmentError,
                onRetry: () => _loadAppointment(showLoading: true),
                onOpenDetails: _openAppointmentDetails,
                onBook: _openBooking,
              ),
              const SizedBox(height: 12),
              _QuickStatsRow(
                waterMl: progress?.todayWaterMl ?? progress?.targetWaterMl ?? 0,
                waterTargetMl: progress?.targetWaterMl ??
                    profile?.effectiveWaterMl ??
                    2000,
                weightKg:
                    progress?.currentWeightKg ?? profile?.currentWeightKg ?? 0,
                streakDays: progress?.streakDays ?? 0,
                replayKey: _replayKey,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.now,
    required this.onOpenProfile,
  });

  final DateTime now;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final sc = context.sc;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatDayDate(now, lang),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: context.colors.onSurface,
                    height: 1.2,
                  ),
                ),
              ),
              SizedBox(height: sc.gap(3)),
              Text(
                formatWeekday(now.weekday, lang),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: context.nutri.muted,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: sc.gap(4)),
        ProfileAvatarBadge(onTap: onOpenProfile),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.consumedKcal,
    required this.remainingKcal,
    required this.targetKcal,
    required this.dietTableLabel,
    required this.refreshState,
    required this.replayKey,
    this.onTapRing,
    required this.onViewStatistics,
  });

  final double consumedKcal;
  final double remainingKcal;
  final double targetKcal;
  final String dietTableLabel;
  final PullRefreshState refreshState;
  final int replayKey;
  final VoidCallback? onTapRing;
  final VoidCallback onViewStatistics;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final progress = targetKcal <= 0
        ? 0.0
        : (consumedKcal / targetKcal).clamp(0.0, 1.0).toDouble();
    final sc = context.sc;
    return LayoutBuilder(
      builder: (context, constraints) {
        final ringSize = math.min(
          sc.s(142, min: 122, max: 158),
          constraints.maxWidth * 0.56,
        );
        final innerWidth = ringSize * 0.72;
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF0C3225),
                AppPalette.primary,
                AppPalette.secondary,
              ],
              stops: [0.0, 0.45, 1.0],
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -28,
                top: -42,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.06),
                  ),
                ),
              ),
              Positioned(
                left: -46,
                bottom: -64,
                child: Container(
                  width: 140,
                  height: 140,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppPalette.accent.withValues(alpha: 0.14),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  sc.gap(14),
                  sc.gap(12),
                  sc.gap(14),
                  sc.gap(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: sc.gap(10),
                          vertical: sc.gap(5),
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(sc.radius(999)),
                          color: Colors.white.withValues(alpha: 0.13),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restaurant_menu_rounded,
                              size: sc.s(13, min: 11, max: 16),
                              color: AppPalette.primaryContainer,
                            ),
                            SizedBox(width: sc.gap(5)),
                            Text(
                              dietTableLabel,
                              maxLines: 1,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppPalette.primaryContainer,
                                height: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(height: sc.gap(4)),
                    Center(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTapRing,
                        child: SizedBox(
                          width: ringSize,
                          height: ringSize,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              TweenAnimationBuilder<double>(
                                key: ValueKey('hero-ring-$replayKey'),
                                tween: Tween<double>(begin: 0, end: progress),
                                duration: const Duration(milliseconds: 980),
                                curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                                builder: (context, animatedProgress, _) =>
                                    CustomPaint(
                                  size: Size.square(ringSize),
                                  painter: _CalorieRingPainter(
                                    progress: animatedProgress,
                                    refreshState: refreshState,
                                    diameter: ringSize,
                                    strokeWidth: sc.stroke(9.5),
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: innerWidth,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: PullMetricMotion(
                                    state: refreshState,
                                    maxOffset: 6,
                                    minScale: 0.92,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        OdometerNumber(
                                          value: formatInt(remainingKcal),
                                          replayKey: replayKey,
                                          duration: const Duration(
                                              milliseconds: 1050),
                                          minSpins: 3,
                                          maxSpins: 4,
                                          enableHaptic: true,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            fontSize: 33,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.8,
                                            color: Colors.white,
                                            height: 1.15,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          l10n.homeKcalLeft,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: Colors.white
                                                .withValues(alpha: 0.85),
                                            height: 1.25,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        OdometerNumber(
                                          value:
                                              '${formatInt(consumedKcal)} / ${formatInt(targetKcal)}',
                                          replayKey: replayKey,
                                          duration:
                                              const Duration(milliseconds: 920),
                                          minSpins: 3,
                                          maxSpins: 4,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w600,
                                            color: AppPalette.primaryContainer
                                                .withValues(alpha: 0.82),
                                            height: 1.25,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: sc.gap(4)),
                    Center(
                      child: InkWell(
                        onTap: onViewStatistics,
                        borderRadius: BorderRadius.circular(sc.radius(8)),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: sc.gap(10),
                            vertical: sc.gap(4),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  l10n.homeViewStatistics,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppPalette.primaryContainer,
                                    height: 1.25,
                                  ),
                                ),
                              ),
                              SizedBox(width: sc.gap(4)),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: sc.s(15, min: 13, max: 18),
                                color: AppPalette.primaryContainer,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({
    required this.progress,
    required this.refreshState,
    required this.diameter,
    required this.strokeWidth,
  });

  final double progress;
  final PullRefreshState refreshState;
  final double diameter;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = strokeWidth;
    final radius = (size.shortestSide - stroke - 10) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Subtle outer halo, active only while pulling or refreshing.
    final haloAlpha = refreshState.refreshing
        ? 0.14 + (0.14 * refreshState.pulseValue)
        : refreshState.pullProgress > 0
            ? 0.08 + (0.18 * refreshState.pullProgress)
            : 0.08;
    final accentHaloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = refreshState.isActive ? 1.8 : 1.0
      ..color = AppPalette.accent.withValues(
        alpha: refreshState.isActive ? haloAlpha : 0.0,
      )
      ..colorFilter = null
      ..shader = null;
    canvas.drawCircle(center, radius + 7, accentHaloPaint);
    final whiteHaloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: haloAlpha)
      ..colorFilter = null
      ..shader = null;
    canvas.drawCircle(center, radius + 7, whiteHaloPaint);

    // Delicate inner frosted disc
    final discPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.05)
      ..colorFilter = null
      ..shader = null;
    canvas.drawCircle(center, radius - 9, discPaint);

    // Track ticks for precision dial look (sequentially illuminate on pull)
    final tickPaint = Paint()
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    const tickCount = 36;
    for (var i = 0; i < tickCount; i++) {
      final frac = i / tickCount;
      final angle = -math.pi / 2 + (2 * math.pi * frac);
      final isMajor = i % 9 == 0;
      var tickAlpha = isMajor ? 0.28 : 0.10;
      if (refreshState.pullProgress > 0 && frac <= refreshState.pullProgress) {
        tickAlpha = 0.55;
      } else if (refreshState.refreshing) {
        final head = refreshState.spinValue;
        final dist = (head - frac) % 1.0;
        if (dist >= 0 && dist < 0.28) {
          tickAlpha = 0.15 + (0.55 * (1.0 - dist / 0.28));
        }
      }
      tickPaint.color = Colors.white.withValues(alpha: tickAlpha);
      final outer = radius + 6.5;
      final inner = radius + (isMajor ? 2.5 : 4.5);
      canvas.drawLine(
        Offset(center.dx + outer * math.cos(angle),
            center.dy + outer * math.sin(angle)),
        Offset(center.dx + inner * math.cos(angle),
            center.dy + inner * math.sin(angle)),
        tickPaint,
      );
    }

    // Background track
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.14),
    );

    final progressValue = progress.clamp(0.0, 1.0);
    final pull = refreshState.pullProgress.clamp(0.0, 1.0);
    final double startAngle;
    final double sweepProgress;
    if (refreshState.refreshing) {
      startAngle = -math.pi / 2 + (refreshState.spinValue * 2 * math.pi);
      sweepProgress = progressValue;
    } else if (pull > 0) {
      startAngle = -math.pi / 2;
      sweepProgress = progressValue + ((1.0 - progressValue) * pull);
    } else {
      startAngle = -math.pi / 2;
      sweepProgress = progressValue;
    }

    final arcAlpha = refreshState.refreshing
        ? 0.78 + (0.22 * refreshState.pulseValue)
        : pull > 0
            ? 1.0 - (0.15 * pull)
            : 1.0;
    final sweep = 2 * math.pi * sweepProgress.clamp(0.0, 1.0);
    if (sweep > 0) {
      final gradient = SweepGradient(
        startAngle: 0,
        endAngle: sweep.clamp(0.2, 2 * math.pi),
        colors: [
          const Color(0xFF42A87C).withValues(alpha: arcAlpha),
          AppPalette.accent.withValues(alpha: arcAlpha),
          const Color(0xFFA8F0CB).withValues(alpha: arcAlpha),
        ],
        transform: GradientRotation(startAngle),
      );
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = Colors.transparent
        ..colorFilter = null
        ..shader = gradient.createShader(rect);
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        arcPaint,
      );

      // End cap indicator dot when idle
      if (!refreshState.refreshing && pull == 0) {
        final endAngle = startAngle + sweep;
        final dotCenter = Offset(
          center.dx + radius * math.cos(endAngle),
          center.dy + radius * math.sin(endAngle),
        );
        canvas.drawCircle(
          dotCenter,
          stroke * 0.34,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.diameter != diameter ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.refreshState.pullProgress != refreshState.pullProgress ||
        oldDelegate.refreshState.refreshing != refreshState.refreshing ||
        oldDelegate.refreshState.spinValue != refreshState.spinValue ||
        oldDelegate.refreshState.pulseValue != refreshState.pulseValue;
  }
}

class _MacroBreakdownCard extends StatelessWidget {
  const _MacroBreakdownCard({
    required this.consumedProtein,
    required this.targetProtein,
    required this.consumedFat,
    required this.targetFat,
    required this.consumedCarbs,
    required this.targetCarbs,
    required this.refreshState,
    required this.replayKey,
  });

  final double consumedProtein;
  final double targetProtein;
  final double consumedFat;
  final double targetFat;
  final double consumedCarbs;
  final double targetCarbs;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ColoredBox(
      color: context.colors.surface,
      child: Row(
        children: [
          Expanded(
            child: _MacroBar(
              label: l10n.protein,
              progress: targetProtein <= 0
                  ? 0
                  : (consumedProtein / targetProtein).clamp(0.0, 1.0),
              color: context.colors.secondary,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.fat,
              progress: targetFat <= 0
                  ? 0
                  : (consumedFat / targetFat).clamp(0.0, 1.0),
              color: context.nutri.fat,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
          Expanded(
            child: _MacroBar(
              label: l10n.carbs,
              progress: targetCarbs <= 0
                  ? 0
                  : (consumedCarbs / targetCarbs).clamp(0.0, 1.0),
              color: context.nutri.accent,
              refreshState: refreshState,
              replayKey: replayKey,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.progress,
    required this.color,
    required this.refreshState,
    required this.replayKey,
  });

  final String label;
  final double progress;
  final Color color;
  final PullRefreshState refreshState;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final sc = context.sc;
    final percent = (progress.clamp(0.0, 1.0) * 100).round();
    final labelStyle = TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: context.colors.onSurface,
      height: 1.2,
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: sc.gap(10)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sc.gap(3)),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: PullMetricMotion(
                state: refreshState,
                maxOffset: 2.5,
                minScale: 0.95,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$label ', style: labelStyle),
                    OdometerNumber(
                      value: '$percent%',
                      replayKey: replayKey,
                      duration: const Duration(milliseconds: 820),
                      minSpins: 3,
                      maxSpins: 3,
                      style: labelStyle,
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: sc.gap(6)),
          SizedBox(
            width: sc.s(86, min: 66, max: 104),
            height: sc.stroke(6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(sc.radius(3.5)),
              child: Stack(
                children: [
                  Container(color: context.colors.surfaceContainerHighest),
                  TweenAnimationBuilder<double>(
                    key: ValueKey('macro-bar-$label-$replayKey'),
                    tween: Tween<double>(
                      begin: 0,
                      end: progress.clamp(0.0, 1.0),
                    ),
                    duration: const Duration(milliseconds: 820),
                    curve: const Cubic(0.16, 1.0, 0.3, 1.0),
                    builder: (context, animWidth, _) => FractionallySizedBox(
                      widthFactor: animWidth,
                      child: Container(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateNavigator extends StatelessWidget {
  const _DateNavigator({
    required this.date,
    required this.onPrevious,
    required this.onNext,
    required this.onTapDate,
  });

  final DateTime date;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onTapDate;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    final lang = Localizations.localeOf(context).languageCode;
    final label = formatDayDate(date, lang);
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        if (v > 180) {
          onPrevious();
        } else if (v < -180 && onNext != null) {
          onNext!();
        }
      },
      child: Container(
        constraints: BoxConstraints(minHeight: sc.tap(40)),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(sc.radius(12)),
          border: Border.all(
            color: context.colors.outline.withValues(alpha: 0.55),
          ),
        ),
        padding: EdgeInsets.symmetric(horizontal: sc.gap(4)),
        child: Row(
          children: [
            IconButton(
              onPressed: onPrevious,
              constraints: BoxConstraints(
                minWidth: sc.tap(40),
                minHeight: sc.tap(40),
              ),
              padding: EdgeInsets.all(sc.gap(8)),
              tooltip: l10n.back,
              icon: Icon(
                Icons.chevron_left_rounded,
                size: sc.s(22, min: 19, max: 26),
                color: context.nutri.muted,
              ),
            ),
            Expanded(
              child: InkWell(
                onTap: onTapDate,
                borderRadius: BorderRadius.circular(sc.radius(8)),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: sc.gap(8)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: sc.s(16, min: 14, max: 19),
                        color: context.colors.primary,
                      ),
                      SizedBox(width: sc.gap(7)),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: context.colors.onSurface,
                              height: 1.25,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: onNext,
              constraints: BoxConstraints(
                minWidth: sc.tap(40),
                minHeight: sc.tap(40),
              ),
              padding: EdgeInsets.all(sc.gap(8)),
              tooltip: l10n.continueLabel,
              icon: Icon(
                Icons.chevron_right_rounded,
                size: sc.s(22, min: 19, max: 26),
                color: onNext == null
                    ? context.colors.outline
                    : context.nutri.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddMealButton extends StatelessWidget {
  const _AddMealButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    return Material(
      color: context.colors.primary,
      borderRadius: BorderRadius.circular(sc.radius(14)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: sc.tap(48)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sc.gap(12),
              vertical: sc.gap(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.add_rounded,
                  size: sc.s(20, min: 17, max: 24),
                  color: context.colors.onPrimary,
                ),
                SizedBox(width: sc.gap(8)),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.addMeal,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: context.colors.onPrimary,
                        height: 1.25,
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

class _BozorButton extends StatelessWidget {
  const _BozorButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(sc.radius(14)),
        side: BorderSide(color: context.colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: sc.tap(48)),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: sc.gap(8),
              vertical: sc.gap(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.shopping_cart_outlined,
                  size: sc.s(18, min: 16, max: 22),
                  color: context.colors.primary,
                ),
                SizedBox(width: sc.gap(7)),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      l10n.bozor,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: context.colors.primary,
                        height: 1.25,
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

class _StatusCardShell extends StatelessWidget {
  const _StatusCardShell({
    required this.icon,
    required this.title,
    required this.child,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.colors.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: context.colors.primary),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: context.colors.onSurface,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
    return Container(
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: context.colors.outline.withValues(alpha: 0.5),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? content
          : Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap, child: content),
            ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.background,
    required this.foreground,
  });

  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: foreground,
          height: 1.1,
        ),
      ),
    );
  }
}

class _StatusErrorRow extends StatelessWidget {
  const _StatusErrorRow({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Icon(Icons.error_outline_rounded,
            size: 17, color: context.nutri.warning),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            l10n.homeStatusError,
            style: TextStyle(fontSize: 12, color: context.nutri.muted),
          ),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            minimumSize: const Size(0, 32),
          ),
          child: Text(l10n.retry),
        ),
      ],
    );
  }
}

class _OrderStatusCard extends StatelessWidget {
  const _OrderStatusCard({
    required this.order,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenDetails,
    required this.onOrder,
  });

  final ActiveOrderStatus? order;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<ActiveOrderStatus> onOpenDetails;
  final VoidCallback onOrder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (order == null) {
      return _StatusCardShell(
        icon: Icons.receipt_long_outlined,
        title: l10n.orderStatusTitle,
        child: loading
            ? const SizedBox(
                height: 32,
                child: Center(
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              )
            : error != null
                ? _StatusErrorRow(onRetry: onRetry)
                : Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.orderStatusEmptyTitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.nutri.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: onOrder,
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 34),
                        ),
                        child: Text(
                          l10n.orderStatusEmptyAction,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
        onTap: null,
      );
    }

    final statusLabel = switch (order!.stage) {
      HomeOrderStage.preparing => l10n.orderStatusPreparing,
      HomeOrderStage.onTheWay => l10n.orderStatusOnTheWay,
      HomeOrderStage.delivered => l10n.orderStatusDelivered,
    };
    final pillBackground = switch (order!.stage) {
      HomeOrderStage.preparing => context.nutri.warningContainer,
      HomeOrderStage.onTheWay => context.nutri.infoContainer,
      HomeOrderStage.delivered => context.nutri.accentContainer,
    };
    final pillForeground = switch (order!.stage) {
      HomeOrderStage.preparing => context.nutri.warning,
      HomeOrderStage.onTheWay => context.nutri.info,
      HomeOrderStage.delivered => context.colors.primary,
    };
    final shortId = order!.orderNumber.length > 10
        ? order!.orderNumber.substring(order!.orderNumber.length - 10)
        : order!.orderNumber;

    return _StatusCardShell(
      icon: Icons.receipt_long_outlined,
      title: l10n.orderStatusTitle,
      onTap: () => onOpenDetails(order!),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      order!.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.colors.onSurface,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '#$shortId · ${order!.kitchenName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: context.nutri.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: statusLabel,
                background: pillBackground,
                foreground: pillForeground,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              for (var i = 0; i < HomeOrderStage.values.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: i <= order!.stage.index
                          ? pillForeground
                          : context.colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Icon(
                Icons.schedule_rounded,
                size: 14,
                color: context.nutri.muted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.orderStatusEta(
                    deliveryWindowLabel(l10n, order!.deliveryWindow),
                  ),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: context.nutri.muted,
                  ),
                ),
              ),
              Text(
                l10n.viewDetails,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: context.colors.primary,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: context.colors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.appointment,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onOpenDetails,
    required this.onBook,
  });

  final UpcomingAppointment? appointment;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onOpenDetails;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (appointment == null) {
      return _StatusCardShell(
        icon: Icons.medical_services_outlined,
        title: l10n.appointmentTitle,
        child: loading
            ? const SizedBox(
                height: 32,
                child: Center(
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              )
            : error != null
                ? _StatusErrorRow(onRetry: onRetry)
                : Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.appointmentEmptyTitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: context.nutri.muted,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: onBook,
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: const Size(0, 34),
                        ),
                        child: Text(
                          l10n.appointmentEmptyAction,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
        onTap: null,
      );
    }

    final lang = Localizations.localeOf(context).languageCode;
    final dateLabel = formatDayDate(appointment!.startsAt, lang);
    final timeLabel =
        '${appointment!.startsAt.hour.toString().padLeft(2, '0')}:'
        '${appointment!.startsAt.minute.toString().padLeft(2, '0')}';
    final modeLabel = appointment!.mode == AppointmentMode.online
        ? l10n.appointmentModeOnline
        : l10n.appointmentModeClinic;
    final statusLabel = appointment!.status == AppointmentStatus.confirmed
        ? l10n.appointmentStatusConfirmed
        : l10n.appointmentStatusPending;
    final confirmed = appointment!.status == AppointmentStatus.confirmed;

    return _StatusCardShell(
      icon: Icons.medical_services_outlined,
      title: l10n.appointmentTitle,
      onTap: onOpenDetails,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment!.doctorName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: context.colors.onSurface,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${appointment!.specialty} · $dateLabel, $timeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: context.nutri.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _StatusPill(
                label: statusLabel,
                background: confirmed
                    ? context.nutri.accentContainer
                    : context.nutri.warningContainer,
                foreground:
                    confirmed ? context.colors.primary : context.nutri.warning,
              ),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Icon(
                appointment!.mode == AppointmentMode.online
                    ? Icons.videocam_outlined
                    : Icons.local_hospital_outlined,
                size: 14,
                color: context.colors.secondary,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  modeLabel,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: context.colors.secondary,
                  ),
                ),
              ),
              Text(
                l10n.viewDetails,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: context.colors.primary,
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: context.colors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppointmentDetailsSheet extends StatelessWidget {
  const _AppointmentDetailsSheet({required this.appointment});

  final UpcomingAppointment appointment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lang = Localizations.localeOf(context).languageCode;
    final timeLabel = '${appointment.startsAt.hour.toString().padLeft(2, '0')}:'
        '${appointment.startsAt.minute.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.appointmentTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 14),
          Text(
            appointment.doctorName,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 4),
          Text(
            appointment.specialty,
            style: TextStyle(color: context.nutri.muted),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.calendar_month_outlined,
                  size: 18, color: context.colors.primary),
              const SizedBox(width: 8),
              Text(
                '${formatDayDate(appointment.startsAt, lang)}, $timeLabel',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                appointment.mode == AppointmentMode.online
                    ? Icons.videocam_outlined
                    : Icons.local_hospital_outlined,
                size: 18,
                color: context.colors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  appointment.mode == AppointmentMode.online
                      ? l10n.appointmentModeOnline
                      : l10n.appointmentModeClinic,
                ),
              ),
              _StatusPill(
                label: appointment.status == AppointmentStatus.confirmed
                    ? l10n.appointmentStatusConfirmed
                    : l10n.appointmentStatusPending,
                background: appointment.status == AppointmentStatus.confirmed
                    ? context.nutri.accentContainer
                    : context.nutri.warningContainer,
                foreground: appointment.status == AppointmentStatus.confirmed
                    ? context.colors.primary
                    : context.nutri.warning,
              ),
            ],
          ),
          if (appointment.clinicAddress != null) ...[
            const SizedBox(height: 8),
            Text(
              appointment.clinicAddress!,
              style: TextStyle(color: context.nutri.muted),
            ),
          ],
        ],
      ),
    );
  }
}

class _QuickStatsRow extends StatelessWidget {
  const _QuickStatsRow({
    required this.waterMl,
    required this.waterTargetMl,
    required this.weightKg,
    required this.streakDays,
    required this.replayKey,
  });

  final int waterMl;
  final int waterTargetMl;
  final double weightKg;
  final int streakDays;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sc = context.sc;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _QuickStatCard(
              icon: Icons.water_drop_outlined,
              label: l10n.water,
              value: context.nutrition.milliliters(waterMl),
              background: context.nutri.infoContainer,
              foreground: context.nutri.info,
              replayKey: replayKey,
            ),
          ),
          SizedBox(width: sc.gap(8)),
          Expanded(
            child: _QuickStatCard(
              icon: Icons.monitor_weight_outlined,
              label: l10n.weight,
              value: '${formatDecimalTrimmed(weightKg)} kg',
              background: context.nutri.accentContainer,
              foreground: context.colors.secondary,
              replayKey: replayKey,
            ),
          ),
          SizedBox(width: sc.gap(8)),
          Expanded(
            child: _QuickStatCard(
              icon: Icons.local_fire_department_outlined,
              label: l10n.streak,
              value: l10n.streakDays(streakDays),
              background: context.nutri.warningContainer,
              foreground: context.nutri.warning,
              replayKey: replayKey,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickStatCard extends StatelessWidget {
  const _QuickStatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.background,
    required this.foreground,
    required this.replayKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color background;
  final Color foreground;
  final int replayKey;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final sc = context.sc;
    return Container(
      padding: EdgeInsets.all(sc.gap(10)),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(sc.radius(14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: sc.s(17, min: 15, max: 20), color: foreground),
          SizedBox(height: sc.gap(5)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: OdometerNumber(
              value: value,
              replayKey: replayKey,
              duration: const Duration(milliseconds: 840),
              minSpins: 3,
              maxSpins: 3,
              style: text.labelLarge?.copyWith(
                color: context.colors.onSurface,
                fontWeight: FontWeight.w700,
                height: 1.25,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}
