import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/stop_motion/stop_motion_frame_ops.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/utils/volume_boost_color.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/video_editor_volume_mute_toggle.dart';
import 'package:time_formatter/time_formatter.dart';

class VideoEditorTimelineHeader extends StatelessWidget {
  const VideoEditorTimelineHeader({
    required this.playheadPosition,
    required this.volumePreviewNotifier,
    super.key,
  });

  /// Notifier driven by the scroll offset of the timeline.
  final ValueNotifier<Duration> playheadPosition;
  final ValueNotifier<double?> volumePreviewNotifier;

  static const _padding = EdgeInsets.symmetric(horizontal: 16);
  static const _spacing = 8.0;

  /// The width of a small [DivineIconButton] before the text size scales it.
  static const _buttonExtent = 48.0;

  @override
  Widget build(BuildContext context) {
    final isVolumeEditMode = context.select(
      (VideoEditorMainBloc b) => b.state.isVolumeEditMode,
    );
    // The editor timeline draws clips at full length, but an overlap
    // transition (every type but the dips) blends two clips so the rendered
    // output is shorter. The time shows the output length — and the playhead
    // mapped onto it — so the header reflects the final video, not the
    // editing space. The timeline layout itself stays on the editor axis.
    final clips = context.select((ClipEditorBloc b) => b.state.clips);
    final maxOutputDuration = context.select(
      (ClipEditorBloc b) => b.state.maxOutputDuration,
    );
    final timelineMap = TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration,
    );

    return Padding(
      padding: _padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final buttonWidth = DivineIcon.scaleSize(context, _buttonExtent);
          final widthBetweenButtons =
              constraints.maxWidth - 4 * buttonWidth - 4 * _spacing;
          // Its own node, so a screen reader does not read it as part of
          // the timeline's controls.
          final text = Semantics(
            container: true,
            child: isVolumeEditMode
                ? _VolumeTextDisplay(
                    volumePreviewNotifier: volumePreviewNotifier,
                  )
                : _TimeDisplay(
                    playheadPosition: playheadPosition,
                    timelineMap: timelineMap,
                  ),
          );

          // Judged by the time in either mode, so entering volume mode never
          // moves the timeline below.
          if (_TimeDisplay.widthOf(context, timelineMap) <=
              widthBetweenButtons) {
            return Row(
              spacing: _spacing,
              children: [
                const _PlayPauseButton(),
                const _VolumeButton(),
                Expanded(child: Center(child: text)),
                const _UndoButton(),
                const _RedoButton(),
              ],
            );
          }
          // At a large text size the text takes its own line below the
          // buttons, which keep their place at the edges.
          return Column(
            mainAxisSize: MainAxisSize.min,
            spacing: _spacing,
            children: [
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    spacing: _spacing,
                    children: [_PlayPauseButton(), _VolumeButton()],
                  ),
                  Row(
                    spacing: _spacing,
                    children: [_UndoButton(), _RedoButton()],
                  ),
                ],
              ),
              text,
            ],
          );
        },
      ),
    );
  }
}

class _PlayPauseButton extends StatelessWidget {
  const _PlayPauseButton();

  @override
  Widget build(BuildContext context) {
    final isPlaying = context.select(
      (VideoEditorMainBloc b) => b.state.isPlaying,
    );
    // After a failed load Play loads the clips again, so it must stay tappable.
    final canUsePlayer = context.select(
      (VideoEditorMainBloc b) =>
          b.state.isPlayerReady || b.state.hasPlayerLoadFailed,
    );
    // A frames-only stop-motion composition has no mp4, so the canvas never
    // creates a native player and `isPlayerReady` stays false forever. Its
    // playback runs off the canvas's own ticker, which the toggle handler
    // branches to before any readiness check — so the button must not wait on
    // a player that will never exist.
    final isStopMotion = context.select(
      (ClipEditorBloc b) => isStopMotionComposition(b.state.clips),
    );
    final canTogglePlayback = canUsePlayer || isStopMotion;

    return DivineIconButton(
      icon: isPlaying ? .pauseFill : .playFill,
      iconSwapTransition: DivineIconSwap.popTransition,
      size: .small,
      type: .ghost,
      semanticLabel: isPlaying
          ? context.l10n.videoEditorPauseSemanticLabel
          : context.l10n.videoEditorPlaySemanticLabel,
      onPressed: canTogglePlayback
          ? () => context.read<VideoEditorMainBloc>().add(
              const VideoEditorPlaybackToggleRequested(),
            )
          : null,
    );
  }
}

class _VolumeTextDisplay extends StatelessWidget {
  const _VolumeTextDisplay({required this.volumePreviewNotifier});

  final ValueNotifier<double?> volumePreviewNotifier;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double?>(
      valueListenable: volumePreviewNotifier,
      builder: (context, preview, _) {
        if (preview != null) {
          // One line that shrinks to fit, so the value stays whole.
          return FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              context.l10n.videoEditorTimelineVolumePreview(
                (preview * 100).round(),
              ),
              maxLines: 1,
              style: VineTheme.labelLargeFont(
                color: volumeBoostColor(preview) ?? VineTheme.accentYellow,
              ),
            ),
          );
        }
        return Text(
          context.l10n.videoEditorTimelineSlideToAdjust,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.onSurfaceMuted,
          ),
        );
      },
    );
  }
}

class _VolumeButton extends StatelessWidget {
  const _VolumeButton();

