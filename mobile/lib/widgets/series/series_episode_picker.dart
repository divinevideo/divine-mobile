// ABOUTME: The grid of a creator's published videos that adds them to one of
// ABOUTME: their series, shared by the Add episodes screen and New series sheet.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/profile/profile_videos_load_failed.dart';

/// Provides the [SeriesEpisodePickerCubit] for the series [listId] of
/// [ownerPubkey], and the owner's [ProfileFeedCubit], above [child].
///
/// While the lists load, when they fail, or when the series cannot take
/// episodes, shows [messageBuilder]'s frame around a message instead.
class SeriesEpisodePickerScope extends ConsumerWidget {
  const SeriesEpisodePickerScope({
    required this.ownerPubkey,
    required this.listId,
    required this.messageBuilder,
    required this.child,
    super.key,
  });

  /// The signed-in account's pubkey, as lowercase hex.
  final String ownerPubkey;

  /// The series' d-tag.
  final String listId;

  /// Frames what is shown in place of [child].
  final Widget Function(BuildContext context, Widget message) messageBuilder;

  /// The picker, over the two cubits.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(curatedListsStateProvider);
    if (!lists.hasValue) {
      if (lists.hasError) {
        return messageBuilder(
          context,
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SeriesEpisodePickerMessage(context.l10n.listErrorLoading),
              DivineButton(
                label: context.l10n.commonRetry,
                onPressed: () => ref.invalidate(curatedListsStateProvider),
              ),
            ],
          ),
        );
      }
      return messageBuilder(context, const BrandedLoadingIndicator());
    }
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final tagPublisher = ref.watch(videoSeriesTagPublisherProvider);
    final canAdd = ref.watch(canPostIntoSeriesProvider);
    final series = service?.getListById('$ownerPubkey:$listId');
    if (service == null ||
        series == null ||
        !canAdd ||
        !series.isSeries ||
        !series.isPublic ||
        !service.isOwnedList(series.authorScopedId)) {
      return messageBuilder(
        context,
        SeriesEpisodePickerMessage(context.l10n.routeInvalidListId),
      );
    }
    return ProfileFeedScope(
      userIdHex: ownerPubkey,
      child: BlocProvider<SeriesEpisodePickerCubit>(
        key: ValueKey((service, tagPublisher, series.authorScopedId)),
        create: (_) => SeriesEpisodePickerCubit(
          service: service,
          tagPublisher: tagPublisher,
          seriesId: series.authorScopedId,
        ),
        child: child,
      ),
    );
  }
}

/// The owner's videos that can become episodes, picked by tapping them,
/// over the nearest [SeriesEpisodePickerCubit] and [ProfileFeedCubit].
class SeriesEpisodePickerGrid extends StatelessWidget {
  const SeriesEpisodePickerGrid({super.key});

  @override
  Widget build(BuildContext context) =>
      const _LoadMoreUntilFilled(child: _Body());
}

/// Asks the feed for its next page while too few videos on the loaded ones
/// can be picked: a page whose videos are all in the series already shows
/// nothing to scroll, and scrolling is what loads the next one.
class _LoadMoreUntilFilled extends StatelessWidget {
  const _LoadMoreUntilFilled({required this.child});

  /// Enough tiles to overflow a tall phone in two columns.
  static const _enough = 12;

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      BlocListener<ProfileFeedCubit, ProfileFeedState>(
        listener: (context, feed) {
          final picker = context.read<SeriesEpisodePickerCubit>();
          picker.refreshSelectedRevisions(feed.videos);
          if (feed.hasMoreContent &&
              !feed.isLoadingMore &&
              !feed.isLoadingVideos &&
              !feed.hasLoadMoreError &&
              picker.candidatesAmong(feed.videos).length < _enough) {
            context.read<ProfileFeedCubit>().add(
              const ProfileFeedLoadMoreRequested(),
            );
          }
        },
        child: child,
      );
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final feedCubit = context.watch<ProfileFeedCubit>();
    final feed = feedCubit.state;
    void loadMore() => feedCubit.add(const ProfileFeedLoadMoreRequested());

