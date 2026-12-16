// ABOUTME: The chip on a series episode in a feed: series name and Ep n of N.
// ABOUTME: Tapping it opens the series in the list player at this episode.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_series/video_series_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/utils/detached_future.dart';

/// The kind of a curated video list, and so of a series.
const _curatedListKind = 30005;

/// The list a list player is playing, so that its videos do not show a
/// [SeriesChip] that would open that same list again.
class PlayingListScope extends InheritedWidget {
  const PlayingListScope({
    required this.authorPubkey,
    required this.listId,
    required super.child,
    super.key,
  });

  /// The list's author in hex, or null while it is not known.
  final String? authorPubkey;

  /// The list's d-tag.
  final String listId;

  /// The scope around [context], if any.
  static PlayingListScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PlayingListScope>();

  /// Whether the list played here is the one at [listCoordinate], a
  /// `30005:<pubkey>:<d-tag>` address.
  bool plays(String listCoordinate) =>
      authorPubkey != null &&
      listCoordinate == '$_curatedListKind:$authorPubkey:$listId';

  @override
  bool updateShouldNotify(PlayingListScope oldWidget) =>
      authorPubkey != oldWidget.authorPubkey || listId != oldWidget.listId;
}

/// Shows which series [video] is an episode of, and opens the series at it.
///
/// Shows nothing for a video that names no series, until its series is read,
/// when the series does not hold the video, and inside the player of that
/// series.
class SeriesChip extends ConsumerWidget {
  const SeriesChip({required this.video, super.key});

  final VideoEvent video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seriesCoordinate = video.seriesCoordinate;
    final episodeCoordinate = video.addressableId;
    if (seriesCoordinate == null ||
        episodeCoordinate == null ||
        (PlayingListScope.maybeOf(context)?.plays(seriesCoordinate) ?? false)) {
      return const SizedBox.shrink();
    }
    final repository = ref.watch(curatedListRepositoryProvider);
    final viewer = ref.watch(
      authServiceProvider.select((auth) => auth.currentPublicKeyHex),
    );
    final isOwnVideo = viewer == video.pubkey;
    CuratedList? currentOwnedSeries() {
      if (!context.mounted) return null;
      final list = _seriesFrom(
        ref.read(curatedListsStateProvider),
        seriesCoordinate,
      );
      return list != null && _isLocallyOwned(ref, list) ? list : null;
    }

    return BlocProvider<VideoSeriesCubit>(
      key: ValueKey((
        repository,
        seriesCoordinate,
        episodeCoordinate,
        isOwnVideo,
      )),
      create: (_) {
        final cubit = VideoSeriesCubit(
          repository: repository,
          seriesCoordinate: seriesCoordinate,
          episodeCoordinate: episodeCoordinate,
        );
        final pending = isOwnVideo ? currentOwnedSeries() : null;
        if (pending != null && _hasPendingEpisodeEdit(pending)) {
          cubit.applyLocalRevision(pending);
        } else {
          runDetached(
            cubit.load(
              currentOwnedSeries: isOwnVideo ? currentOwnedSeries : null,
            ),
            'load video series',
            logName: 'SeriesChip',
            category: LogCategory.ui,
          );
        }
        return cubit;
      },
      child: isOwnVideo
          ? _OwnedSeriesChipView(seriesCoordinate: seriesCoordinate)
          : const SeriesChipView(),
    );
  }
}

CuratedList? _seriesFrom(
  AsyncValue<List<CuratedList>> snapshot,
  String coordinate,
) {
  for (final list in snapshot.asData?.value ?? const <CuratedList>[]) {
    if ('$_curatedListKind:${list.authorScopedId}' == coordinate) return list;
  }
  return null;
}

bool _hasPendingEpisodeEdit(CuratedList list) {
  final baseline = list.localEditDraft?.baseline;
  return baseline != null &&
      !listEquals(baseline.videoEventIds, list.videoEventIds);
}

bool _isLocallyOwned(WidgetRef ref, CuratedList list) {
  final service = ref.read(curatedListsStateProvider.notifier).service;
  return service != null &&
      service.isCurrentSession &&
      service.isOwnedList(list.authorScopedId);
}

/// Applies edits from Manage to a chip that stays mounted behind the list.
class _OwnedSeriesChipView extends ConsumerWidget {
  const _OwnedSeriesChipView({required this.seriesCoordinate});

  final String seriesCoordinate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(
      curatedListsStateProvider.select(
        (snapshot) => _seriesFrom(snapshot, seriesCoordinate),
      ),
      (previous, list) {
        if (list == null || !_isLocallyOwned(ref, list)) return;
        final cubit = context.read<VideoSeriesCubit>();
        if (previous == null) {
          if (_hasPendingEpisodeEdit(list)) {
            cubit.applyLocalRevision(list);
          } else {
            cubit.applyNewerLocalRevision(list);
          }
        } else if (previous.isSeries != list.isSeries ||
            previous.isPublic != list.isPublic ||
            !listEquals(previous.videoEventIds, list.videoEventIds)) {
          cubit.applyLocalRevision(list);
        }
      },
    );
    return const SeriesChipView();
  }
}

/// Renders the chip once [VideoSeriesCubit] has found the episode.
@visibleForTesting
class SeriesChipView extends StatelessWidget {
  @visibleForTesting
  const SeriesChipView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VideoSeriesCubit, VideoSeriesState>(
      builder: (context, state) => switch (state) {
        VideoSeriesEpisode() => _SeriesChipButton(episode: state),
        VideoSeriesLoading() || VideoSeriesNone() => const SizedBox.shrink(),
      },
    );
  }
}

class _SeriesChipButton extends StatelessWidget {
  const _SeriesChipButton({required this.episode});

  final VideoSeriesEpisode episode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final series = episode.series;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final episodeNumber = number.format(episode.episodeNumber);
    final episodeCount = number.format(episode.episodeCount);
    return Semantics(
      button: true,
      label: l10n.videoSeriesChipSemanticLabel(
        series.name,
        episodeNumber,
        episodeCount,
      ),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _open(context),
        child: Padding(
          // The chip is 28 tall; this makes the tap target 48.
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: VineTheme.scrim65,
              shape: StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(10, 6, 8, 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  const ShadowedDivineIcon(
                    shadows: [],
                    icon: .listNumbers,
                    size: 16,
                    color: VineTheme.whiteText,
                  ),
                  Flexible(
                    child: Text(
                      series.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VineTheme.labelMediumFont(
                        color: VineTheme.whiteText,
                      ),
                    ),
                  ),
                  Text(
                    l10n.videoSeriesChipEpisode(episodeNumber, episodeCount),
                    maxLines: 1,
                    style: VineTheme.labelMediumFont(
                      color: VineTheme.onSurfaceVariant,
                    ),
                  ),
                  ShadowedDivineIcon(
                    shadows: const [],
                    icon: isRtl ? .caretLeft : .caretRight,
                    size: 14,
                    color: VineTheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _open(BuildContext context) {
    final series = episode.series;
    runDetached(
      CuratedListByAuthorRouteData(
        pubkey: episode.authorPubkey,
        listId: series.id,
        play: '${episode.listPosition}',
        $extra: CuratedListRouteExtra(listName: series.name, list: series),
      ).push<void>(context),
      'open series',
      logName: 'SeriesChip',
      category: LogCategory.ui,
    );
  }
}
