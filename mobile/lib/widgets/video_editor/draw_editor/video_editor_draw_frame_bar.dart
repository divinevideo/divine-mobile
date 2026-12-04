// ABOUTME: The frame bar of the draw editor while it draws an animation frame
// ABOUTME: by frame: the frame drawn on, between previous and next.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/l10n/l10n.dart';

/// Shows which frame of the video the creator draws on, and moves on or
/// back by one frame while the animation is drawn frame by frame.
///
/// Counts the frames of the timeline; the frame sync moves the playhead to
/// the frame.
///
/// Shows nothing while frame-by-frame drawing is off.
class VideoEditorDrawFrameBar extends StatelessWidget {
  const VideoEditorDrawFrameBar({super.key});

  @override
  Widget build(BuildContext context) {
    final (frameMode, frameIndex) = context.select(
      (VideoEditorDrawBloc b) => (b.state.frameMode, b.state.frameIndex),
    );
    final videoDuration = context.select(
      (ClipEditorBloc b) => b.state.totalDuration,
    );
    if (!frameMode) return const SizedBox.shrink();

    final l10n = context.l10n;
    final count = drawVideoFrameCount(videoDuration);
    // Frame numbers are positions, not amounts: nothing inflects with them.
    final numberFormat = NumberFormat.decimalPattern(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final current = numberFormat.format(frameIndex.clamp(0, count - 1) + 1);
    final total = numberFormat.format(count);
    bool canStep({required bool forward}) =>
        drawFrameStep(
          index: frameIndex,
          videoDuration: videoDuration,
          forward: forward,
        ) !=
        null;
    void step({required bool forward}) =>
        context.read<VideoEditorDrawBloc>().add(
          VideoEditorDrawFrameStepped(
            forward: forward,
            videoDuration: videoDuration,
          ),
        );

    return DecoratedBox(
      // Over the video frame, so the scrim is fixed rather than themed.
      decoration: const ShapeDecoration(
        color: VineTheme.scrim56,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          DivineIconButton(
            icon: .caretLeft,
            semanticLabel: l10n.videoEditorDrawPreviousFrameSemanticLabel,
            size: .small,
            type: .ghostOverMedia,
            onPressed: canStep(forward: false)
                ? () => step(forward: false)
                : null,
          ),
          Flexible(
            child: Semantics(
              label: l10n.videoEditorDrawFrameIndicatorSemanticLabel(
                current,
                total,
              ),
              liveRegion: true,
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 88),
                // Shrinks rather than pushing the next arrow out of a narrow
                // preview at a large text size.
                child: FittedBox(
                  fit: .scaleDown,
                  child: Text(
                    l10n.videoEditorDrawFrameIndicator(current, total),
                    textAlign: .center,
                    maxLines: 1,
                    style: VineTheme.labelLargeFont(color: VineTheme.whiteText),
                  ),
                ),
              ),
            ),
          ),
          DivineIconButton(
            icon: .caretRight,
            semanticLabel: l10n.videoEditorDrawNextFrameSemanticLabel,
            size: .small,
            type: .ghostOverMedia,
            onPressed: canStep(forward: true)
                ? () => step(forward: true)
                : null,
          ),
        ],
      ),
    );
  }
}