    final picker = context.watch<SeriesEpisodePickerCubit>();
    final videos = picker.candidatesAmong(feed.videos);
    if (videos.isEmpty) {
      if (feed.status == ProfileFeedStatus.failure) {
        return const ProfileVideosLoadFailed(isOwnProfile: true);
      }
      if (feed.hasLoadMoreError && !feed.isLoadingVideos) {
        return ProfileVideosLoadFailed(isOwnProfile: true, onRetry: loadMore);
      }
      final loading =
          feed.isLoadingVideos || feed.isLoadingMore || feed.hasMoreContent;
      return Center(
        child: loading
            ? const BrandedLoadingIndicator()
            : SeriesEpisodePickerMessage(context.l10n.seriesAddEpisodesEmpty),
      );
    }
    final selected = picker.state.selectedCoordinates;
    return ComposableVideoGrid(
      videos: videos,
      useMasonryLayout: true,
      padding: const EdgeInsets.only(bottom: 4),
      selectedVideoIds: {
        for (final video in videos)
          if (selected.contains(video.addressableId)) video.id,
      },
      episodeNumberOf: picker.episodeNumberOf,
      headerSlivers: [
        const SliverToBoxAdapter(child: _Hint()),
        if (feed.hasLoadMoreError)
          SliverToBoxAdapter(
            child: Center(
              child: DivineButton(
                label: context.l10n.profileVideosLoadFailedRetry,
                type: DivineButtonType.secondary,
                size: DivineButtonSize.small,
                onPressed: loadMore,
              ),
            ),
          ),
      ],
      onVideoTap: (videos, index, _) => picker.toggle(videos[index]),
      hasMoreContent: feed.hasMoreContent && !feed.hasLoadMoreError,
      isLoadingMore: feed.isLoadingMore,
      onLoadMore: () async => loadMore(),
      emptyBuilder: () =>
          SeriesEpisodePickerMessage(context.l10n.seriesAddEpisodesEmpty),
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
    child: Text(
      context.l10n.seriesAddEpisodesHint,
      style: VineTheme.bodyMediumFont(
        color: context.vineColors.onSurfaceVariant,
      ),
    ),
  );
}

/// Adds the picked videos, asking first when that takes any out of another
/// series.
class SeriesEpisodePickerAddBar extends StatelessWidget {
  const SeriesEpisodePickerAddBar({super.key});

  @override
  Widget build(BuildContext context) {
    final (count, status) = context.select(
      (SeriesEpisodePickerCubit cubit) =>
          (cubit.state.selected.length, cubit.state.status),
    );
    final adding = status == SeriesEpisodePickerStatus.adding;
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: DivineButton(
        label: count == 0
            ? context.l10n.seriesAddEpisodesAction
            : context.l10n.seriesAddEpisodesButton(count),
        expanded: true,
        isLoading: adding,
        onPressed: count == 0 || adding ? null : () => _add(context),
      ),
    );
  }

  static Future<void> _add(BuildContext context) async {
    final cubit = context.read<SeriesEpisodePickerCubit>();
    final moves = cubit.movesToConfirm;
    if (moves.isNotEmpty) {
      final navigator = Navigator.of(context, rootNavigator: true);
      final confirmed = await VineBottomSheetPrompt.show<bool>(
        context: context,
        sticker: .alert,
        title: context.l10n.seriesMoveEpisodesTitle,
        subtitle: context.l10n.seriesMoveEpisodesBody(moves.length),
        primaryButtonText: context.l10n.seriesMoveEpisodesAction,
        onPrimaryPressed: () => navigator.pop(true),
        secondaryButtonText: context.l10n.commonCancel,
        onSecondaryPressed: () => navigator.pop(false),
      );
      if (confirmed != true || cubit.isClosed) return;
    }
    await cubit.addSelected(confirmedMoves: moves);
  }
}

/// A centered line of text in place of the grid.
class SeriesEpisodePickerMessage extends StatelessWidget {
  const SeriesEpisodePickerMessage(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: VineTheme.bodyLargeFont(
          color: context.vineColors.onSurfaceVariant,
        ),
      ),
    ),
  );
}
