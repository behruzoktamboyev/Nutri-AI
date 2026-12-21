import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

/// SharedPreferences flag written only once first-launch playback reaches its
/// reveal phase, is skipped, or fails/times out.
const String kIntroSeenPrefKey = 'nutri_has_seen_intro_v1';

const String kFirstLaunchVideoAsset = 'assets/video/intro_first_launch.mp4';
const String kColdStartVideoAsset = 'assets/video/intro_cold_start.mp4';

const Color kIntroBgColor = Color(0xFF000000);
// Exact sampled color of the encoded Manim hero-flood (yuv420p output of #5DB389).
const Color kIntroHeroFloodColor = Color(0xFF5BB186);

/// Manim flood timestamps embedded in the combined first-launch video
/// (Manim segment starts at 24.20s in Video 1).
const double kFirstLaunchFloodEdgeStartSec = 27.183;
const double kFirstLaunchFloodFullSec = 27.324;

/// Unified two-video launch overlay: the live app is mounted underneath from
/// frame 0, while the matching MP4 plays full-screen and dissolves directly off
/// its solid flood color onto the live app.
class IntroVideoOverlay extends StatefulWidget {
  const IntroVideoOverlay({
    super.key,
    required this.child,
    this.isFirstLaunch = false,
    this.replayOnly = false,
    this.onCompleted,
  });

  final Widget child;
  final bool isFirstLaunch;
  final bool replayOnly;
  final VoidCallback? onCompleted;

  @override
  State<IntroVideoOverlay> createState() => _IntroVideoOverlayState();
}

