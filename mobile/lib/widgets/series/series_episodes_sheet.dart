// ABOUTME: The sheet a series' episode strip opens into: every episode in
// ABOUTME: order with its title, date and loops, and a tap to play it.

import 'package:count_formatter/count_formatter.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';
import 'package:openvine/widgets/video_feed_item/playback_progress.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

bool _defaultSheetIsThumbnailWarned(VideoEvent video) =>
    video.warnLabels.isNotEmpty;

/// Every episode of [series] in a list, opened by dragging its strip up.
///
/// Reads the episodes from the nearest [SeriesEpisodeStripCubit] and the
/// playing episode's progress from the nearest [PlaybackProgressScope].
/// Tapping an episode closes the sheet and plays it through [onJump].
class SeriesEpisodesSheet extends StatefulWidget {
  /// Creates a [SeriesEpisodesSheet].
  @visibleForTesting
  const SeriesEpisodesSheet({
    required this.series,
    required this.scrollController,
    required this.onJump,
    required this.onOpenSeries,
    this.isThumbnailWarned = _defaultSheetIsThumbnailWarned,
    super.key,
  });

  /// Opens the sheet over the player, pausing it until the sheet closes.
  ///
  /// [context] must sit under the strip's [SeriesEpisodeStripCubit].
  static Future<void> show(
    BuildContext context, {
    required CuratedList series,
    required ValueChanged<int> onJump,
    required VoidCallback onOpenSeries,
    ThumbnailWarningCheck isThumbnailWarned = _defaultSheetIsThumbnailWarned,
  }) {
    final cubit = context.read<SeriesEpisodeStripCubit>();
    final progress = PlaybackProgressScope.maybeOf(context);
    return context.showVideoPausingVineBottomSheet<void>(
      title: Text(series.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      initialChildSize: initialSize,
      contentWrapper: (_, sheet) => BlocProvider.value(
        value: cubit,
        child: progress == null
            ? sheet
            : PlaybackProgressScope(progress: progress, child: sheet),
      ),
      buildScrollBody: (scrollController) => SeriesEpisodesSheet(
        series: series,
        scrollController: scrollController,
        onJump: onJump,
        onOpenSeries: onOpenSeries,
        isThumbnailWarned: isThumbnailWarned,
      ),
    );
  }

  /// How much of the screen the sheet takes when it opens, as in the design.
  static const double initialSize = 0.67;

  /// Height of one episode's row.
  static const double rowHeight = 80;

  /// Height of the summary above the episodes.
  static const double summaryHeight = 48;

  /// The series whose episodes the sheet lists.
  final CuratedList series;

  /// The sheet's scroll controller.
  final ScrollController scrollController;

  /// Plays the episode at an index in the player.
  final ValueChanged<int> onJump;

  /// Leaves the player for the series' page.
  final VoidCallback onOpenSeries;

  /// Whether an episode's thumbnail must be withheld behind a content warning.
  final ThumbnailWarningCheck isThumbnailWarned;

  @override
  State<SeriesEpisodesSheet> createState() => _SeriesEpisodesSheetState();
}

class _SeriesEpisodesSheetState extends State<SeriesEpisodesSheet> {
  final GlobalKey _playingRowKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showPlaying());
  }

  /// Scrolls the playing episode a third of the way down, so the ones just
  /// before it stay in view, as in the design. Its row may not be built yet,
  /// so the first jump uses the minimum row height, then refines against the
  /// laid-out row when wrapped titles or larger text make rows taller.
  void _showPlaying() {
    final controller = widget.scrollController;
    if (!mounted || !controller.hasClients) return;
    final playing = context
        .read<SeriesEpisodeStripCubit>()
        .state
        .currentSlotIndex;
    if (playing == null) return;
    final position = controller.position;
    final rowTop =
        SeriesEpisodesSheet.summaryHeight +
        playing * SeriesEpisodesSheet.rowHeight;
    final offset =
        rowTop -
        _playingAlignment *
            (position.viewportDimension - SeriesEpisodesSheet.rowHeight);
    controller.jumpTo(
      offset.clamp(position.minScrollExtent, position.maxScrollExtent),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _refinePlayingScroll());
  }

  void _refinePlayingScroll({int remainingAttempts = 50}) {
    if (!mounted) return;
    final playingContext = _playingRowKey.currentContext;
    if (playingContext != null) {
      Scrollable.ensureVisible(
        playingContext,
        alignment: _playingAlignment,
      ).ignore();
      return;
    }
    if (remainingAttempts <= 0 || !widget.scrollController.hasClients) return;
    final position = widget.scrollController.position;
    if (position.pixels >= position.maxScrollExtent) return;
    final nextOffset = (position.pixels + position.viewportDimension * 0.8)
        .clamp(position.minScrollExtent, position.maxScrollExtent);
    if (nextOffset == position.pixels) return;
    widget.scrollController.jumpTo(nextOffset);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _refinePlayingScroll(remainingAttempts: remainingAttempts - 1),
    );
  }

  /// Where the playing episode sits in the sheet, from top (0) to bottom (1).
  static const double _playingAlignment = 0.35;

  void _close(VoidCallback then) {
    Navigator.of(context).pop();
    then();
  }

  @override
  Widget build(BuildContext context) {
    final slots = context.select(
      (SeriesEpisodeStripCubit cubit) => cubit.state.slots,
    );
    return ListView.builder(
      controller: widget.scrollController,
      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      itemCount: slots.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _Summary(
            series: widget.series,
            episodeCount: slots.length,
            onOpenSeries: () => _close(widget.onOpenSeries),
          );
        }
        final slot = slots[index - 1];
        final playerIndex = slot.playerIndex;
        final isPlaying = slot.progress == SeriesEpisodeProgress.playing;
        return _EpisodeRow(
          key: isPlaying ? _playingRowKey : null,
          slot: slot,
          hideThumbnail:
              slot.video != null && widget.isThumbnailWarned(slot.video!),
          onTap: playerIndex == null
              ? null
              : () => _close(() {
                  if (!isPlaying) widget.onJump(playerIndex);
                }),
        );
      },
    );
  }
}

