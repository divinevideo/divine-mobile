// ABOUTME: Full-screen view of a tips-sheet tutorial on its card's native
// ABOUTME: player, flying the video in from the card and back out on close.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Shows a tutorial full screen on the player its card already runs.
///
/// The video flies from [originRect], where the card shows it, to the middle
/// of the screen, and back when closed. A tap pauses and resumes it. The
/// tips sheet is a popup route, which a [Hero] cannot fly from, so the page
/// animates the flight itself.
class CameraTipsFullscreenPlayer extends StatefulWidget {
  /// Builds the page; [open] is how the app shows it.
  @visibleForTesting
  const CameraTipsFullscreenPlayer({
    required this.controller,
    required this.originRect,
    required this.aspectRatio,
    required this.animation,
    super.key,
  });

  final DivineVideoPlayerController controller;

  /// Where the card shows the video, in global coordinates.
  final Rect originRect;

  /// The video's width over height.
  final double aspectRatio;

  /// The route's transition, which drives the flight.
  final Animation<double> animation;

  static const _flightDuration = Duration(milliseconds: 320);

  /// Opens [controller]'s video full screen above the tips sheet, and
  /// returns once it has closed and flown back to [originRect].
  ///
  /// [onLanded] runs in the frame the video lands back on [originRect], the
  /// one the page leaves the screen in, so the card can show its own copy
  /// again without a frame that shows neither. The returned future
  /// completes a frame later.
  static Future<void> open(
    BuildContext context, {
    required DivineVideoPlayerController controller,
    required Rect originRect,
    required double aspectRatio,
    required VoidCallback onLanded,
  }) async {
    final duration = _flightDuration.autoReduceMotion(context);
    final route = PageRouteBuilder<void>(
      opaque: false,
      transitionDuration: duration,
      reverseTransitionDuration: duration,
      pageBuilder: (context, animation, _) => CameraTipsFullscreenPlayer(
        controller: controller,
        originRect: originRect,
        aspectRatio: aspectRatio,
        animation: animation,
      ),
    );
    final popped = Navigator.of(context, rootNavigator: true).push(route);
    final flight = route.animation!;
    void handleStatus(AnimationStatus status) {
      if (!status.isDismissed) return;
      flight.removeStatusListener(handleStatus);
      onLanded();
    }

    flight.addStatusListener(handleStatus);
    // The push completes as the route pops, before the flight back.
    await popped;
    await route.completed;
  }

  @override
  State<CameraTipsFullscreenPlayer> createState() =>
      _CameraTipsFullscreenPlayerState();
}

class _CameraTipsFullscreenPlayerState
    extends State<CameraTipsFullscreenPlayer> {
  late final CurvedAnimation _flight = CurvedAnimation(
    parent: widget.animation,
    curve: Curves.easeInOutCubic,
  );
  StreamSubscription<DivineVideoPlayerState>? _stateSubscription;
  late bool _isPlaying = widget.controller.state.isPlaying;

  @override
  void initState() {
    super.initState();
    _stateSubscription = widget.controller.stateStream.listen((state) {
      if (mounted && state.isPlaying != _isPlaying) {
        setState(() => _isPlaying = state.isPlaying);
      }
    });
  }

  @override
  void dispose() {
    runDetached(
      _stateSubscription?.cancel() ?? Future<void>.value(),
      'stop following full-screen tutorial playback',
      logName: 'CameraTipsFullscreenPlayer',
      category: LogCategory.video,
    );
    _flight.dispose();
    super.dispose();
  }

  void _togglePlayback() {
    final controller = widget.controller;
    if (!_isPlaying &&
        !playbackEligibleForLifecycleState(
          WidgetsBinding.instance.lifecycleState,
        )) {
      return;
    }
    runDetached(
      _isPlaying ? controller.pause() : controller.play(),
      _isPlaying ? 'pause full-screen tutorial' : 'resume full-screen tutorial',
      logName: 'CameraTipsFullscreenPlayer',
      category: LogCategory.video,
    );
    setState(() => _isPlaying = !_isPlaying);
  }

  /// The largest rect of the video's shape centered on [screen].
  Rect _fittedRect(Size screen) {
    final width = math.min(screen.width, screen.height * widget.aspectRatio);
    return Rect.fromCenter(
      center: screen.center(Offset.zero),
      width: width,
      height: width / widget.aspectRatio,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final target = _fittedRect(MediaQuery.sizeOf(context));
    final topInset = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _flight,
          builder: (context, _) {
            final progress = _flight.value;
            return Stack(
              children: [
                Positioned.fill(
                  child: ColoredBox(
                    color: VineTheme.backgroundColor.withValues(
                      alpha: widget.animation.value,
                    ),
                  ),
                ),
                Positioned.fromRect(
                  rect: Rect.lerp(widget.originRect, target, progress)!,
                  child: ClipRRect(
                    borderRadius: .circular(lerpDouble(16, 0, progress)!),
                    child: DivineVideoPlayer(controller: widget.controller),
                  ),
                ),
                Positioned.fill(
                  child: Semantics(
                    button: true,
                    label: _isPlaying
                        ? l10n.cameraTipsPauseVideoLabel
                        : l10n.cameraTipsPlayVideoLabel,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _togglePlayback,
                    ),
                  ),
                ),
                if (!_isPlaying) const CameraTipsPausedIndicator(iconSize: 32),
                Positioned(
                  top: topInset + 8,
                  right: 8,
                  child: Opacity(
                    opacity: const Interval(
                      0.6,
                      1,
                    ).transform(widget.animation.value),
                    child: DivineIconButton(
                      icon: .x,
                      semanticLabel: l10n.cameraTipsExitFullscreenLabel,
                      type: .ghostOverMedia,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A play symbol in the middle of a paused tutorial.
class CameraTipsPausedIndicator extends StatelessWidget {
  const CameraTipsPausedIndicator({required this.iconSize, super.key});

  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Center(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: VineTheme.scrim50,
            shape: BoxShape.circle,
          ),
          child: Padding(
            padding: .all(iconSize / 2),
            child: DivineIcon(
              icon: DivineIconName.playFill,
              color: VineTheme.whiteText,
              size: iconSize,
            ),
          ),
        ),
      ),
    );
  }
}
