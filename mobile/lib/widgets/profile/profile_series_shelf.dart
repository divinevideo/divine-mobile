// ABOUTME: The shelf of a creator's series above the videos on their profile,
// ABOUTME: with how far the viewer got in each and a link to see them all.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/series_shelf/series_shelf_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:openvine/widgets/series/series_tap_target.dart';
import 'package:unified_logger/unified_logger.dart';

/// Builds the [SeriesShelfCubit] for [creatorPubkey], re-created when any of
/// its dependencies changes identity (see rules/state_management.md) or when
/// blocks, mutes or content settings change.
///
/// A profile puts one above all its tabs, so the shelf on the Videos tab and
/// the Lists tab, which leaves out the series the shelf shows, read the same
/// series.
class SeriesShelfScope extends ConsumerWidget {
  /// Creates a [SeriesShelfScope].
  const SeriesShelfScope({
    required this.creatorPubkey,
    required this.child,
    this.reloads,
    super.key,
  });

  /// The creator whose series are read.
  final String creatorPubkey;

  /// The widget that reads the cubit.
  final Widget child;

  /// Reads the series again each time it notifies, as a pull to refresh does.
  final Listenable? reloads;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curatedListRepository = ref.watch(curatedListRepositoryProvider);
    final videosRepository = ref.watch(videosRepositoryProvider);
    final seenVideos = ref.watch(seenVideosServiceProvider);
    // Blocks and mutes change which series are visible. The provenance
    // preference can also restore a previously hidden episode without
    // replacing the repository.
    final blocklistVersion = ref.watch(blocklistVersionProvider);
    final provenanceVersion = ref.watch(videoProvenanceFilterVersionProvider);
    return BlocProvider<SeriesShelfCubit>(
      key: ValueKey((
        curatedListRepository,
        videosRepository,
        seenVideos,
        blocklistVersion,
        provenanceVersion,
        creatorPubkey,
      )),
      create: (_) {
        final cubit = SeriesShelfCubit(
          curatedListRepository: curatedListRepository,
          videosRepository: videosRepository,
          lastSeenAt: seenVideos.lastSeenAt,
          creatorPubkey: creatorPubkey,
        );
        runDetached(
          cubit.load(),
          'load the series shelf',
          logName: 'SeriesShelf',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: switch (reloads) {
        final reloads? => _ShelfReloads(reloads: reloads, child: child),
        null => child,
      },
    );
  }
}

/// Reads the series again each time [reloads] notifies.
class _ShelfReloads extends StatefulWidget {
  const _ShelfReloads({required this.reloads, required this.child});

  final Listenable reloads;

  final Widget child;

  @override
  State<_ShelfReloads> createState() => _ShelfReloadsState();
}

class _ShelfReloadsState extends State<_ShelfReloads> {
  @override
  void initState() {
    super.initState();
    widget.reloads.addListener(_reload);
  }

  @override
  void didUpdateWidget(_ShelfReloads oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reloads != widget.reloads) {
      oldWidget.reloads.removeListener(_reload);
      widget.reloads.addListener(_reload);
    }
  }

  @override
  void dispose() {
    widget.reloads.removeListener(_reload);
    super.dispose();
  }

  void _reload() {
    runDetached(
      context.read<SeriesShelfCubit>().load(),
      'reload the series shelf',
      logName: 'SeriesShelf',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The shelf of [creatorPubkey]'s series above their videos, while series
/// play in the series player. Shows nothing until the series are read, nor
/// when the creator has none.
///
/// Reads the series through the [SeriesShelfScope] above it, or through one
/// of its own where there is none.
class ProfileSeriesShelf extends ConsumerWidget {
  /// Creates a [ProfileSeriesShelf].
  const ProfileSeriesShelf({required this.creatorPubkey, super.key});

  /// The creator whose series are shown.
  final String creatorPubkey;

  /// Fewest series that put "See all" in the shelf's heading; fewer fit on
  /// screen on their own.
  static const seeAllThreshold = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesPlayer))) {
      return const SizedBox.shrink();
    }
    final hasScope = context.select<SeriesShelfCubit?, bool>(
      (cubit) => cubit != null,
    );
    if (hasScope) return _ShelfView(creatorPubkey: creatorPubkey);
    return SeriesShelfScope(
      creatorPubkey: creatorPubkey,
      child: _ShelfView(creatorPubkey: creatorPubkey),
    );
  }
}

class _ShelfView extends StatelessWidget {
  const _ShelfView({required this.creatorPubkey});

  final String creatorPubkey;

