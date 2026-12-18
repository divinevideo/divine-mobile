// ABOUTME: The sheet that picks which episode covers a series: its episodes
// ABOUTME: as they would look on the creator's profile, and a tap to pick one.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/curated_list_info/curated_list_info_state.dart'
    show SeriesCoverPick;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:openvine/widgets/series/series_tap_target.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';

/// Shows the [episodes] of the stored series [listId], by address, and answers the one picked to
/// cover it, or null when the sheet closed without a pick. [selected] is the
/// one that covers it now.
Future<SeriesCoverPick?> showSeriesCoverPickerSheet(
  BuildContext context, {
  required String listId,
  required List<String> episodes,
  required String selected,
}) => context.showVideoPausingVineBottomSheet<SeriesCoverPick>(
  title: Text(context.l10n.seriesCoverPickerTitle),
  initialChildSize: 0.67,
  buildScrollBody: (scrollController) => SeriesCoverPicker(
    listId: listId,
    episodes: episodes,
    selected: selected,
    scrollController: scrollController,
  ),
);

/// The grid inside [showSeriesCoverPickerSheet]. Pops with the pick.
class SeriesCoverPicker extends ConsumerWidget {
  /// Creates a [SeriesCoverPicker].
  @visibleForTesting
  const SeriesCoverPicker({
    required this.listId,
    required this.episodes,
    required this.selected,
    required this.scrollController,
    super.key,
  });

  static const double _gap = 8;
  static const double _maxTileWidth = 160;

  /// The series' author-scoped id.
  final String listId;

  /// The addresses of the series' episodes, in order.
  final List<String> episodes;

  /// The address of the episode that covers the series now.
  final String selected;

  /// The sheet's scroll controller.
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videos =
        ref.watch(curatedListVideoEventsProvider(listId)).value ?? const [];
    return GridView.builder(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.paddingOf(context).bottom,
      ),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _maxTileWidth,
        mainAxisSpacing: _gap,
        crossAxisSpacing: _gap,
        childAspectRatio: SeriesShelfCard.coverAspectRatio,
      ),
      itemCount: episodes.length,
      itemBuilder: (context, index) {
        final episode = episodes[index];
        final position = ListVideoOrder.indexOfReference(episode, videos);
        return _EpisodeTile(
          key: ValueKey(episode),
          number: index + 1,
          video: position < 0 ? null : videos[position],
          isSelected: episode == selected,
          onPick: (imageUrl) => Navigator.of(
            context,
          ).pop<SeriesCoverPick>((episode: episode, imageUrl: imageUrl)),
        );
      },
    );
  }
}

/// One episode as a cover. Takes no tap until its thumbnail is known.
class _EpisodeTile extends StatelessWidget {
  const _EpisodeTile({
    required this.number,
    required this.video,
    required this.isSelected,
    required this.onPick,
    super.key,
  });

  static const double _radius = 12;
  static const double _ringWidth = 3;

  final int number;
  final VideoEvent? video;
  final bool isSelected;

  /// Picks the episode, given the thumbnail to publish for it.
  final ValueChanged<String?> onPick;

  /// The thumbnail of [video] that may go in the series' image tag. Clients
  /// that read only that tag show it with no warning, so an episode with one,
  /// whoever applied it, publishes none.
  static String? _publicImage(VideoEvent video) =>
      video.contentWarningLabels.isEmpty &&
          video.moderationLabels.isEmpty &&
          video.warnLabels.isEmpty
      ? video.effectiveThumbnailUrl
      : null;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final episode = NumberFormat.decimalPattern(l10n.localeName).format(number);
    final video = this.video;
    final onTap = video == null || video.effectiveThumbnailUrl == null
        ? null
        : () => onPick(_publicImage(video));
    final title = video?.displayTitle?.trim() ?? '';
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: isSelected,
      label: l10n.videoSeriesEpisodeBadgeSemanticLabel(episode),
      hint: title.isEmpty ? null : title,
      excludeSemantics: true,
      onTap: onTap,
      child: SeriesTapTarget(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            SeriesCoverImage(video: video, radius: _radius),
            PositionedDirectional(
              start: 8,
              bottom: 8,
              child: _EpisodeBadge(
                label: l10n.videoSeriesEpisodeBadge(episode),
              ),
            ),
            if (isSelected) ...[
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(_radius),
                  border: Border.all(
                    color: VineTheme.vineGreen,
                    width: _ringWidth,
                  ),
                ),
              ),
              const PositionedDirectional(
                end: 8,
                top: 8,
                child: _SelectedMark(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A series' cover as the profile shelf crops it, or a plain surface without a
/// [video].
class SeriesCoverImage extends StatelessWidget {
  /// Creates a [SeriesCoverImage].
  const SeriesCoverImage({required this.video, this.radius = 8, super.key});

  /// The episode whose thumbnail it shows.
  final VideoEvent? video;

  /// The radius of its corners.
  final double radius;

  @override
  Widget build(BuildContext context) {
    final video = this.video;
    return AspectRatio(
      aspectRatio: SeriesShelfCard.coverAspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: video == null
            ? ColoredBox(color: context.vineColors.surfaceContainer)
            : VideoThumbnailWidget(video: video),
      ),
    );
  }
}

/// The episode number over its thumbnail: fixed media chrome, the same size at
/// any text scale.
class _EpisodeBadge extends StatelessWidget {
  const _EpisodeBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.scrim65,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          label,
          style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
        ),
      ),
    ),
  );
}

class _SelectedMark extends StatelessWidget {
  const _SelectedMark();

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      color: VineTheme.vineGreen,
      shape: BoxShape.circle,
    ),
    child: Padding(
      padding: EdgeInsets.all(4),
      child: DivineIcon(
        icon: DivineIconName.check,
        size: 16,
        color: VineTheme.onPrimary,
      ),
    ),
  );
}