  @override
  Widget build(BuildContext context) {
    final isVolumeEditMode = context.select(
      (VideoEditorMainBloc b) => b.state.isVolumeEditMode,
    );
    final hasModifiedClipVolume = context.select(
      (ClipEditorBloc b) => b.state.clips.any((c) => c.volume != 1.0),
    );
    final hasModifiedAudioVolume = context.select(
      (TimelineOverlayBloc b) => b.state.audioTracks
          .where((t) => !t.isClipAnchoredOriginalSound)
          .any((t) => t.volume != 1.0),
    );
    final hasModifiedVolume = hasModifiedClipVolume || hasModifiedAudioVolume;

    return DivineIconButton(
      icon: .speakerHigh,
      size: .small,
      type: isVolumeEditMode ? .primary : .ghost,
      foregroundColor: isVolumeEditMode
          ? VineTheme.accentYellowBackground
          : (hasModifiedVolume ? VineTheme.accentYellow : null),
      backgroundColor: isVolumeEditMode ? VineTheme.accentYellow : null,
      semanticLabel: context.l10n.videoEditorVolumeSemanticLabel,
      semanticLongPressHint: context.l10n.videoEditorVolumeLongPressHint,
      onPressed: () => context.read<VideoEditorMainBloc>().add(
        const VideoEditorVolumeEditModeToggled(),
      ),
      onLongPress: () => toggleAllTimelineVolumeMuted(context),
    );
  }
}

class _TimeDisplay extends StatelessWidget {
  const _TimeDisplay({
    required this.playheadPosition,
    required this.timelineMap,
  });

  final ValueNotifier<Duration> playheadPosition;

  /// Maps the playhead onto the rendered output.
  final TransitionTimelineMap timelineMap;

  static TextStyle _styleOf(BuildContext context) => VineTheme.labelLargeFont(
    color: context.vineColors.primaryText,
  ).copyWith(fontFeatures: [const FontFeature.tabularFigures()]);

  /// The width the time takes on one line at the current text size.
  ///
  /// Measured with the output length on both sides of the slash: the
  /// position never has more digits.
  static double widthOf(
    BuildContext context,
    TransitionTimelineMap timelineMap,
  ) {
    var style = _styleOf(context);
    // Bold Text widens every glyph, as [Text] applies it.
    if (MediaQuery.boldTextOf(context)) {
      style = style.copyWith(fontWeight: FontWeight.bold);
    }
    final total = TimeFormatter.formatCompactDuration(
      timelineMap.outputDuration,
    );
    final text = '$total / $total';
    final direction = Directionality.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    final last = _lastMeasure;
    if (last != null &&
        last.text == text &&
        last.style == style &&
        last.direction == direction &&
        last.scaler == scaler) {
      return last.width;
    }
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    _lastMeasure = (
      text: text,
      style: style,
      direction: direction,
      scaler: scaler,
      width: width,
    );
    return width;
  }

  /// The last [widthOf] result. The header rebuilds on every clip change
  /// while a trim handle is dragged, and the text it measures rarely changes.
  static ({
    String text,
    TextStyle style,
    TextDirection direction,
    TextScaler scaler,
    double width,
  })?
  _lastMeasure;

  @override
  Widget build(BuildContext context) {
    final timeStyle = _styleOf(context);
    final outputDuration = timelineMap.outputDuration;

    return ValueListenableBuilder<Duration>(
      valueListenable: playheadPosition,
      builder: (context, position, _) {
        final outputPosition = timelineMap.editorToOutput(position);
        final isOver =
            outputPosition.inMilliseconds >
            timelineMap.maxOutputDuration.inMilliseconds;
        final positionText = TextSpan(
          text: TimeFormatter.formatCompactDuration(outputPosition),
          style: isOver
              ? timeStyle.copyWith(color: VineTheme.warning)
              : timeStyle,
        );
        // Shrinks rather than wrapping a time, should even a whole line be
        // too narrow for it.
        return FittedBox(
          fit: BoxFit.scaleDown,
          child: Text.rich(
            TextSpan(
              children: [
                positionText,
                TextSpan(text: ' / ', style: timeStyle),
                TextSpan(
                  text: TimeFormatter.formatCompactDuration(outputDuration),
                  style: timeStyle,
                ),
              ],
            ),
            maxLines: 1,
          ),
        );
      },
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton();

  @override
  Widget build(BuildContext context) {
    final canUndo = context.select((VideoEditorMainBloc b) => b.state.canUndo);

    return DivineIconButton(
      icon: .arrowUUpLeft,
      size: .small,
      type: .ghost,
      semanticLabel: context.l10n.videoEditorUndoSemanticLabel,
      onPressed: canUndo ? () => _performUndo(context) : null,
    );
  }

  void _performUndo(BuildContext context) {
    VideoEditorScope.of(context).editor?.undoAction();
  }
}

class _RedoButton extends StatelessWidget {
  const _RedoButton();

  @override
  Widget build(BuildContext context) {
    final canRedo = context.select((VideoEditorMainBloc b) => b.state.canRedo);

    return DivineIconButton(
      icon: .arrowUUpRight,
      size: .small,
      type: .ghost,
      semanticLabel: context.l10n.videoEditorRedoSemanticLabel,
      onPressed: canRedo ? () => _performRedo(context) : null,
    );
  }

  void _performRedo(BuildContext context) {
    VideoEditorScope.of(context).editor?.redoAction();
  }
}