  @override
  Widget build(BuildContext context) {
    final series = context.select(
      (SeriesShelfCubit cubit) => cubit.state.series,
    );
    if (series.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          _ShelfHeader(
            creatorPubkey: creatorPubkey,
            showSeeAll: series.length >= ProfileSeriesShelf.seeAllThreshold,
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                for (final entry in series)
                  SizedBox(
                    key: ValueKey(entry.list.authorScopedId),
                    width: SeriesShelfCard.shelfWidth,
                    child: SeriesShelfEntryCard(entry: entry),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelfHeader extends StatelessWidget {
  const _ShelfHeader({required this.creatorPubkey, required this.showSeeAll});

  final String creatorPubkey;
  final bool showSeeAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.seriesShelfTitle,
                style: VineTheme.titleSmallFont(
                  color: context.vineColors.onSurface,
                ),
              ),
            ),
          ),
          if (showSeeAll)
            _SeeAllLink(
              onTap: () {
                final cubit = context.read<SeriesShelfCubit>();
                runDetached(
                  CreatorSeriesRouteData(pubkey: creatorPubkey)
                      .push<void>(context)
                      .then((_) => cubit.refreshProgress()),
                  'open every series of a creator',
                  logName: 'SeriesShelf',
                  category: LogCategory.ui,
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SeeAllLink extends StatelessWidget {
  const _SeeAllLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.seriesShelfSeeAll;
    return Semantics(
      button: true,
      link: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SeriesTapTarget(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: VineTheme.labelLargeFont(color: context.vineColors.link),
            ),
          ),
        ),
      ),
    );
  }
}

/// A [SeriesShelfCard] for [entry] that opens the series and, on the way
/// back, updates how far the viewer got.
///
/// Reads the nearest [SeriesShelfCubit].
class SeriesShelfEntryCard extends ConsumerStatefulWidget {
  /// Creates a [SeriesShelfEntryCard].
  const SeriesShelfEntryCard({required this.entry, super.key});

  /// The series and how far the viewer got.
  final SeriesShelfSeries entry;

  @override
  ConsumerState<SeriesShelfEntryCard> createState() =>
      _SeriesShelfEntryCardState();
}

class _SeriesShelfEntryCardState extends ConsumerState<SeriesShelfEntryCard> {
  SeriesShelfSeries get entry => widget.entry;

  @override
  void initState() {
    super.initState();
    // Fires now and again whenever the service is rebuilt, which it is once
    // its repository becomes ready; a prefetch before then is a no-op.
    ref
      ..listenManual(
        communityContentLabelServiceProvider,
        (_, _) => _prefetchCommunityLabels(),
        fireImmediately: true,
      )
      ..listenManual(
        isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
        (previous, next) {
          if (next && previous != true) {
            _prefetchCommunityLabels();
          }
        },
      );
  }

  @override
  void didUpdateWidget(SeriesShelfEntryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The cover's episode arrives after the card, once the episodes are read.
    // Asking again on every change also renews a warning the service has
    // dropped after its five minutes, or retries one it could not read.
    _prefetchCommunityLabels();
  }

  /// Fetches the community warnings for the episode that covers the card, so
  /// a warned cover is withheld. Costs nothing while the service still holds
  /// a fresh answer.
  void _prefetchCommunityLabels() {
    final coverEpisode = entry.coverEpisode;
    if (coverEpisode == null) return;
    final enabled = ref.read(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    if (!enabled) return;
    runDetached(
      ref.read(communityContentLabelServiceProvider).prefetch(coverEpisode),
      'prefetch community content warnings for series cover',
      logName: 'SeriesShelf',
      category: LogCategory.ui,
    );
  }

  Future<void> _open(BuildContext context) async {
    final cubit = context.read<SeriesShelfCubit>();
    final list = entry.list;
    // Always set on a series read from relays.
    final pubkey = list.pubkey;
    if (pubkey == null) return;
    await CuratedListByAuthorRouteData(
      pubkey: pubkey,
      listId: list.id,
      $extra: CuratedListRouteExtra(listName: list.name, list: list),
    ).push<void>(context);
    // The viewer may have been away longer than the service keeps a warning.
    if (mounted) _prefetchCommunityLabels();
    cubit.refreshProgress();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final format = NumberFormat.decimalPattern(l10n.localeName);
    final total = entry.episodeCount;
    final furthest = entry.furthestWatchedEpisode;
    final coverEpisode = entry.coverEpisode;
    final communityWarningsEnabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    final communityLabels = communityWarningsEnabled
        ? ref.watch(communityContentLabelServiceProvider)
        : null;
    final communityWarned =
        coverEpisode != null &&
        communityLabels != null &&
        communityLabels.warnLabelsFor(coverEpisode).isNotEmpty;
    ref.watch(contentFilterVersionProvider);
    final filterRestricted =
        coverEpisode != null &&
        ref
                .watch(contentFilterServiceProvider)
                .getPreferenceForLabels(coverEpisode.contentWarningLabels) !=
            ContentFilterPreference.show;
    // A creator's image may show the episode. Keep it covered until
    // that episode is available to the viewer.
    final withholdCover =
        coverEpisode == null ||
        communityWarned ||
        filterRestricted ||
        ref.watch(curatedListThumbnailFilterProvider)(coverEpisode);
    return SeriesShelfCard(
      title: entry.list.name,
      meta: furthest == null
          ? l10n.seriesSheetEpisodeCount(total, format.format(total))
          : l10n.seriesShelfProgress(
              format.format(furthest),
              format.format(total),
            ),
      episodeCountLabel: format.format(total),
      // A chosen episode covers the series with its own current thumbnail.
      imageUrl: entry.list.hasChosenCover ? null : entry.list.imageUrl,
      coverEpisode: coverEpisode,
      withholdCover: withholdCover,
      progress: entry.progress,
      onTap: () => runDetached(
        _open(context),
        'open a series from the shelf',
        logName: 'SeriesShelf',
        category: LogCategory.ui,
      ),
    );
  }
}
