import 'dart:async';

import 'package:clock/clock.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/desktop_stage/desktop_stage_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/center_playback_control.dart';
import 'package:openvine/widgets/video_feed_item/feed_playback_toggles_pill.dart';

class PausedVideoOverlay extends StatefulWidget {
  const PausedVideoOverlay({
    required this.controller,
    this.isVisible = true,
    this.allowAutoAdvanceWithReducedMotion = false,
    super.key,
  });

  final DivineVideoPlayerController controller;
  final bool isVisible;

  /// See [FeedPlaybackTogglesPill.allowAutoAdvanceWithReducedMotion].
  final bool allowAutoAdvanceWithReducedMotion;

  @override
  State<PausedVideoOverlay> createState() => _PausedVideoOverlayState();
}

class _PausedVideoOverlayState extends State<PausedVideoOverlay>
    with SingleTickerProviderStateMixin {
  StreamSubscription<DivineVideoPlayerState>? _subscription;

  /// Latching flag: set once this player emits a [PlaybackStatus.playing]
  /// state while [PausedVideoOverlay.isVisible] is true.  Reset when
  /// [DivineVideoPlayerState.isFirstFrameRendered] becomes false (new
  /// clips loaded), so a swipe to a fresh video never inherits the
  /// latch from the previous playback session.
  bool _hasStartedPlaying = false;

  /// Promoted after [_stablePauseDelay] when a Mac-hosted player remains in a
  /// ready/paused/completed state without a rendered first frame (e.g. after
  /// refocusing a video that never started). Using the same debounce prevents
  /// the Play button from flashing during normal foreground autoplay.
  bool _stableExplicitAwait = false;

  /// Previous paused state used to detect paused -> playing transitions.
  bool _previouslyPaused = false;

  /// Pause edge timestamp used to filter short loop-restart blips.
  DateTime? _pausedAt;

  /// Whether the transient unpause pause-icon is currently visible.
  bool _showUnpauseFeedback = false;

  /// Pending promotion of a stable visible-paused state to "started".
  /// Used to suppress the brief paused-frame flash that can be emitted
  /// during a swipe to the next video.
  Timer? _stablePauseTimer;

  late final AnimationController _unpauseFeedbackController;
  late final Animation<double> _unpauseFeedbackOpacity;

  static const _unpauseFadeStartDelay = Duration(milliseconds: 50);
  static const _unpauseHideDelay = Duration(milliseconds: 550);
  static const _minPauseForFeedback = Duration(milliseconds: 150);
  static const _stablePauseDelay = Duration(milliseconds: 300);

  @override
  void initState() {
    super.initState();
    _unpauseFeedbackController =
        AnimationController(vsync: this, duration: _unpauseHideDelay)
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              setState(() {
                _showUnpauseFeedback = false;
              });
            }
          });
    _unpauseFeedbackOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _unpauseFeedbackController,
        curve: Interval(
          _unpauseFadeStartDelay.inMilliseconds /
              _unpauseHideDelay.inMilliseconds,
          1,
        ),
      ),
    );
    _subscribe();
    final current = widget.controller.state;
    if (widget.isVisible &&
        (current.isPaused || _isExplicitAwaitingState(current))) {
      _onState(current);
    }
  }

  bool _isExplicitAwaitingState(DivineVideoPlayerState state) =>
      widget.controller.requiresExplicitPlayback &&
      widget.controller.isInitialized &&
      (state.status == PlaybackStatus.ready ||
          state.isPaused ||
          state.status == PlaybackStatus.completed);

  @override
  void didUpdateWidget(covariant PausedVideoOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      unawaited(_subscription?.cancel());
      _cancelUnpauseFeedbackTimers();
      _stablePauseTimer?.cancel();
      _stablePauseTimer = null;
      _hasStartedPlaying = false;
      _stableExplicitAwait = false;
      _previouslyPaused = false;
      _pausedAt = null;
      _showUnpauseFeedback = false;
      _unpauseFeedbackController.stop();
      _unpauseFeedbackController.value = 0;
      _subscribe();
      final current = widget.controller.state;
      if (widget.isVisible &&
          (current.isPaused || _isExplicitAwaitingState(current))) {
        _onState(current);
      }
      return;
    }
    // Reset the latch on visibility transitions so the overlay doesn't
    // flash when swiping back to an already-loaded video that is briefly
    // paused before playback resumes.
    if (oldWidget.isVisible != widget.isVisible) {
      _stablePauseTimer?.cancel();
      _stablePauseTimer = null;
      if (_hasStartedPlaying || _stableExplicitAwait) {
        setState(() {
          _hasStartedPlaying = false;
          _stableExplicitAwait = false;
        });
      }
      // A retained pause may still be in effect when the feed returns.
      // Reuse the stable-pause debounce even if the native state stays quiet.
      final current = widget.controller.state;
      if (widget.isVisible &&
          (current.isPaused || _isExplicitAwaitingState(current))) {
        _onState(current);
      }
    }
  }

  void _subscribe() {
    _subscription = widget.controller.stateStream.listen(_onState);
  }

  void _onState(DivineVideoPlayerState state) {
    if (!mounted) return;

    final isPaused = state.isPaused;
    final isExplicitAwaiting = _isExplicitAwaitingState(state);
    final wasPaused = _previouslyPaused;
    _previouslyPaused = isPaused;

    if (!state.isFirstFrameRendered) {
      // New video loading — reset so the latch must be re-earned.
      if (_hasStartedPlaying ||
          _showUnpauseFeedback ||
          (_stableExplicitAwait && !isExplicitAwaiting)) {
        _cancelUnpauseFeedbackTimers();
        setState(() {
          _hasStartedPlaying = false;
          _showUnpauseFeedback = false;
          if (!isExplicitAwaiting) _stableExplicitAwait = false;
        });
      }
      _pausedAt = null;
      if (isExplicitAwaiting && widget.isVisible && !_stableExplicitAwait) {
        _stablePauseTimer ??= Timer(_stablePauseDelay, () {
          _stablePauseTimer = null;
          if (!mounted) return;
          final current = widget.controller.state;
          if (!widget.isVisible || !_isExplicitAwaitingState(current)) return;
          setState(() => _stableExplicitAwait = true);
        });
      } else if (!isExplicitAwaiting) {
        _stablePauseTimer?.cancel();
        _stablePauseTimer = null;
      }
      return;
    }

    if (state.status == PlaybackStatus.playing && widget.isVisible) {
      _stablePauseTimer?.cancel();
      _stablePauseTimer = null;
      if (_stableExplicitAwait) {
        setState(() => _stableExplicitAwait = false);
      }
      if (!_hasStartedPlaying) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _hasStartedPlaying = true;
        });
      }
    }

    // Suppress the brief paused-frame flash emitted when a new video
    // becomes visible: only promote a
    // visible-paused state to "showable" after it has been stable for
    // [_stablePauseDelay]. A real user-paused video sits in this state
    // long enough to be promoted; a swipe transition resolves to
    // playing before the timer fires.
    if ((isPaused || isExplicitAwaiting) &&
        widget.isVisible &&
        !_hasStartedPlaying) {
      _stablePauseTimer ??= Timer(_stablePauseDelay, () {
        _stablePauseTimer = null;
        if (!mounted) return;
        final current = widget.controller.state;
        if (!widget.isVisible) return;
        if (current.isPaused && current.isFirstFrameRendered) {
          setState(() => _hasStartedPlaying = true);
        } else if (_isExplicitAwaitingState(current)) {
          setState(() => _stableExplicitAwait = true);
        }
      });
    } else if (!isPaused && !isExplicitAwaiting) {
      _stablePauseTimer?.cancel();
      _stablePauseTimer = null;
      if (_stableExplicitAwait) {
        setState(() => _stableExplicitAwait = false);
      }
    }

    if (isPaused && !wasPaused) {
      _pausedAt = clock.now();
      return;
    }

    if (!isPaused && wasPaused && _hasStartedPlaying && widget.isVisible) {
      final pauseDuration = _pausedAt != null
          ? clock.now().difference(_pausedAt!)
          : Duration.zero;
      _pausedAt = null;
      if (pauseDuration >= _minPauseForFeedback) {
        _triggerUnpauseFeedback();
      }
    }
  }

  void _triggerUnpauseFeedback() {
    _cancelUnpauseFeedbackTimers();
    setState(() {
      _showUnpauseFeedback = true;
    });
    _unpauseFeedbackController
      ..stop()
      ..value = 0
      ..forward();
  }

  void _cancelUnpauseFeedbackTimers() {
    _unpauseFeedbackController.stop();
    _unpauseFeedbackController.value = 0;
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    _cancelUnpauseFeedbackTimers();
    _stablePauseTimer?.cancel();
    _stablePauseTimer = null;
    _unpauseFeedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<
      ({
        PlaybackStatus status,
        bool isBuffering,
        bool isFirstFrameRendered,
        bool isPaused,
        bool isPlaying,
      })
    >(
      stream: widget.controller.stateStream
          .map(
            (s) => (
              status: s.status,
              isBuffering: s.isBuffering,
              isPaused: s.isPaused,
              isPlaying: s.isPlaying,
              isFirstFrameRendered: s.isFirstFrameRendered,
            ),
          )
          .distinct(),
      builder: (context, snapshot) {
        final status = snapshot.data?.status ?? widget.controller.state.status;
        final isBuffering =
            snapshot.data?.isBuffering ?? widget.controller.state.isBuffering;
        final isFirstFrameRendered =
            snapshot.data?.isFirstFrameRendered ??
            widget.controller.state.isFirstFrameRendered;
        final isPaused =
            snapshot.data?.isPaused ?? widget.controller.state.isPaused;
        final isPlaying =
            snapshot.data?.isPlaying ?? widget.controller.state.isPlaying;

        final awaitsManualPlay =
            _stableExplicitAwait &&
            widget.controller.requiresExplicitPlayback &&
            widget.controller.isInitialized &&
            (status == PlaybackStatus.ready ||
                isPaused ||
                status == PlaybackStatus.completed);
        final shouldShow =
            widget.isVisible &&
            !isBuffering &&
            (awaitsManualPlay ||
                (_hasStartedPlaying && isPaused && isFirstFrameRendered));
        final shouldShowUnpauseFeedback =
            widget.isVisible &&
            _showUnpauseFeedback &&
            isPlaying &&
            !shouldShow;

        final Widget child;
        if (shouldShow) {
          child = Center(
            key: const ValueKey('paused-playback-controls'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // On the desktop stage the toggles are in the bar over it.
                if (context.read<DesktopStageCubit?>() == null) ...[
                  FeedPlaybackTogglesPill(
                    allowAutoAdvanceWithReducedMotion:
                        widget.allowAutoAdvanceWithReducedMotion,
                  ),
                  const SizedBox(height: 16),
                ],
                IgnorePointer(
                  child: CenterPlaybackControl(
                    state: CenterPlaybackControlState.play,
                    semanticsLabel: context.l10n.videoPlayerPlayVideo,
                  ),
                ),
              ],
            ),
          );
        } else if (shouldShowUnpauseFeedback) {
          child = IgnorePointer(
            child: FadeTransition(
              opacity: _unpauseFeedbackOpacity,
              child: const CenterPlaybackControl(
                state: CenterPlaybackControlState.pause,
              ),
            ),
          );
        } else {
          child = const SizedBox.shrink();
        }

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.92, end: 1).animate(animation),
                child: child,
              ),
            );
          },
          child: child,
        );
      },
    );
  }
}