/// The episode count, the creator and the link to the series' page.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.series,
    required this.episodeCount,
    required this.onOpenSeries,
  });

  final CuratedList series;
  final int episodeCount;
  final VoidCallback onOpenSeries;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      child: SizedBox(
        height: SeriesEpisodesSheet.summaryHeight,
        child: Row(
          spacing: 16,
          children: [
            Expanded(
              child: _SeriesByline(
                authorPubkey: series.pubkey ?? '',
                episodeCount: episodeCount,
              ),
            ),
            _SeriesPageLink(onTap: onOpenSeries),
          ],
        ),
      ),
    );
  }
}

class _SeriesByline extends ConsumerWidget {
  const _SeriesByline({
    required this.authorPubkey,
    required this.episodeCount,
  });

  final String authorPubkey;
  final int episodeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final profile = ref.watch(userProfileReactiveProvider(authorPubkey)).value;
    final author = vanishedAccountName(
      context,
      isVanished: ref.watch(profileVanishedProvider(authorPubkey)),
      fallbackName:
          profile?.betterDisplayName(null) ??
          UserProfile.defaultDisplayNameFor(authorPubkey),
    );
    final episodes = l10n.seriesSheetEpisodeCount(
      episodeCount,
      NumberFormat.decimalPattern(l10n.localeName).format(episodeCount),
    );
    return Text(
      l10n.seriesSheetSummary(episodes, author),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: VineTheme.bodyMediumFont(color: context.vineColors.secondaryText),
    );
  }
}

class _SeriesPageLink extends StatelessWidget {
  const _SeriesPageLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.seriesSheetSeriesPage;
    return Semantics(
      button: true,
      link: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: VineTheme.labelLargeFont(
                color: context.vineColors.accentPositive,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One episode: its number, picture, title, date and loops, and whether it
/// was watched, plays now or is new.
class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    required this.slot,
    required this.hideThumbnail,
    required this.onTap,
    super.key,
  });

  final SeriesEpisodeSlot slot;
  final bool hideThumbnail;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final episode = NumberFormat.decimalPattern(
      l10n.localeName,
    ).format(slot.number);
    final isPlaying = slot.progress == SeriesEpisodeProgress.playing;
    final isWatched = slot.progress == SeriesEpisodeProgress.watched;
    final video = slot.video;
    return Semantics(
      // An episode that did not load takes no tap, so it is no button.
      button: onTap != null,
      selected: isPlaying,
      label: switch (slot) {
        SeriesEpisodeSlot(video: null) => l10n.seriesStripEpisodeUnavailable(
          episode,
        ),
        _ when isPlaying => l10n.seriesStripEpisodePlaying(episode),
        _ when isWatched => l10n.seriesStripEpisodeWatched(episode),
        SeriesEpisodeSlot(isNew: true) => l10n.seriesStripEpisodeNew(episode),
        _ => l10n.seriesStripEpisodeNotWatched(episode),
      },
      hint: video?.title,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SeriesEpisodesSheet.rowHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              spacing: 12,
              children: [
                SizedBox(
                  width: 20,
                  child: Text(
                    episode,
                    textAlign: TextAlign.center,
                    style: VineTheme.labelLargeFont(
                      color: isPlaying
                          ? colors.accentPositive
                          : colors.secondaryText,
                    ),
                  ),
                ),
                _RowThumb(slot: slot, hideThumbnail: hideThumbnail),
                Expanded(
                  child: _EpisodeText(
                    slot: slot,
                    episode: episode,
                    isMuted: isWatched,
                  ),
                ),
                if (isPlaying)
                  const _PlayingLabel()
                else if (isWatched)
                  DivineIcon(
                    icon: DivineIconName.check,
                    size: 20,
                    color: colors.secondaryText,
                  )
                else if (slot.isNew)
                  const _NewBadge(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EpisodeText extends StatelessWidget {
  const _EpisodeText({
    required this.slot,
    required this.episode,
    required this.isMuted,
  });

  final SeriesEpisodeSlot slot;
  final String episode;
  final bool isMuted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final video = slot.video;
    final title = video?.title;
    final meta = video == null ? null : _metaOf(l10n, video);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Text(
          title == null || title.trim().isEmpty
              ? l10n.videoSeriesEpisodeBadgeSemanticLabel(episode)
              : title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: VineTheme.titleSmallFont(
            color: isMuted || video == null
                ? colors.secondaryText
                : colors.primaryText,
          ),
        ),
        if (meta != null)
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VineTheme.bodySmallFont(color: colors.secondaryText),
          ),
      ],
    );
  }

