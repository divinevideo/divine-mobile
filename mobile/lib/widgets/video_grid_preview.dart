// ABOUTME: Keeps warned video tiles tappable without mounting any preview media.
// ABOUTME: Preserves masonry sizing while community warnings are being checked.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/nsfw_content_filter.dart';
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';

// Share one subscription across the grid, including tiles restored before
// labels have arrived. Reading labelChanges does not initiate relay checks.
// Each change carries a new count: Riverpod drops an update equal to the
// previous value, so repeated void events would notify only once.
final StreamProvider<int> _labelChangesProvider = StreamProvider.autoDispose((
  ref,
) {
  var changes = 0;
  return ref
      .watch(moderationLabelServiceProvider)
      .labelChanges
      .map((_) => ++changes);
});

// Snapshots deliberately omit computed warnings. Apply the same decision as
// the replies page to the surviving creator, hashtag and moderation inputs.
final Provider<List<String> Function(VideoEvent)> _gridWarningsProvider =
    Provider.autoDispose((ref) {
      ref
        ..watch(_labelChangesProvider)
        ..watch(contentFilterVersionProvider)
        ..watch(adultContentVerificationVersionProvider);
      final viewer = ref.watch(
        nostrSessionProvider.select((session) => session.signedInPubkey),
      );
      return createNsfwReviewLabels(
        ref.watch(contentFilterServiceProvider),
        moderationLabelService: ref.watch(moderationLabelServiceProvider),
        viewerPubkey: () => viewer,
      );
    });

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
  Widget build(BuildContext context, WidgetRef ref) => CommunityWarningPreview(
    video: video,
    resolvedWarnings: video.warnLabels.isNotEmpty
        ? video.warnLabels
        : ref.watch(_gridWarningsProvider)(video),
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

class _CoveredThumbnail extends StatelessWidget {
  const _CoveredThumbnail({required this.video, this.labels = const []});

  final List<String> labels;
  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: VideoThumbnailWidget.gridAspectRatio(video),
      child: ColoredBox(
        color: context.vineColors.surfaceContainer,
        child: Center(
          child: Semantics(
            label: labels.isEmpty
                ? null
                : labels
                      .map((label) => humanizeContentLabel(context, label))
                      .join(', '),
            child: DivineIcon(
              icon: DivineIconName.eyeSlash,
              color: context.vineColors.secondaryText,
            ),
          ),
        ),
      ),
    );
  }
}
