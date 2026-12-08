// ABOUTME: Carries how far the video playing in a feed has played to widgets
// ABOUTME: outside its page, such as a series' episode strip under the player.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/widgets.dart';

/// How far the video with [videoId] has played, from 0 to 1.
typedef PlaybackProgress = ({String videoId, double fraction});

/// Shares the progress of the video playing in a feed below it.
///
/// A [PlaybackProgressReporter] on the playing page writes to [progress];
/// widgets outside the page, which cannot reach the page's player, listen.
class PlaybackProgressScope extends InheritedWidget {
  /// Creates a [PlaybackProgressScope].
  const PlaybackProgressScope({
    required this.progress,
    required super.child,
    super.key,
  });

  /// The progress of the video playing, or null before one reports.
  final ValueNotifier<PlaybackProgress?> progress;

  /// The nearest scope's progress, or null when there is no scope.
  static ValueNotifier<PlaybackProgress?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PlaybackProgressScope>()?.progress;

  @override
  bool updateShouldNotify(PlaybackProgressScope oldWidget) =>
      progress != oldWidget.progress;
}

/// Reports how far [controller] has played [videoId] to the nearest
/// [PlaybackProgressScope] while [active]. Draws nothing, and does nothing
/// without a scope.
///
/// A feed page keeps one whether or not it plays and switches [active], so
/// the page's other children keep their places in its stack.
class PlaybackProgressReporter extends StatefulWidget {
  /// Creates a [PlaybackProgressReporter].
  const PlaybackProgressReporter({
    required this.videoId,
    required this.controller,
    this.active = true,
    super.key,
  });

  /// The video [controller] plays.
  final String videoId;

  /// The player whose position is reported.
  final DivineVideoPlayerController controller;

  /// Whether to report: only the page playing does.
  final bool active;

  @override
  State<PlaybackProgressReporter> createState() =>
      _PlaybackProgressReporterState();
}

class _PlaybackProgressReporterState extends State<PlaybackProgressReporter> {
  ValueNotifier<PlaybackProgress?>? _progress;
  StreamSubscription<DivineVideoPlayerState>? _states;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final progress = PlaybackProgressScope.maybeOf(context);
    if (progress == _progress) return;
    _progress = progress;
    _listen();
  }

  @override
  void didUpdateWidget(PlaybackProgressReporter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.videoId != widget.videoId ||
        oldWidget.active != widget.active) {
      _listen();
    }
  }

  void _listen() {
    unawaited(_states?.cancel());
    _states = null;
    if (_progress == null || !widget.active) return;
    // The first report waits for the frame to end: the listeners rebuild,
    // and this runs while the tree is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.active) _report(widget.controller.state);
    });
    _states = widget.controller.stateStream.listen(_report);
  }

  void _report(DivineVideoPlayerState state) {
    final duration = state.duration.inMicroseconds;
    final fraction = duration <= 0
        ? 0.0
        : (state.position.inMicroseconds / duration).clamp(0.0, 1.0);
    _progress?.value = (videoId: widget.videoId, fraction: fraction);
  }

  @override
  void dispose() {
    unawaited(_states?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
