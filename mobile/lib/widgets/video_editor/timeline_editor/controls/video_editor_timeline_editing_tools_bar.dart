import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/clip_editor/clip_editor_bloc.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_main_actions_sheet.dart';

/// Opens the editing tools sheet while nothing in the timeline is selected.
///
/// It sits in the same slot as the clip and overlay bars and overlays the
/// timeline like them, so swapping one for the other never resizes the
/// preview above. Unlike them it is only as wide as its buttons, so the
/// strips on either side stay visible and tappable.
///
/// For a 60s recording it also cuts the series into a new part at the
/// playhead, or joins the two parts beside a cut the playhead sits on.
class TimelineEditingToolsBar extends StatelessWidget {
  const TimelineEditingToolsBar({this.playheadPosition, super.key});

  /// Where the timeline's playhead is, on the editor axis. Without it the
  /// bar offers no cut.
  final ValueNotifier<Duration>? playheadPosition;

  @override
  Widget build(BuildContext context) {
    final playheadPosition = this.playheadPosition;
    return Center(
      heightFactor: 1,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          // Floats over the tracks like the toolbar chips, so it stops
          // growing where they do instead of covering a track.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: chipLabelTextScaleLimit,
            child: playheadPosition == null
                ? const _ToolsRow()
                : _SeriesToolsRow(playheadPosition: playheadPosition),
          ),
        ),
      ),
    );
  }
}

/// The tools, with a cut at [playheadPosition] when the clip editor's
/// session posts as a series.
class _SeriesToolsRow extends StatelessWidget {
  const _SeriesToolsRow({required this.playheadPosition});

  final ValueNotifier<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final postsAsSeries = context.select(
      (ClipEditorBloc b) =>
          b.state.maxOutputDuration > VideoEditorConstants.maxDuration,
    );
    return _ToolsRow(
      cutPlayheadPosition: postsAsSeries ? playheadPosition : null,
    );
  }
}

/// The Edit button, after a cut at [cutPlayheadPosition] if there is one.
class _ToolsRow extends StatelessWidget {
  const _ToolsRow({this.cutPlayheadPosition});

  final ValueNotifier<Duration>? cutPlayheadPosition;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (cutPlayheadPosition case final playheadPosition?)
          Flexible(
            child: _FloatingChip(
              child: _SeriesCutButton(playheadPosition: playheadPosition),
            ),
          ),
        Flexible(
          child: _FloatingChip(
            child: DivineButton(
              label: context.l10n.videoActionEdit,
              leadingIcon: .slidersHorizontal,
              trailingIcon: .caretUp,
              type: .quiet,
              maxLines: 2,
              onPressed: () => VideoEditorMainActionsSheet.show(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// A button floating over the timeline tracks.
class _FloatingChip extends StatelessWidget {
  const _FloatingChip({required this.child});

  final Widget child;

  static const _borderRadius = BorderRadius.all(Radius.circular(20));

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.vineColors.surfaceContainerHigh,
        borderRadius: _borderRadius,
        boxShadow: [
          BoxShadow(
            // A cast shadow, not a surface: stays dark in both modes.
            color: VineTheme.backgroundColor.withValues(alpha: 0.4),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Cuts the series into a new part at the playhead, or removes the cut the
/// playhead sits on. Disabled where a part would end up shorter than
/// [VideoEditorConstants.seriesMinPartDuration] or, for a removal, longer
/// than one post.
class _SeriesCutButton extends StatelessWidget {
  const _SeriesCutButton({required this.playheadPosition});

  final ValueNotifier<Duration> playheadPosition;

  @override
  Widget build(BuildContext context) {
    final (clips, maxOutputDuration, storedCuts) = context.select(
      (ClipEditorBloc b) => (
        b.state.clips,
        b.state.maxOutputDuration,
        b.state.seriesCuts,
      ),
    );
    final timelineMap = TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration,
    );
    final total = timelineMap.loopPoint;
    final cuts = videoSeriesCuts(total, cuts: storedCuts);

    return ValueListenableBuilder<Duration>(
      valueListenable: playheadPosition,
      builder: (context, position, _) {
        final outputPosition = timelineMap.editorToOutput(position);
        final cutIndex = videoSeriesCutIndexAt(cuts, outputPosition);
        final next = cutIndex == null
            ? videoSeriesCutsWithAdded(cuts, outputPosition, total)
            : videoSeriesCutsWithRemoved(cuts, cutIndex, total);
        return DivineButton(
          label: cutIndex == null
              ? context.l10n.videoEditorSeriesAddCut
              : context.l10n.videoEditorSeriesRemoveCut,
          leadingIcon: cutIndex == null ? .scissors : .trash,
          type: .quiet,
          maxLines: 2,
          onPressed: next == null
              ? null
              : () => context.read<ClipEditorBloc>().add(
                  ClipEditorSeriesCutsEdited(next),
                ),
        );
      },
    );
  }
}
