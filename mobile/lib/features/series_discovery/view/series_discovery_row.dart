// ABOUTME: One series on Explore's Series tab: its title, description,
// ABOUTME: creator and episode count, then its episode covers in a sideways row.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show UserProfile, VideoEvent;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart'
    show ListSkeletonizer;
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:openvine/widgets/series/series_tap_target.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Horizontal inset of a row's header and covers.
const double _sidePadding = 16;

/// Space between two episode covers.
const double _coverGap = 8;

/// Space between an episode's cover and its title.
const double _coverTitleGap = 8;

/// How many covers fit across the row: three and a half, so the half cover
/// at the edge shows there are more to scroll to.
const double _coversAcross = 3.5;

/// Size of the creator's avatar.
const double _avatarSize = 20;

/// Rounding of an episode cover.
const double _coverRadius = 12;

/// Height of the bar along the bottom edge of a watched episode's cover.
const double _progressBarHeight = 3;

/// The width of one cover when [rowWidth] fits [_coversAcross] of them.
double _coverWidthFor(double rowWidth) =>
    (rowWidth - _sidePadding - _coverGap * _coversAcross.floor()) /
    _coversAcross;

/// What one row's cover lookup found, by video id.
typedef _CoverLookup = ({
  /// The covers the viewer's preview policy allows.
  Map<String, String> urls,

  /// The episodes the lookup read and left out: posted by someone other
  /// than the series' creator, or hidden by the viewer's preview policy.
  Set<String> hidden,
});

/// The covers the viewer's preview policy allows for one row's episodes, and
/// the episodes it hides, read in one batch. The index's cover URLs lack the
/// metadata that policy needs, and an episode not by the series' creator gets
/// no cover.
final FutureProviderFamily<
  _CoverLookup,
  ({String? author, List<DiscoveredSeriesEpisode> episodes})
>
_episodeCoversProvider = FutureProvider.autoDispose.family((ref, row) async {
  const none = (urls: <String, String>{}, hidden: <String>{});
  final ids = [
    for (final episode in row.episodes)
      if (episode.thumbnailUrl != null) episode.videoId,
  ];
  if (ids.isEmpty) return none;

  final videos = ref.watch(videosRepositoryProvider);
  final hidesPreview = ref.watch(curatedListThumbnailFilterProvider);
  await ref.watch(curatedListThumbnailPolicyInitializedProvider.future);
  if (!ref.mounted) return none;

  // The list lookup keeps Funnelcake moderation labels and does not fall
  // back to relay metadata for videos the API already resolved and hid.
  final filteredIds = <String>{};
  final episodes = await videos.getVideosForList(
    ids,
    includeFeedShape: false,
    onContentFiltered: filteredIds.add,
  );
  bool isShown(VideoEvent episode) =>
      episode.pubkey == row.author && !hidesPreview(episode);
  return (
    urls: {
      for (final episode in episodes)
        if (isShown(episode)) episode.id: ?episode.effectiveThumbnailUrl,
    },
    hidden: {
      ...filteredIds,
      for (final episode in episodes)
        if (!isShown(episode)) episode.id,
    },
  );
});

/// One series on Explore's Series tab.
///
/// Its header (title, description, creator and episode count) calls
/// [onOpenSeries]; each episode calls [onOpenEpisode] with that episode.
/// Episodes in [watchedVideoIds] show a full bar, and the one numbered
/// [nextEpisodeNumber] a green play pill.
class SeriesDiscoveryRow extends StatelessWidget {
  /// Creates a [SeriesDiscoveryRow].
  const SeriesDiscoveryRow({
    required this.series,
    required this.watchedVideoIds,
    required this.nextEpisodeNumber,
    required this.onOpenSeries,
    required this.onOpenEpisode,
    super.key,
  });

  /// The series the row shows.
  final DiscoveredSeries series;

  /// The episodes the viewer has watched.
  final Set<String> watchedVideoIds;

  /// The first episode the viewer has not watched, or null when there is
  /// none among the covers.
  final int? nextEpisodeNumber;

  /// Opens the series' page.
  final VoidCallback onOpenSeries;

  /// Opens the series player at an episode.
  final ValueChanged<DiscoveredSeriesEpisode> onOpenEpisode;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.vineColors.outlineDisabled),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            _SeriesHeader(series: series, onTap: onOpenSeries),
            if (series.episodes.isNotEmpty)
              _EpisodeCovers(
                series: series,
                watchedVideoIds: watchedVideoIds,
                nextEpisodeNumber: nextEpisodeNumber,
                onOpenEpisode: onOpenEpisode,
              ),
          ],
        ),
      ),
    );
  }
}

/// The series' title, description, creator and episode count, as one tap
/// area that opens the series.
class _SeriesHeader extends StatelessWidget {
  const _SeriesHeader({required this.series, required this.onTap});