class _IntroVideoOverlayState extends State<IntroVideoOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  VideoPlayerController? _controller;
  late final AnimationController _revealController;
  final ValueNotifier<Color> _bgColor = ValueNotifier<Color>(kIntroBgColor);

  Timer? _skipTimer;
  bool _videoReady = false;
  bool _showSkip = false;
  bool _revealStarted = false;
  bool _finishHandled = false;
  bool _done = false;
  bool _brightnessCaptured = false;
  Brightness _appBrightness = Brightness.light;
  late final bool _isFirstLaunchVideo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isFirstLaunchVideo = widget.isFirstLaunch || widget.replayOnly;
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _enterOverlaySystemUi();
    _skipTimer = Timer(
      Duration(milliseconds: _isFirstLaunchVideo ? 650 : 500),
      () {
        if (mounted && !_revealStarted) {
          setState(() => _showSkip = true);
        }
      },
    );
    final asset = _isFirstLaunchVideo
        ? kFirstLaunchVideoAsset
        : kColdStartVideoAsset;
    final controller = VideoPlayerController.asset(
      asset,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    unawaited(_startPlayback(controller));
  }

  Future<void> _startPlayback(VideoPlayerController controller) async {
    try {
      await controller.initialize().timeout(const Duration(seconds: 4));
      if (!mounted || _revealStarted) return;
      await controller.setVolume(0.0);
      await controller.setLooping(false);
      controller.addListener(_onVideoTick);
      await controller.play();
      if (mounted && !_revealStarted) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      if (!_revealStarted) {
        _startReveal();
      }
    }
  }

  void _updateFirstLaunchBg(Duration position) {
    if (!_isFirstLaunchVideo) return;
    final seconds = position.inMilliseconds / 1000.0;
    Color next;
    if (seconds <= kFirstLaunchFloodEdgeStartSec) {
      next = kIntroBgColor;
    } else if (seconds >= kFirstLaunchFloodFullSec) {
      next = kIntroHeroFloodColor;
    } else {
      final p = (seconds - kFirstLaunchFloodEdgeStartSec) /
          (kFirstLaunchFloodFullSec - kFirstLaunchFloodEdgeStartSec);
      final eased = Curves.easeInOutCubic.transform(p.clamp(0.0, 1.0));
      next = Color.lerp(kIntroBgColor, kIntroHeroFloodColor, eased)!;
    }
    if (_bgColor.value != next) {
      _bgColor.value = next;
    }
  }

  void _onVideoTick() {
    final controller = _controller;
    if (controller == null || _revealStarted) return;
    final value = controller.value;
    if (value.hasError) {
      _startReveal();
      return;
    }
    _updateFirstLaunchBg(value.position);
    if (!value.isInitialized || value.duration <= Duration.zero) return;
    final revealAt = value.duration - const Duration(milliseconds: 220);
    if (value.isCompleted ||
        (!value.isPlaying && value.position >= revealAt) ||
        value.position >= revealAt) {
      _startReveal();
    }
  }

  void _startReveal() {
    if (_revealStarted) return;
    _revealStarted = true;
    _skipTimer?.cancel();
    if (!mounted) return;
    if (widget.isFirstLaunch && !widget.replayOnly) {
      unawaited(_markSeen());
    }
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoTick);
      if (controller.value.isInitialized) {
        unawaited(controller.pause());
      }
    }
    setState(() {});
    _revealController.forward(from: 0).whenComplete(_finishReveal);
  }

  Future<void> _markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(kIntroSeenPrefKey, true);
    } catch (_) {
      // Never block entering the app if persistence fails.
    }
  }

  Future<void> _finishReveal() async {
    if (_finishHandled) return;
    _finishHandled = true;
    final controller = _controller;
    _controller = null;
    if (controller != null) {
      controller.removeListener(_onVideoTick);
      unawaited(controller.dispose());
    }
    _restoreSystemUi();
    if (!mounted) return;
    if (widget.replayOnly) {
      final nav = Navigator.of(context);
      if (nav.canPop()) {
        nav.pop();
      }
      return;
    }
    setState(() => _done = true);
    widget.onCompleted?.call();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_brightnessCaptured) {
      _appBrightness = Theme.of(context).brightness;
      _brightnessCaptured = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null ||
        _revealStarted ||
        !controller.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (controller.value.isPlaying) unawaited(controller.pause());
    } else if (state == AppLifecycleState.resumed) {
      if (!controller.value.isPlaying) unawaited(controller.play());
    }
  }

  void _enterOverlaySystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ));
  }

  void _restoreSystemUi() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    final dark = _appBrightness == Brightness.dark;
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          dark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ));
  }

  Widget _buildVideoOverlay() {
    final controller = _controller;
    final ready =
        _videoReady && controller != null && controller.value.isInitialized;
    if (!ready) {
      if (_isFirstLaunchVideo) {
        return SizedBox.expand(
          child: ValueListenableBuilder<Color>(
            valueListenable: _bgColor,
            builder: (context, bg, _) => ColoredBox(color: bg),
          ),
        );
      }
      return const SizedBox.expand(
        child: ColoredBox(color: kIntroBgColor),
      );
    }
    final size = controller.value.size;
    final videoWidth = size.width > 0 ? size.width : 1080.0;
    final videoHeight = size.height > 0 ? size.height : 1920.0;
    final video = SizedBox(
      width: videoWidth,
      height: videoHeight,
      child: VideoPlayer(controller),
    );
    if (!_isFirstLaunchVideo) {
      // Cold-start Manim logo/text stays inside safe centre 62%; cover fills
      // every physical pixel including behind status/navigation bars.
      return SizedBox.expand(
        child: ColoredBox(
          color: kIntroBgColor,
          child: ClipRect(
            child: FittedBox(
              fit: BoxFit.cover,
              alignment: Alignment.center,
              child: video,
            ),
          ),
        ),
      );
    }
    // First launch: contain preserves dish cards/chat; background shifts to the
    // exact hero flood color during the Manim flood so 20:9 margins merge.
    return SizedBox.expand(
      child: ValueListenableBuilder<Color>(
        valueListenable: _bgColor,
        builder: (context, bg, _) => ColoredBox(
          color: bg,
          child: Center(
            child: FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.center,
              child: video,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSkipButton() {
    return Positioned(
      top: 0,
      right: 0,
      child: SafeArea(
        top: true,
        right: true,
        left: false,
        bottom: false,
        minimum: const EdgeInsets.only(top: 12, right: 16),
        child: Material(
          color: const Color(0xA608120D),
          shape: const StadiumBorder(
            side: BorderSide(color: Color(0x476CE5A9), width: 1),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              _startReveal();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "O'tkazib yuborish",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.1,
                        color: Color(0xE6F1F7F3),
                        height: 1.2,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: Color(0xB3F1F7F3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _skipTimer?.cancel();
    _revealController.dispose();
    _bgColor.dispose();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoTick);
      unawaited(controller.dispose());
    }
    _restoreSystemUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !_revealStarted) {
          _startReveal();
        }
      },
      child: AnimatedBuilder(
        animation: _revealController,
        child: widget.child,
        builder: (context, child) {
          final reveal =
              Curves.easeOutCubic.transform(_revealController.value);
          final overlayOpacity = 1.0 - reveal;
          final childScale = 1.03 - 0.03 * reveal;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (!widget.replayOnly)
                Transform.scale(scale: childScale, child: child)
              else
                child!,
              if (overlayOpacity > 0.001)
                Opacity(opacity: overlayOpacity, child: _buildVideoOverlay()),
              if (!_revealStarted && _showSkip) _buildSkipButton(),
            ],
          );
        },
      ),
    );
  }
}
