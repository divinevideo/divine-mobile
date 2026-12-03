// ABOUTME: Thin three-segment budget bar with a label, shown in the top bar
// ABOUTME: Shared by capture-mode recording progress and the stop-motion budget

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Thin three-segment budget bar with a label.
///
/// Segments are laid out by flex, so their unit is the caller's: milliseconds
/// for capture mode's recording progress, captured stills for stop-motion's
/// shot budget. [overflow] renders whatever ran past the limit, which makes
/// [filled] appear to shrink back once the budget is blown.
///
/// Sizes to its content and stretches to whatever width the caller gives it,
/// so it works both full-width in place of the top bar's button row and
/// squeezed into that row's center slot. Callers own the insets.
class VideoRecorderProgressBar extends StatelessWidget {
  const VideoRecorderProgressBar({
    required this.filled,
    required this.remaining,
    required this.overflow,
    required this.label,
    this.labelAbove = false,
    this.labelSpacing = 14,
    super.key,
  });

  /// Consumed part of the budget, capped at the limit.
  final int filled;

  /// Part of the budget still available.
  final int remaining;

  /// Amount consumed beyond the limit.
  final int overflow;

  /// Text rendered next to the bar.
  final String label;

  /// Whether [label] sits above the bar instead of below it.
  final bool labelAbove;

  /// Gap between the bar and its label.
  ///
  /// A caller that needs the bar itself (rather than the whole group) on a
  /// given center line has to mirror this gap on the bar's other side.
  final double labelSpacing;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Column(
        mainAxisSize: .min,
        spacing: labelSpacing,
        children: [
          if (labelAbove) VideoRecorderProgressBarLabel(label),
          Container(
            height: 4,
            decoration: BoxDecoration(
              borderRadius: .circular(2),
              color: VineTheme.onSurfaceDisabled,
            ),
            clipBehavior: .antiAlias,
            child: Row(
              children: [
                if (filled > 0)
                  Flexible(
                    flex: filled,
                    child: Container(color: VineTheme.primary),
                  ),
                if (remaining > 0)
                  Flexible(
                    flex: remaining,
                    child: Container(color: VineTheme.onSurfaceDisabled),
                  ),
                if (overflow > 0)
                  Flexible(
                    flex: overflow,
                    child: Container(color: VineTheme.primaryContainer),
                  ),
              ],
            ),
          ),
          if (!labelAbove) VideoRecorderProgressBarLabel(label),
        ],
      ),
    );
  }
}

/// The label of a [VideoRecorderProgressBar], kept to one line.
///
/// Shrinks to fit when the label is wider than the bar: a second line would
/// push the bar off the line of the top-bar buttons around it, and a word
/// split across lines is hard to read. Public so a caller mirroring the label
/// as a spacer measures the same text.
class VideoRecorderProgressBarLabel extends StatelessWidget {
  const VideoRecorderProgressBarLabel(this.label, {super.key});

  /// Text shown next to the bar.
  final String label;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        label,
        maxLines: 1,
        style: VineTheme.titleSmallFont(color: VineTheme.whiteText),
      ),
    );
  }
}

/// A 60s recording's budget bar: one short bar per part the post is cut
/// into, so the creator sees where each episode starts while filming.
///
/// Each part fills in turn as [recorded] grows; the last part is shorter
/// when [limit] is not a whole number of [partLength]s. Laid out like
/// [VideoRecorderProgressBar], with [label] below the parts.
class VideoRecorderPartsProgressBar extends StatelessWidget {
  const VideoRecorderPartsProgressBar({
    required this.recorded,
    required this.limit,
    required this.partLength,
    required this.label,
    super.key,
  });

  /// How much has been filmed, the take in progress included.
  final Duration recorded;

  /// The most the recording may run.
  final Duration limit;

  /// How long each part of the post plays.
  final Duration partLength;

  /// Text rendered below the parts.
  final String label;

  /// Gap between two parts.
  static const double partGap = 3;

  @override
  Widget build(BuildContext context) {
    final partMs = partLength.inMilliseconds;
    final limitMs = limit.inMilliseconds;
    final recordedMs = recorded.inMilliseconds;
    return RepaintBoundary(
      child: Column(
        mainAxisSize: .min,
        spacing: 14,
        children: [
          Row(
            spacing: partGap,
            children: [
              for (var startMs = 0; startMs < limitMs; startMs += partMs)
                Flexible(
                  flex: (limitMs - startMs).clamp(0, partMs),
                  child: _PartBar(
                    fill:
                        ((recordedMs - startMs) /
                                (limitMs - startMs).clamp(1, partMs))
                            .clamp(0.0, 1.0),
                  ),
                ),
            ],
          ),
          VideoRecorderProgressBarLabel(label),
        ],
      ),
    );
  }
}

class _PartBar extends StatelessWidget {
  const _PartBar({required this.fill});

  /// How much of the part is filmed, from 0 to 1.
  final double fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      decoration: BoxDecoration(
        borderRadius: .circular(2),
        color: VineTheme.onSurfaceDisabled,
      ),
      clipBehavior: .antiAlias,
      alignment: AlignmentDirectional.centerStart,
      child: FractionallySizedBox(
        widthFactor: fill,
        heightFactor: 1,
        child: const ColoredBox(color: VineTheme.primary),
      ),
    );
  }
}