  final DiscoveredSeries series;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final description = series.list.description;
    final creator = series.list.pubkey;
    // One node, so a screen reader names the button by the series.
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: SeriesTapTarget(
          onTap: onTap,
          borderRadius: BorderRadius.circular(_coverRadius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [
                Text(
                  series.list.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: VineTheme.titleLargeFont(color: colors.onSurface),
                ),
                if (description != null && description.isNotEmpty)
                  Text(
                    description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.bodyMediumFont(
                      color: colors.secondaryText,
                    ),
                  ),
                if (creator != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _CreatorLine(
                      creatorPubkey: creator,
                      episodeCount: series.episodeCount,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The creator's avatar and name, then how many episodes the series has.
class _CreatorLine extends ConsumerWidget {
  const _CreatorLine({required this.creatorPubkey, required this.episodeCount});

  final String creatorPubkey;
  final int episodeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final profile = ref.watch(userProfileReactiveProvider(creatorPubkey)).value;
    final isVanished = ref.watch(profileVanishedProvider(creatorPubkey));
    final name = vanishedAccountName(
      context,
      isVanished: isVanished,
      fallbackName:
          profile?.betterDisplayName(null) ??
          UserProfile.defaultDisplayNameFor(creatorPubkey),
    );
    final episodes = l10n.seriesSheetEpisodeCount(
      episodeCount,
      NumberFormat.decimalPattern(l10n.localeName).format(episodeCount),
    );
    return Row(
      spacing: 6,
      children: [
        ExcludeSemantics(
          child: UserAvatar(
            imageUrl: vanishedAccountPictureUrl(
              isVanished: isVanished,
              pictureUrl: profile?.picture,
            ),
            placeholderSeed: creatorPubkey,
            size: _avatarSize,
          ),
        ),
        Flexible(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: name,
                  style: VineTheme.labelLargeFont(color: colors.onSurface),
                ),
                TextSpan(
                  text: ' · $episodes',
                  style: VineTheme.bodyMediumFont(
                    color: colors.secondaryText,
                  ),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

/// The episode covers in order, scrolling sideways.
class _EpisodeCovers extends ConsumerWidget {
  const _EpisodeCovers({
    required this.series,
    required this.watchedVideoIds,
    required this.nextEpisodeNumber,
    required this.onOpenEpisode,
  });

  final DiscoveredSeries series;
  final Set<String> watchedVideoIds;
  final int? nextEpisodeNumber;
  final ValueChanged<DiscoveredSeriesEpisode> onOpenEpisode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final episodes = series.episodes;
    final lookup = ref.watch(
      _episodeCoversProvider((
        author: series.list.pubkey,
        episodes: episodes,
      )),
    );
    // Covers clear while a changed policy is read again; an episode already
    // found hidden keeps its title hidden meanwhile.
    final covers = lookup.when(
      skipLoadingOnRefresh: false,
      data: (covers) => covers.urls,
      error: (_, _) => const <String, String>{},
      loading: () => const <String, String>{},
    );
    final hidden = lookup.value?.hidden ?? const <String>{};
    return LayoutBuilder(
      builder: (context, constraints) {
        final coverWidth = _coverWidthFor(constraints.maxWidth);
        final coverHeight = coverWidth / SeriesShelfCard.coverAspectRatio;
        final titleHeight = _episodeTitleHeight(context);
        return SizedBox(
          height: coverHeight + _coverTitleGap + titleHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _sidePadding),
            itemCount: episodes.length,
            separatorBuilder: (_, _) => const SizedBox(width: _coverGap),
            itemBuilder: (context, index) {
              final episode = episodes[index];
              return _EpisodeCover(
                key: ValueKey(episode.videoId),
                episode: episode,
                thumbnailUrl: covers[episode.videoId],
                isHidden: hidden.contains(episode.videoId),
                width: coverWidth,
                isWatched: watchedVideoIds.contains(episode.videoId),
                isNext: episode.number == nextEpisodeNumber,
                onTap: () => onOpenEpisode(episode),
              );
            },
          ),
        );
      },
    );
  }
}

/// The height of one line of an episode title at the viewer's text scale.
double _episodeTitleHeight(BuildContext context) {
  final style = VineTheme.bodySmallFont(
    color: context.vineColors.secondaryText,
  );
  final fontSize = style.fontSize ?? 12;
  return MediaQuery.textScalerOf(context).scale(fontSize) *
      (style.height ?? 1.4);
}

/// One episode: its cover with its number, and its title under it.
///
/// A hidden episode shows "Episode N" in place of its title, as the series
/// player's episode list does for an episode the viewer cannot see.
class _EpisodeCover extends StatelessWidget {
  const _EpisodeCover({
    required this.episode,
    required this.thumbnailUrl,
    required this.isHidden,
    required this.width,
    required this.isWatched,
    required this.isNext,
    required this.onTap,
    super.key,
  });

  final DiscoveredSeriesEpisode episode;
  final String? thumbnailUrl;
  final bool isHidden;
  final double width;
  final bool isWatched;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final number = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(episode.number);
    final status = isWatched
        ? l10n.seriesStripEpisodeWatched(number)
        : isNext
        ? l10n.seriesDiscoveryEpisodeUpNext(number)
        : l10n.seriesStripEpisodeNotWatched(number);
    final title = isHidden ? '' : episode.title;
    return Semantics(
      button: true,
      label: title.isEmpty
          ? status
          : l10n.seriesDiscoveryEpisodeWithTitle(status, title),
      excludeSemantics: true,
      onTap: onTap,
      child: SeriesTapTarget(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_coverRadius),
        child: SizedBox(
          width: width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: _coverTitleGap,
            children: [
              AspectRatio(
                aspectRatio: SeriesShelfCard.coverAspectRatio,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(_coverRadius),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _CoverImage(
                        thumbnailUrl: thumbnailUrl,
                        width: width,
                      ),
                      PositionedDirectional(
                        start: 6,
                        bottom: 8,
                        child: _EpisodePill(
                          label: l10n.videoSeriesEpisodeBadge(number),
                          isNext: isNext,
                        ),
                      ),
                      if (isWatched)
                        const PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: 0,
                          height: _progressBarHeight,
                          child: ColoredBox(color: VineTheme.vineGreen),
                        ),
                    ],
                  ),
                ),
              ),
              Text(
                isHidden
                    ? l10n.videoSeriesEpisodeBadgeSemanticLabel(number)
                    : episode.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VineTheme.bodySmallFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The cover image, or a plain surface when there is no cover to show.
class _CoverImage extends StatelessWidget {
  const _CoverImage({required this.thumbnailUrl, required this.width});

  final String? thumbnailUrl;
  final double width;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(color: context.vineColors.surfaceContainer);
    final thumbnailUrl = this.thumbnailUrl;
    if (thumbnailUrl == null) return placeholder;
    return VineCachedImage(
      imageUrl: thumbnailUrl,
      // Decoded at its drawn size rather than the uploaded image's.
      memCacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).ceil(),
      placeholder: (_, _) => placeholder,
      errorWidget: (_, _, _) => placeholder,
    );
  }
}

/// The episode number over the cover: on a scrim, or green with a play icon
/// for the next episode to watch. Fixed media chrome, the same size at any
/// text scale.
class _EpisodePill extends StatelessWidget {
  const _EpisodePill({required this.label, required this.isNext});

  final String label;
  final bool isNext;

  @override
  Widget build(BuildContext context) {
    final foreground = isNext ? VineTheme.onPrimary : VineTheme.whiteText;
    return MediaQuery.withNoTextScaling(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isNext ? VineTheme.vineGreen : VineTheme.scrim65,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(isNext ? 6 : 8, 4, 8, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (isNext)
                DivineIcon(
                  icon: DivineIconName.playFill,
                  size: 14,
                  color: foreground,
                ),
              Text(
                label,
                style: VineTheme.labelMediumFont(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder rows in the shape of [SeriesDiscoveryRow], shimmering while
/// the series load.
class SeriesDiscoveryRowsSkeleton extends StatelessWidget {
  /// Creates a [SeriesDiscoveryRowsSkeleton].
  const SeriesDiscoveryRowsSkeleton({super.key});

  /// Rows shown: enough to fill a phone's height.
  static const rowCount = 3;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.seriesDiscoveryLoadingLabel,
      excludeSemantics: true,
      child: ListSkeletonizer(
        child: Column(
          children: List.filled(rowCount, const _RowBones()),
        ),
      ),
    );
  }
}

class _RowBones extends StatelessWidget {
  const _RowBones();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.vineColors.outlineDisabled),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final coverWidth = _coverWidthFor(constraints.maxWidth);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: _sidePadding),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      _Bone(width: 190, height: 20),
                      _Bone(width: 290, height: 12),
                      Row(
                        spacing: 8,
                        children: [
                          _Bone(
                            width: _avatarSize,
                            height: _avatarSize,
                            radius: _avatarSize / 2,
                          ),
                          _Bone(width: 130, height: 12),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ClipRect(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: _sidePadding,
                    ),
                    child: Row(
                      spacing: _coverGap,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _coversAcross.ceil(); i++)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 10,
                            children: [
                              _Bone(
                                width: coverWidth,
                                height:
                                    coverWidth /
                                    SeriesShelfCard.coverAspectRatio,
                                radius: _coverRadius,
                              ),
                              _Bone(width: coverWidth * 0.8, height: 10),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A shimmering placeholder block.
class _Bone extends StatelessWidget {
  const _Bone({required this.width, required this.height, this.radius = 6});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Skeleton.leaf(
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.containerLow,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
  }
}
