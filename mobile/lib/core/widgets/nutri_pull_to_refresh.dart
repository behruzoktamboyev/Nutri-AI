import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Pull-to-refresh wrapper without Material's top circular dropdown spinner.
///
/// Pulling down smoothly shifts and fades the [heroBuilder] (e.g., calorie hero
/// numbers) or top header, giving tactile pull & loading feedback directly inside
/// the content.
class NutriPullToRefresh extends StatefulWidget {
  const NutriPullToRefresh({
    super.key,
    required this.onRefresh,
    required this.builder,
    this.triggerDistance = 76,
  });

  final Future<void> Function() onRefresh;
  final Widget Function(
    BuildContext context,
    double pullOffset,
    double heroOpacity,
    bool refreshing,
    double pullProgress,
  ) builder;
  final double triggerDistance;

  @override
  State<NutriPullToRefresh> createState() => _NutriPullToRefreshState();
}

class _NutriPullToRefreshState extends State<NutriPullToRefresh> {
  double _pull = 0;
  bool _refreshing = false;
  bool _armedHaptic = false;

  void _triggerRefresh() {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _pull = 16;
    });
    widget.onRefresh().whenComplete(() {
      if (!mounted) return;
      setState(() {
        _refreshing = false;
        _pull = 0;
        _armedHaptic = false;
      });
    });
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (_refreshing) return false;

    if (n is OverscrollNotification && n.overscroll < 0) {
      final next = (_pull + (-n.overscroll * 0.48)).clamp(0.0, 96.0);
      if (next >= widget.triggerDistance && !_armedHaptic) {
        _armedHaptic = true;
        HapticFeedback.lightImpact();
      } else if (next < widget.triggerDistance) {
        _armedHaptic = false;
      }
      if ((next - _pull).abs() > 0.5) {
        setState(() => _pull = next);
      }
    } else if (n is ScrollUpdateNotification && n.metrics.pixels < 0) {
      final next = (-n.metrics.pixels * 0.65).clamp(0.0, 96.0);
      if (next >= widget.triggerDistance && !_armedHaptic) {
        _armedHaptic = true;
        HapticFeedback.lightImpact();
      } else if (next < widget.triggerDistance) {
        _armedHaptic = false;
      }
      if ((next - _pull).abs() > 0.5) {
        setState(() => _pull = next);
      }
    } else if (n is ScrollEndNotification) {
      if (_pull >= widget.triggerDistance) {
        _triggerRefresh();
      } else if (_pull > 0) {
        setState(() {
          _pull = 0;
          _armedHaptic = false;
        });
      }
    } else if (n is ScrollUpdateNotification &&
        n.metrics.pixels > 0 &&
        _pull > 0 &&
        n.dragDetails == null) {
      setState(() {
        _pull = 0;
        _armedHaptic = false;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_pull / widget.triggerDistance).clamp(0.0, 1.0);
    final heroOpacity =
        _refreshing ? 0.58 : (1.0 - (progress * 0.52)).clamp(0.45, 1.0);
    final pullOffset = _refreshing ? 10.0 : (_pull * 0.30).clamp(0.0, 26.0);
    final pullProgress = _refreshing ? 1.0 : progress;

    return NotificationListener<ScrollNotification>(
      onNotification: _onScrollNotification,
      child: widget.builder(
        context,
        pullOffset,
        heroOpacity,
        _refreshing,
        pullProgress,
      ),
    );
  }
}

/// Applies smooth pull displacement and fade to a top hero/calorie header.
class PullFadeHeader extends StatelessWidget {
  const PullFadeHeader({
    super.key,
    required this.pullOffset,
    required this.opacity,
    required this.child,
  });

  final double pullOffset;
  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: pullOffset == 0
          ? const Duration(milliseconds: 220)
          : const Duration(milliseconds: 45),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, pullOffset, 0),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 140),
        opacity: opacity,
        child: child,
      ),
    );
  }
}
