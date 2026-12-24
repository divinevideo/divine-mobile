// ABOUTME: Playback row of the captions editor: play, one timeline with every
// ABOUTME: caption on it, and the time under the playhead.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_track.dart';

/// [time] in seconds to the tenth, such as "3.4 s".
String formatCaptionTime(AppLocalizations l10n, Duration time) =>
    l10n.videoEditorEffectSeconds(
      NumberFormat('0.0', l10n.localeName).format(time.inMilliseconds / 1000),
    );

/// Plays the video and moves through it, over all [cues] on one timeline.
class CaptionsPlaybackBar extends StatelessWidget {
  /// Creates the bar.
  const CaptionsPlaybackBar({
    required this.cues,
    required this.playhead,
    required this.totalDuration,
    required this.onSeek,
    required this.onTogglePlayback,
    this.openCueId,
    this.trailing,
    super.key,
  });

  /// The captions shown on the timeline.
  final List<CaptionCue> cues;

  /// The caption open to be edited, which the timeline marks.
  final String? openCueId;

  /// Where the editor is in the video.
  final ValueListenable<Duration> playhead;

  /// The length of the timeline.
  final Duration totalDuration;

  /// Moves the playhead.
  final ValueChanged<Duration> onSeek;

  /// Plays or pauses the video.
  final VoidCallback onTogglePlayback;

  /// Takes the place of the time.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        _PlayPauseButton(onPressed: onTogglePlayback),
        Expanded(
          child: _CaptionsTimeline(
            cues: cues,
            openCueId: openCueId,
            playhead: playhead,
            totalDuration: totalDuration,
            onSeek: onSeek,
          ),
        ),
        trailing ?? _PlayheadTime(playhead: playhead),
      ],
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPlaying = context.select(
      (VideoEditorMainBloc bloc) => bloc.state.isPlaying,
    );
    return DivineIconButton(
      icon: isPlaying ? .pauseFill : .playFill,
      iconSwapTransition: DivineIconSwap.popTransition,
      semanticLabel: isPlaying
          ? l10n.videoEditorPauseSemanticLabel
          : l10n.videoEditorPlaySemanticLabel,
      size: .small,
      type: .secondary,
      onPressed: onPressed,
    );
  }
}

class _PlayheadTime extends StatelessWidget {
  const _PlayheadTime({required this.playhead});

  final ValueListenable<Duration> playhead;

  @override
  Widget build(BuildContext context) {
    final style = VineTheme.labelLargeFont(
      color: context.vineColors.secondaryText,
    ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    return ExcludeSemantics(
      child: ValueListenableBuilder<Duration>(
        valueListenable: playhead,
        builder: (context, time, _) =>
            Text(formatCaptionTime(context.l10n, time), style: style),
      ),
    );
  }
}

/// The video from start to end with a block for each caption and the
/// playhead. Tapping or dragging moves the playhead.
class _CaptionsTimeline extends StatelessWidget {
  const _CaptionsTimeline({
    required this.cues,
    required this.openCueId,
    required this.playhead,
    required this.totalDuration,
    required this.onSeek,
  });

  final List<CaptionCue> cues;
  final String? openCueId;
  final ValueListenable<Duration> playhead;
  final Duration totalDuration;
  final ValueChanged<Duration> onSeek;

  static const double _height = 48;
  static const _semanticStep = Duration(milliseconds: 500);

