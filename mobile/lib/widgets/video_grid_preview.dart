// ABOUTME: Keeps warned video tiles tappable and says on them what the warning is.
// ABOUTME: Preserves masonry sizing while community warnings are being checked.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/video_grid_warning_provider.dart';
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';

/// Shows a grid tile's thumbnail [child] only when [video] may be previewed,
/// and a neutral cover of the same size that names the warning otherwise.
///
/// A video that only warns about flashing lights keeps its thumbnail and gets
/// a badge: a still picture cannot flash.
///
/// Only a thumbnail without a warning can supply a fullscreen transition
/// snapshot.
class VideoGridPreview extends ConsumerWidget {
  const VideoGridPreview({
    required this.video,
    required this.child,
    this.captureThumbnail = true,
    this.topInset = 0,
    this.bottomInset = 0,
    super.key,
  });

  final VideoEvent video;
  final Widget child;
  final bool captureThumbnail;

  /// Height of the badges the tile draws along its top edge.
  final double topInset;

  /// Height of the text the tile draws over its bottom edge.
  ///
  /// A cover centers its warning above it, and a badge moves to the top.
  final double bottomInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warnings = _resolveWarnings(ref);
    Widget warned(Iterable<String> labels) => _WarnedThumbnail(
      video: video,
      labels: labels.toList(),
      topInset: topInset,
      bottomInset: bottomInset,
      child: child,
    );

    // A thumbnail that stays visible still needs the community check: other
    // people may have reported something the picture does show.
    final flashingOnly = _warnsOnlyOfFlashing(warnings);
    return CommunityWarningPreview(
      video: video,
      resolvedWarnings: flashingOnly ? const [] : warnings,
      placeholder: _CoveredThumbnail(
        video: video,
        labels: warnings,
        bottomInset: bottomInset,
      ),
      warningBuilder: (labels) => warned({...warnings, ...labels}),
      child: flashingOnly
          ? warned(warnings)
          : captureThumbnail
          ? VideoTileThumbnailBoundary(key: ValueKey(video.id), child: child)
          : child,
    );
  }

  List<String> _resolveWarnings(WidgetRef ref) {
    final known = video.warnLabels;
    if (known.isNotEmpty && !_warnsOnlyOfFlashing(known)) return known;
    // Select only this video's raw moderation-label signature (pure Map
    // lookup, safe inside `.select(...)`) so label updates for unrelated
    // videos never rebuild clean grid tiles.
    ref.watch(
      videoGridLabelSnapshotProvider.select(
        (snapshot) => moderationLabelSignatureForVideo(snapshot.service, video),
      ),
    );
    final resolved = ref.watch(videoGridWarningResolverProvider)(video);
    return {...known, ...resolved}.toList();
  }
}

bool _warnsOnlyOfFlashing(List<String> labels) =>
    labels.isNotEmpty &&
    labels.every(
      (label) => ContentLabel.fromValue(label) == ContentLabel.flashingLights,
    );

/// A tile whose video carries warning [labels].
class _WarnedThumbnail extends ConsumerWidget {
  const _WarnedThumbnail({
    required this.video,
    required this.labels,
    required this.topInset,
    required this.bottomInset,
    required this.child,
  });

  final VideoEvent video;
  final List<String> labels;
  final double topInset;
  final double bottomInset;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_warnsOnlyOfFlashing(labels)) {
      ref.watch(contentFilterVersionProvider);
      final preference = ref
          .watch(contentFilterServiceProvider)
          .getPreference(ContentLabel.flashingLights);
      // Someone who hides flashing videos did not ask to see their pictures.
      if (preference != ContentFilterPreference.hide) {
        return _BadgedThumbnail(
          label: _warningText(context, labels),
          topInset: topInset,
          atTop: bottomInset > 0,
          child: child,
        );
      }
    }
    return _CoveredThumbnail(
      video: video,
      labels: labels,
      bottomInset: bottomInset,
    );
  }
}

/// The warning's labels as one localized line, as the player lists them.
String _warningText(BuildContext context, List<String> labels) =>
    {for (final label in labels) humanizeContentLabel(context, label)}
        .join(', ');

/// A visible thumbnail with its warning in a corner.
class _BadgedThumbnail extends StatelessWidget {
  const _BadgedThumbnail({
    required this.label,
    required this.topInset,
    required this.atTop,
    required this.child,
  });

  static const double _margin = 4;

  final String label;
  final double topInset;
  final bool atTop;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      // Holds an animated thumbnail on its first frame, so it cannot flash.
      MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: true),
        child: child,
      ),
      PositionedDirectional(
        start: _margin,
        end: _margin,
        top: atTop ? topInset + _margin : null,
        bottom: atTop ? null : _margin,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _WarningBadge(label: label),
        ),
      ),
    ],
  );
}

/// Keeps its size at any text scale, like the other badges on a thumbnail.
class _WarningBadge extends StatelessWidget {
  const _WarningBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: VineTheme.scrim65,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            const DivineIcon(
              icon: DivineIconName.warning,
              size: 12,
              color: VineTheme.contentWarningAmber,
            ),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textWidthBasis: TextWidthBasis.longestLine,
                style: VineTheme.labelSmallFont(color: VineTheme.whiteText),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Stands in for a thumbnail without showing any of its media.
///
/// Blank while [labels] is empty, which is when a check has not answered yet:
/// an icon there would read as a warning.
class _CoveredThumbnail extends StatelessWidget {
  const _CoveredThumbnail({
    required this.video,
    required this.labels,
    required this.bottomInset,
  });

  final VideoEvent video;
  final List<String> labels;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: VideoThumbnailWidget.gridAspectRatio(video),
      child: ColoredBox(
        // The white labels and badges above the cover are fixed media chrome.
        color: VineTheme.neutral10,
        child: labels.isEmpty
            ? null
            : Padding(
                padding: EdgeInsets.fromLTRB(8, 8, 8, 8 + bottomInset),
                child: _CoverWarning(label: _warningText(context, labels)),
              ),
      ),
    );
  }
}

/// The player's warning icon over the reason, shrunk to fit a short tile.
class _CoverWarning extends StatelessWidget {
  const _CoverWarning({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: constraints.maxWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            const DivineIcon(
              icon: DivineIconName.warning,
              size: 28,
              color: VineTheme.contentWarningAmber,
            ),
            // Every label reaches a screen reader, also those cut off here.
            Text(
              label,
              maxLines: 3,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
            ),
          ],
        ),
      ),
    ),
  );
}