  /// The day [video] first came out, and its loops when they are known.
  static String _metaOf(AppLocalizations l10n, VideoEvent video) {
    final seconds = int.tryParse(video.publishedAt ?? '') ?? video.createdAt;
    final published = DateTime.fromMillisecondsSinceEpoch(
      seconds * 1000,
      isUtc: true,
    ).toLocal();
    final date = published.year == DateTime.now().year
        ? DateFormat.MMMd(l10n.localeName).format(published)
        : DateFormat.yMMMd(l10n.localeName).format(published);
    if (!video.hasLoopMetadata) return date;
    final loops = video.totalLoops;
    return l10n.seriesSheetEpisodeMeta(
      date,
      l10n.listLoopsCount(loops, CountFormatter.formatCompact(loops)),
    );
  }
}

class _PlayingLabel extends StatelessWidget {
  const _PlayingLabel();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        DivineIcon(
          icon: DivineIconName.play,
          size: 16,
          color: context.vineColors.accentPositive,
        ),
        Text(
          context.l10n.seriesSheetPlaying,
          style: VineTheme.labelSmallFont(
            color: context.vineColors.accentPositive,
          ),
        ),
      ],
    );
  }
}

/// Marks an episode the viewer has not watched yet as new.
class _NewBadge extends StatelessWidget {
  const _NewBadge();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: VineTheme.primary,
        shape: StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          context.l10n.seriesSheetNew,
          style: VineTheme.labelSmallFont(color: VineTheme.onPrimary),
        ),
      ),
    );
  }
}

/// An episode's picture with how much of it was watched along its bottom.
class _RowThumb extends ConsumerWidget {
  const _RowThumb({required this.slot, required this.hideThumbnail});

  static const double _width = 40;
  static const double _height = 71;

  final SeriesEpisodeSlot slot;
  final bool hideThumbnail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final video = slot.video;
    final communityWarningsEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    final communityWarned =
        video != null &&
        communityWarningsEnabled &&
        ref
            .watch(communityContentLabelServiceProvider)
            .warnLabelsFor(video)
            .isNotEmpty;
    ref.watch(contentFilterVersionProvider);
    final filterRestricted =
        video != null &&
        ref
                .watch(contentFilterServiceProvider)
                .getPreferenceForLabels(video.contentWarningLabels) !=
            ContentFilterPreference.show;
    final thumbnailUrl =
        hideThumbnail ||
            communityWarned ||
            filterRestricted ||
            (video?.warnLabels.isNotEmpty ?? false)
        ? null
        : video?.thumbnailUrl;
    final isPlaying = slot.progress == SeriesEpisodeProgress.playing;
    final isWatched = slot.progress == SeriesEpisodeProgress.watched;
    final radius = BorderRadius.circular(8);
    return SizedBox(
      width: _width,
      height: _height,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: isPlaying
              ? Border.all(color: context.vineColors.accentPositive, width: 2)
              : null,
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: context.vineColors.containerLow),
              if (thumbnailUrl != null)
                VineCachedImage(
                  imageUrl: thumbnailUrl,
                  memCacheWidth: _thumbnailCacheWidth,
                ),
              if (isWatched)
                const ColoredBox(color: DivineEpisodeThumb.watchedDim),
              if (isWatched)
                const _WatchedBar(fraction: 1)
              else if (isPlaying)
                _PlayingBar(videoId: slot.video?.id),
            ],
          ),
        ),
      ),
    );
  }

  /// Decodes thumbnails near their drawn size at 3x.
  static const _thumbnailCacheWidth = 120;
}

class _PlayingBar extends StatelessWidget {
  const _PlayingBar({required this.videoId});

  final String? videoId;

  @override
  Widget build(BuildContext context) {
    final progress = PlaybackProgressScope.maybeOf(context);
    if (progress == null) return const _WatchedBar(fraction: 0);
    return ValueListenableBuilder<PlaybackProgress?>(
      valueListenable: progress,
      builder: (context, value, _) => _WatchedBar(
        fraction: value != null && value.videoId == videoId
            ? value.fraction
            : 0,
      ),
    );
  }
}

class _WatchedBar extends StatelessWidget {
  const _WatchedBar({required this.fraction});

  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.bottomStart,
      child: FractionallySizedBox(
        widthFactor: fraction,
        child: const SizedBox(
          height: 3,
          child: ColoredBox(color: VineTheme.vineGreen),
        ),
      ),
    );
  }
}
