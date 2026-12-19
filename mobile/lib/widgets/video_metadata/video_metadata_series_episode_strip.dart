import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';

/// The episodes a 60s recording posts as, shown like the episode strip under
/// the series player, above the form that edits the open one's title,
/// caption and cover.
///
/// Each thumbnail shows its episode's cover and the open one is outlined; a
/// line under the strip names the open episode and where it sits in the
/// recording. Until the render's frames are read, a later episode shows a
/// plain surface with its number.
class VideoMetadataSeriesEpisodeStrip extends ConsumerWidget {
  /// Creates the strip for [plan], the episodes the recording posts as.
  const VideoMetadataSeriesEpisodeStrip({required this.plan, super.key});

  /// Where each episode sits in the rendered video, in order.
  final VideoSeriesPartPlan plan;

  /// Space before the first thumbnail's picture and the line under the
  /// strip, as in the series player's strip.
  static const double sidePadding = 16;

  /// Space between two thumbnails' touch targets, which puts the pictures
  /// 8 apart as in the series player's strip.
  static const double gap = 4;

  /// Space between the thumbnails and the line under them.
  static const double lineGap = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final activeIndex = context.select(
      (VideoSeriesPartsCubit cubit) => cubit.state.activeIndex,
    );
    final openIndex = plan.openIndex(activeIndex);
    final open = plan.windows[openIndex - plan.firstIndex];
    final numbers = NumberFormat.decimalPattern(l10n.localeName);
    final count = numbers.format(plan.count);
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      spacing: lineGap,
      children: [
        SizedBox(
          height: DivineEpisodeThumb.thumbnailHeight,
          child: ListView.separated(
            scrollDirection: .horizontal,
            // The touch target is wider than the picture, so the pictures
            // line up with the line under them.
            padding: const .symmetric(
              horizontal:
                  sidePadding -
                  (DivineEpisodeThumb.minTouchWidth -
                          DivineEpisodeThumb.thumbnailWidth) /
                      2,
            ),
            itemCount: plan.windows.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, offset) {
              final index = plan.firstIndex + offset;
              return index == 0
                  ? _FirstEpisodeThumb(
                      episode: numbers.format(1),
                      count: count,
                      isOpen: openIndex == 0,
                    )
                  : _LaterEpisodeThumb(
                      index: index,
                      episode: numbers.format(index + 1),
                      count: count,
                      isOpen: index == openIndex,
                    );
            },
          ),
        ),
        Padding(
          padding: const .symmetric(horizontal: sidePadding),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: l10n.videoMetadataSeriesEpisodeLabel(
                    numbers.format(openIndex + 1),
                    count,
                  ),
                  style: VineTheme.labelLargeFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
                TextSpan(
                  text:
                      ' · ${_minutesSeconds(open.start)}–'
                      '${_minutesSeconds(open.end)}',
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Formats [duration] as minutes and seconds, such as "0:06" or "1:00".
String _minutesSeconds(Duration duration) =>
    '${duration.inMinutes}:${(duration.inSeconds % 60).toString().padLeft(2, '0')}';

/// Decodes covers near their drawn size at 3x.
const _coverCacheHeight = 234;

/// The first episode, whose cover is the video's own thumbnail.
class _FirstEpisodeThumb extends ConsumerWidget {
  const _FirstEpisodeThumb({
    required this.episode,
    required this.count,
    required this.isOpen,
  });

  final String episode;
  final String count;
  final bool isOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final renderedPath = ref.watch(
      videoEditorProvider.select(
        (state) => state.finalRenderedClip?.thumbnailPath,
      ),
    );
    final recordedPath = ref.watch(
      clipManagerProvider.select(
        (state) => state.clips.firstOrNull?.thumbnailPath,
      ),
    );
    final path = renderedPath ?? recordedPath;
    return _EpisodeThumb(
      index: 0,
      episode: episode,
      count: count,
      isOpen: isOpen,
      cover: path == null
          ? null
          : ClipThumbnailImage(
              path: path,
              fit: .cover,
              cacheHeight: _coverCacheHeight,
              gaplessPlayback: true,
              excludeFromSemantics: true,
              placeholder: const SizedBox.shrink(),
            ),
    );
  }
}

/// An episode after the first, whose cover is the frame the cover preview
/// read from the render; it has none until that frame is read.
class _LaterEpisodeThumb extends StatelessWidget {
  const _LaterEpisodeThumb({
    required this.index,
    required this.episode,
    required this.count,
    required this.isOpen,
  });

  final int index;
  final String episode;
  final String count;
  final bool isOpen;

  @override
  Widget build(BuildContext context) {
    final bytes = context.select(
      (VideoSeriesPartsCubit cubit) => cubit.state.covers[index]?.bytes,
    );
    return _EpisodeThumb(
      index: index,
      episode: episode,
      count: count,
      isOpen: isOpen,
      cover: bytes == null
          ? null
          : Image.memory(
              bytes,
              fit: .cover,
              cacheHeight: _coverCacheHeight,
              gaplessPlayback: true,
              excludeFromSemantics: true,
            ),
    );
  }
}

/// One episode's thumbnail; without a [cover] it is the plain surface with
/// the episode's number.
class _EpisodeThumb extends StatelessWidget {
  const _EpisodeThumb({
    required this.index,
    required this.episode,
    required this.count,
    required this.isOpen,
    required this.cover,
  });

  final int index;
  final String episode;
  final String count;
  final bool isOpen;
  final Widget? cover;

  @override
  Widget build(BuildContext context) {
    return DivineEpisodeThumb(
      episodeLabel: episode,
      status: isOpen
          ? DivineEpisodeThumbStatus.current
          : DivineEpisodeThumbStatus.unwatched,
      showsProgress: false,
      semanticLabel: context.l10n.videoMetadataSeriesEpisodeLabel(
        episode,
        count,
      ),
      thumbnail: cover,
      onTap: isOpen
          ? null
          : () => context.read<VideoSeriesPartsCubit>().selectPart(index),
    );
  }
}

/// The parts a 60s recording posts as, or none when it posts as a single
/// video.
///
/// While the video renders, the parts come from the length the clips will
/// render to, so the creator can already write every part's title and
/// caption. Once it is rendered, they come from the render itself.
VideoSeriesPartPlan videoSeriesPartPlanOf(WidgetRef ref) {
  final postsAsSeries = ref.watch(
    clipManagerProvider.select((state) => state.postsAsSeries),
  );
  if (!postsAsSeries) return const VideoSeriesPartPlan(windows: []);
  final cuts = ref.watch(
    clipManagerProvider.select((state) => state.seriesCuts),
  );
  final renderedDuration = ref.watch(
    videoEditorProvider.select((state) => state.finalRenderedClip?.duration),
  );
  final Duration total =
      renderedDuration ??
      ref.watch(
        clipManagerProvider.select(
          (state) => TransitionTimelineMap.fromClips(
            state.clips,
            maxOutputDuration: state.maxOutputDuration,
          ).loopPoint,
        ),
      );
  final clips = ref.watch(clipManagerProvider.select((state) => state.clips));
  final (published, until) = ref.watch(
    videoEditorProvider.select(
      (editor) => (
        editor.seriesPartsPublished +
            (editor.seriesEpisodeNotAdded == null ? 0 : 1),
        editor.seriesPublishedUntilFor(clips),
      ),
    ),
  );
  return VideoSeriesPartPlan.remaining(
    total: total,
    cuts: cuts,
    published: published,
    publishedUntil: until,
  );
}