  Duration _clamped(Duration time) {
    if (time.isNegative) return Duration.zero;
    return time > totalDuration ? totalDuration : time;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final l10n = context.l10n;
    final direction = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void seekTo(Offset position) {
          final share = (position.dx / width).clamp(0.0, 1.0);
          onSeek(totalDuration * (direction == .rtl ? 1 - share : share));
        }

        return ValueListenableBuilder<Duration>(
          valueListenable: playhead,
          builder: (context, time, child) => Semantics(
            slider: true,
            label: l10n.videoEditorCaptionsTimelineSemanticLabel,
            value: formatCaptionTime(l10n, time),
            increasedValue: formatCaptionTime(
              l10n,
              _clamped(time + _semanticStep),
            ),
            decreasedValue: formatCaptionTime(
              l10n,
              _clamped(time - _semanticStep),
            ),
            onIncrease: () => onSeek(_clamped(time + _semanticStep)),
            onDecrease: () => onSeek(_clamped(time - _semanticStep)),
            child: child,
          ),
          child: GestureDetector(
            behavior: .opaque,
            excludeFromSemantics: true,
            // Only a drag, which alone takes the touch at once: beside a tap it
            // would wait for the finger to have moved a way.
            onHorizontalDragDown: (details) => seekTo(details.localPosition),
            onHorizontalDragUpdate: (details) => seekTo(details.localPosition),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size(width, _height),
                painter: _CaptionsTimelinePainter(
                  cues: cues,
                  openCueId: openCueId,
                  playhead: playhead,
                  totalDuration: totalDuration,
                  direction: direction,
                  trackColor: colors.outlineMuted,
                  cueColor: colors.onSurfaceMuted.withValues(alpha: 0.5),
                  onScreenColor: colors.onSurfaceVariant,
                  openColor: colors.accentPositive,
                  playheadColor: colors.primaryText,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CaptionsTimelinePainter extends CustomPainter {
  _CaptionsTimelinePainter({
    required this.cues,
    required this.openCueId,
    required this.playhead,
    required this.totalDuration,
    required this.direction,
    required this.trackColor,
    required this.cueColor,
    required this.onScreenColor,
    required this.openColor,
    required this.playheadColor,
  }) : super(repaint: playhead);

  final List<CaptionCue> cues;
  final String? openCueId;
  final ValueListenable<Duration> playhead;
  final Duration totalDuration;
  final TextDirection direction;
  final Color trackColor;
  final Color cueColor;
  final Color onScreenColor;
  final Color openColor;
  final Color playheadColor;

  static const double _cueHeight = 16;
  static const double _trackHeight = 4;
  static const double _playheadWidth = 3;
  static const double _playheadHeight = 28;

  /// Taken off each caption's end, so two that touch still read as two.
  static const double _gap = 2;

  @override
  void paint(Canvas canvas, Size size) {
    final totalUs = totalDuration.inMicroseconds;
    if (totalUs <= 0) return;
    final middle = size.height / 2;
    final time = playhead.value;

    double positionOf(Duration at) {
      final share = (at.inMicroseconds / totalUs).clamp(0.0, 1.0);
      return (direction == TextDirection.rtl ? 1 - share : share) * size.width;
    }

    void bar(double from, double to, double height, Color color) =>
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(from, middle - height / 2, to, middle + height / 2),
            const Radius.circular(4),
          ),
          Paint()..color = color,
        );

    bar(0, size.width, _trackHeight, trackColor);
    for (final cue in cues) {
      final start = positionOf(cue.start);
      final end = positionOf(cue.end);
      final left = math.min(start, end);
      final right = math.max(start, end);
      bar(
        left,
        math.max(left + _gap, right - _gap),
        _cueHeight,
        cue.id == openCueId
            ? openColor
            : cue.isShownAt(time)
            ? onScreenColor
            : cueColor,
      );
    }
    final playheadCenter = positionOf(time).clamp(
      _playheadWidth / 2,
      math.max(_playheadWidth / 2, size.width - _playheadWidth / 2),
    );
    bar(
      playheadCenter - _playheadWidth / 2,
      playheadCenter + _playheadWidth / 2,
      _playheadHeight,
      playheadColor,
    );
  }

  @override
  bool shouldRepaint(_CaptionsTimelinePainter oldDelegate) =>
      !listEquals(oldDelegate.cues, cues) ||
      oldDelegate.openCueId != openCueId ||
      oldDelegate.playhead != playhead ||
      oldDelegate.totalDuration != totalDuration ||
      oldDelegate.direction != direction ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.cueColor != cueColor ||
      oldDelegate.onScreenColor != onScreenColor ||
      oldDelegate.openColor != openColor ||
      oldDelegate.playheadColor != playheadColor;
}
