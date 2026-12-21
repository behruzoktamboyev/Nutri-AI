import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import 'nutri_zoom_flood_overlay.dart';

/// SharedPreferences flag written only after the first-launch intro completes,
/// is skipped, or fails/times out.
const String kIntroSeenPrefKey = 'nutri_has_seen_intro_v1';

/// Full-screen, edge-to-edge first-launch reveal with a silent H.264 video.
class IntroLaunchScreen extends StatefulWidget {
  const IntroLaunchScreen({
    super.key,
    this.replayOnly = false,
    this.nextScreenBuilder,
  });

  final bool replayOnly;
  final WidgetBuilder? nextScreenBuilder;

  @override
  State<IntroLaunchScreen> createState() => _IntroLaunchScreenState();
}

class _IntroLaunchScreenState extends State<IntroLaunchScreen>
    with WidgetsBindingObserver {
  static const Color _background = Color(0xFF000000);

  VideoPlayerController? _controller;
  Timer? _skipTimer;
  bool _videoReady = false;
  bool _showSkip = false;
  bool _finished = false;
  bool _brightnessCaptured = false;
  Brightness _appBrightness = Brightness.light;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterIntroSystemUi();
    _skipTimer = Timer(const Duration(milliseconds: 650), () {
      if (mounted && !_finished) {
        setState(() => _showSkip = true);
      }
    });
    final controller = VideoPlayerController.asset(
      'assets/video/intro_launch.mp4',
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    _controller = controller;
    unawaited(_startPlayback(controller));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_brightnessCaptured) {
      _appBrightness = Theme.of(context).brightness;
      _brightnessCaptured = true;
    }
  }

  Future<void> _startPlayback(VideoPlayerController controller) async {
    try {
      await controller.initialize().timeout(const Duration(seconds: 4));
      if (!mounted || _finished) return;
      await controller.setVolume(0.0);
      await controller.setLooping(false);
      controller.addListener(_onVideoTick);
      await controller.play();
      if (mounted && !_finished) {
        setState(() => _videoReady = true);
      }
    } catch (_) {
      if (!_finished) {
        await _finish();
      }
    }
  }

  void _onVideoTick() {
    final controller = _controller;
    if (controller == null || _finished) return;
    final value = controller.value;
    if (value.hasError) {
      unawaited(_finish());
      return;
    }
    if (!value.isInitialized || value.duration <= Duration.zero) return;
    final reachedEnd = value.isCompleted ||
        (!value.isPlaying &&
            value.position >=
                value.duration - const Duration(milliseconds: 150)) ||
        value.position >= value.duration - const Duration(milliseconds: 80);
    if (reachedEnd) {
      unawaited(_finish());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || _finished || !controller.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (controller.value.isPlaying) {
        unawaited(controller.pause());
      }
    } else if (state == AppLifecycleState.resumed) {
      if (!controller.value.isPlaying) {
        unawaited(controller.play());
      }
    }
  }

  void _enterIntroSystemUi() {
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

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    _skipTimer?.cancel();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoTick);
      if (controller.value.isInitialized) {
        await controller.pause();
      }
    }
    if (!widget.replayOnly) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(kIntroSeenPrefKey, true);
      } catch (_) {
        // Never block entering the app if persistence fails.
      }
    }
    if (mounted) {
      _appBrightness = Theme.of(context).brightness;
    }
    _restoreSystemUi();
    if (!mounted) return;
    if (widget.replayOnly) {
      Navigator.of(context).pop();
      return;
    }
    final builder = widget.nextScreenBuilder;
    if (builder == null) return;
    final nextScreen = builder(context);
    if (!widget.replayOnly &&
        kNutriZoomTrigger == NutriZoomTrigger.everyColdStartAndAfterIntro) {
      await Navigator.of(context).pushReplacement<void, void>(
        PageRouteBuilder<void>(
          opaque: true,
          transitionDuration: Duration.zero,
          reverseTransitionDuration: Duration.zero,
          pageBuilder: (context, animation, secondaryAnimation) =>
              NutriZoomFloodOverlay(
            playOnMount: true,
            skipEntryFade: true,
            child: nextScreen,
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).pushReplacement<void, void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (context, animation, secondaryAnimation) =>
            nextScreen,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return ColoredBox(
            color: _background,
            child: FadeTransition(opacity: curved, child: child),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _skipTimer?.cancel();
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onVideoTick);
      unawaited(controller.dispose());
    }
    _restoreSystemUi();
    super.dispose();
  }

  Widget _buildVideoLayer(VideoPlayerController controller) {
    final size = controller.value.size;
    final videoWidth = size.width > 0 ? size.width : 1080.0;
    final videoHeight = size.height > 0 ? size.height : 1920.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenAspect = constraints.maxWidth / constraints.maxHeight;
        final videoAspect = videoWidth / videoHeight;
        final letterboxedSides = screenAspect > videoAspect + 0.001;
        return Center(
          child: FittedBox(
            fit: BoxFit.contain,
            alignment: Alignment.center,
            child: SizedBox(
              width: videoWidth,
              height: videoHeight,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  VideoPlayer(controller),
                  IgnorePointer(
                    child: _EdgeFeather(showSides: letterboxedSides),
                  ),
                ],
              ),
            ),
          ),
        );
      },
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
        child: IgnorePointer(
          ignoring: !_showSkip,
          child: AnimatedOpacity(
            opacity: _showSkip ? 1 : 0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: Material(
              color: const Color(0xA608120D),
              shape: const StadiumBorder(
                side: BorderSide(color: Color(0x476CE5A9), width: 1),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  unawaited(_finish());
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final initialized =
        controller != null && controller.value.isInitialized;
    return PopScope(
      canPop: widget.replayOnly,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && !widget.replayOnly) {
          unawaited(_finish());
        }
      },
      child: Scaffold(
        backgroundColor: _background,
        extendBody: true,
        extendBodyBehindAppBar: true,
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: _background),
            AnimatedOpacity(
              opacity: _videoReady ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: initialized
                  ? _buildVideoLayer(controller)
                  : const SizedBox.shrink(),
            ),
            _buildSkipButton(),
          ],
        ),
      ),
    );
  }
}

/// Softly dissolves video-edge ambient glow into the exact black canvas.
class _EdgeFeather extends StatelessWidget {
  const _EdgeFeather({required this.showSides});

  final bool showSides;
  static const Color _bg = Color(0xFF000000);
  static const Color _clear = Color(0x00000000);

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: 0.08,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [_bg, _clear],
                ),
              ),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: 0.08,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [_bg, _clear],
                ),
              ),
            ),
          ),
        ),
        if (showSides) ...const [
          Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: 0.04,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [_bg, _clear],
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.04,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerRight,
                    end: Alignment.centerLeft,
                    colors: [_bg, _clear],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
