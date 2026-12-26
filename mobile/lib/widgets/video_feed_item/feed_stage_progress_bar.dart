// ABOUTME: The line along the bottom of the video on the desktop stage that
// ABOUTME: shows how far its loop has played

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';

/// Shows how far [controller] is through its loop.
///
/// The player reports its position a few times a second, which on a
/// six-second loop would move the line in visible steps. So between two
/// reports it keeps moving at the video's pace, unless the viewer asked for
/// reduced motion.
///
/// Only shows progress: hidden from screen readers, and it takes no input.
class FeedStageProgressBar extends StatefulWidget {
  const FeedStageProgressBar({required this.controller, super.key});

  static const double height = 3;

  /// How long the player is expected to take until it next reports.
  static const Duration reportInterval = Duration(milliseconds: 200);

  final DivineVideoPlayerController controller;

  @override
  State<FeedStageProgressBar> createState() => _FeedStageProgressBarState();
}

class _FeedStageProgressBarState extends State<FeedStageProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fraction;
  StreamSubscription<DivineVideoPlayerState>? _states;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fraction = AnimationController(
      vsync: this,
      value: _fractionOf(widget.controller.state),
    );
    _listen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
  }

  @override
  void didUpdateWidget(FeedStageProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    _fraction.value = _fractionOf(widget.controller.state);
    _listen();
  }

  @override
  void dispose() {
    unawaited(_states?.cancel());
    _fraction.dispose();
    super.dispose();
  }

  static double _fractionOf(
    DivineVideoPlayerState state, {
    Duration ahead = Duration.zero,
  }) {
    final duration = state.duration.inMicroseconds;
    if (duration <= 0) return 0;
    final position = state.position + ahead * state.playbackSpeed;
    return (position.inMicroseconds / duration).clamp(0.0, 1.0);
  }

  void _listen() {
    unawaited(_states?.cancel());
    _states = widget.controller.stateStream.listen(_follow);
  }

  void _follow(DivineVideoPlayerState state) {
    final now = _fractionOf(state);
    if (_reduceMotion || !state.status.isPlaying) {
      _fraction.value = now;
      return;
    }
    // Behind where the line already is by more than one report can explain:
    // the loop started over, so the line does too instead of running back.
    final next = _fractionOf(state, ahead: FeedStageProgressBar.reportInterval);
    if (now < _fraction.value - (next - now) - _startedOverMargin) {
      _fraction.value = now;
    }
    unawaited(
      _fraction
          .animateTo(
            next < _fraction.value ? _fraction.value : next,
            duration: FeedStageProgressBar.reportInterval,
          )
          .orCancel
          .catchError((Object _) {
            // Canceled by the next report or by the video leaving.
          }),
    );
  }

  /// How far back a report may fall without meaning the loop started over.
  static const double _startedOverMargin = 0.1;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: const Size.fromHeight(FeedStageProgressBar.height),
          painter: _ProgressPainter(
            fraction: _fraction,
            textDirection: Directionality.of(context),
          ),
        ),
      ),
    ),
  );
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter({required this.fraction, required this.textDirection})
    : super(repaint: fraction);

  final Animation<double> fraction;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final played = size.width * fraction.value;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = VineTheme.whiteText)
      ..drawRect(
        Rect.fromLTWH(
          textDirection == TextDirection.rtl ? size.width - played : 0,
          0,
          played,
          size.height,
        ),
        Paint()..color = VineTheme.vineGreen,
      );
  }

  @override
  bool shouldRepaint(_ProgressPainter oldDelegate) =>
      fraction != oldDelegate.fraction ||
      textDirection != oldDelegate.textDirection;
}
