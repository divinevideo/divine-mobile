// ABOUTME: Full-screen picker that adds a creator's published videos to one of
// ABOUTME: their series, in the order they are tapped (#11408).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/profile/profile_videos_load_failed.dart';

const String _logName = 'AddSeriesEpisodesScreen';

/// Lets the owner of a series add videos they already published to it.
///
/// Pops with how many videos were added, or null when none was.
class AddSeriesEpisodesScreen extends ConsumerWidget {
  const AddSeriesEpisodesScreen({
    required this.ownerPubkey,
    required this.listId,
    super.key,
  });

  /// GoRouter name for this route.
  static const routeName = 'seriesAddEpisodes';

  /// The signed-in account's pubkey, as lowercase hex.
  final String ownerPubkey;

  /// The series' d-tag.
  final String listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(curatedListsStateProvider);
    if (!lists.hasValue) {
      if (lists.hasError) {
        return _MessageScaffold(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Message(context.l10n.listErrorLoading),
              DivineButton(
                label: context.l10n.commonRetry,
                onPressed: () => ref.invalidate(curatedListsStateProvider),
              ),
            ],
          ),
        );
      }
      return const _MessageScaffold(child: BrandedLoadingIndicator());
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
      return _MessageScaffold(
        child: _Message(context.l10n.routeInvalidListId),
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
        child: const AddSeriesEpisodesView(),
      ),
    );
  }
}

/// The picker, over the nearest [SeriesEpisodePickerCubit] and the
/// [ProfileFeedCubit] of the series' owner.
class AddSeriesEpisodesView extends StatelessWidget {
  @visibleForTesting
  const AddSeriesEpisodesView({super.key});

  @override
  Widget build(BuildContext context) {
    final (adding, added) = context.select(
      (SeriesEpisodePickerCubit cubit) => (
        cubit.state.status == SeriesEpisodePickerStatus.adding,
        cubit.state.addedCount,
      ),
    );
    return BlocListener<SeriesEpisodePickerCubit, SeriesEpisodePickerState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: _onStatusChanged,
      // Leaving mid-add would drop its outcome while the publishes go on, and
      // a system back would leave without the count of the videos added.
      child: PopScope<int>(
        canPop: !adding && added == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _leave(context);
        },
        child: Scaffold(
          backgroundColor: context.vineColors.nav,
          appBar: DiVineAppBar(
            title: context.l10n.seriesAddEpisodesAction,
            showBackButton: true,
            backButtonSemanticLabel: context.l10n.commonBack,
            onBackPressed: () => _leave(context),
          ),
          body: AbsorbPointer(
            absorbing: adding,
            child: const _LoadMoreUntilFilled(child: _Body()),
          ),
          bottomNavigationBar: const _AddBar(),
        ),
      ),
    );
  }

  static void _onStatusChanged(
    BuildContext context,
    SeriesEpisodePickerState state,
  ) {
    switch (state.status) {
      case SeriesEpisodePickerStatus.selecting ||
          SeriesEpisodePickerStatus.adding:
        break;
      case SeriesEpisodePickerStatus.success:
        _leave(context);
      case SeriesEpisodePickerStatus.failure:
        final message = context.l10n.seriesAddEpisodesFailure(
          state.selected.length,
        );
        announceDetached(
          context,
          message,
          description: 'announce episodes that were not added',
          logName: _logName,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(message, error: true),
        );
    }
  }

  static void _leave(BuildContext context) {
    final state = context.read<SeriesEpisodePickerCubit>().state;
    if (state.status == SeriesEpisodePickerStatus.adding) return;
    // A link or a web reload opens this as the only page.
    if (context.canPop()) {
      context.pop(state.addedCount == 0 ? null : state.addedCount);
    } else {
      context.safePop();
    }
  }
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
            : _Message(context.l10n.seriesAddEpisodesEmpty),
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
      emptyBuilder: () => _Message(context.l10n.seriesAddEpisodesEmpty),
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
class _AddBar extends StatelessWidget {
  const _AddBar();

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

class _Message extends StatelessWidget {
  const _Message(this.text);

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

class _MessageScaffold extends StatelessWidget {
  const _MessageScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.vineColors.nav,
    appBar: DiVineAppBar(
      title: context.l10n.seriesAddEpisodesAction,
      showBackButton: true,
      backButtonSemanticLabel: context.l10n.commonBack,
      onBackPressed: context.safePop,
    ),
    body: Center(child: child),
  );
}
