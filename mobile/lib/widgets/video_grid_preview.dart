// ABOUTME: Keeps warned video tiles tappable without mounting any preview media.
// ABOUTME: Preserves masonry sizing while community warnings are being checked.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/providers/video_grid_warning_provider.dart';
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';

/// Shows a grid tile's thumbnail [child] only when [video] may be previewed,
/// and a neutral cover of the same size otherwise.
///
/// Only an uncovered thumbnail can supply a fullscreen transition snapshot.
class VideoGridPreview extends ConsumerWidget {
  const VideoGridPreview({
    required this.video,
    required this.child,
    this.captureThumbnail = true,
    super.key,
  });

  final VideoEvent video;
  final Widget child;
  final bool captureThumbnail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<String> resolvedWarnings;
    if (video.warnLabels.isNotEmpty) {
      resolvedWarnings = video.warnLabels;
    } else {
      // Select only this video's raw moderation-label signature (pure Map
      // lookup, safe inside `.select(...)`) so label updates for unrelated
      // videos never rebuild clean grid tiles.
      ref.watch(
        videoGridLabelSnapshotProvider.select(
          (snapshot) =>
              moderationLabelSignatureForVideo(snapshot.service, video),
        ),
      );
      resolvedWarnings = ref.watch(videoGridWarningResolverProvider)(video);
    }
    return CommunityWarningPreview(
      video: video,
      resolvedWarnings: resolvedWarnings,
      placeholder: _CoveredThumbnail(video: video),
      warningBuilder: (warnings) => _CoveredThumbnail(
        video: video,
        labels: contentWarningOverlayLabels(
          contentWarningLabels: video.contentWarningLabels,
          warnLabels: warnings,
        ),
      ),
      child: captureThumbnail
          ? VideoTileThumbnailBoundary(key: ValueKey(video.id), child: child)
          : child,
    );
  }
}

class _CoveredThumbnail extends StatelessWidget {
  const _CoveredThumbnail({required this.video, this.labels = const []});

  final List<String> labels;
  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: VideoThumbnailWidget.gridAspectRatio(video),
      child: ColoredBox(
        // The white labels and badges above the cover are fixed media chrome.
        color: VineTheme.neutral10,
        child: Center(
          child: Semantics(
            label: labels.isEmpty
                ? null
                : labels
                      .map((label) => humanizeContentLabel(context, label))
                      .join(', '),
            child: const DivineIcon(
              icon: DivineIconName.eyeSlash,
              color: VineTheme.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}
