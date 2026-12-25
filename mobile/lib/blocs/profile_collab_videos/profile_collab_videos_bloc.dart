// ABOUTME: BLoC for managing profile collab videos grid
// ABOUTME: Fetches Funnelcake-confirmed collaborator videos for a profile

import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:cache_sync/cache_sync.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_page_size.dart';
import 'package:openvine/blocs/profile_shared/profile_tab_sync_completion.dart';
import 'package:openvine/blocs/profile_shared/profile_video_snapshot.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'profile_collab_videos_event.dart';
part 'profile_collab_videos_state.dart';

/// BLoC for managing profile collab videos.
///
/// Fetches videos from Funnelcake's confirmed collaborator edge endpoint
/// (`GET /api/users/{pubkey}/collabs`). Raw relay p-tags are not confirmation:
/// they can represent pending invites or generic mentions, so the profile
/// collabs tab trusts the repository's confirmed read path instead of
/// re-confirming from event tags.
class ProfileCollabVideosBloc
    extends Bloc<ProfileCollabVideosEvent, ProfileCollabVideosState> {
  ProfileCollabVideosBloc({
    required VideosRepository videosRepository,
    required String targetUserPubkey,
    required Stream<String> removedVideoIds,
    required bool Function(VideoEvent video) deletedVideoFilter,
  }) : _videosRepository = videosRepository,
       _targetUserPubkey = targetUserPubkey,
       _deletedVideoFilter = deletedVideoFilter,
       super(const ProfileCollabVideosState()) {
    on<ProfileCollabVideosFetchRequested>(
      _onFetchRequested,
      // Sequential, not droppable: a dropped event never reaches the handler,
      // so nothing would complete its completer and pull-to-refresh would spin
      // forever. Rapid fetches queue instead of coalescing.
      transformer: sequential(),
    );
    on<ProfileCollabVideosLoadMoreRequested>(_onLoadMoreRequested);
    on<ProfileCollabVideosVideoRemoved>(
      _onVideoRemoved,
      transformer: sequential(),
    );
    _removedVideoIdsSubscription = removedVideoIds.listen((videoId) {
      if (isClosed) return;
      add(ProfileCollabVideosVideoRemoved(videoId));
    });
  }

  final VideosRepository _videosRepository;
  final String _targetUserPubkey;
  late final StreamSubscription<String> _removedVideoIdsSubscription;
  final bool Function(VideoEvent video) _deletedVideoFilter;

  /// Cache key for this profile's collab-videos snapshot.
  String get _cacheKey => '$_targetUserPubkey:profile_collab_videos';

  /// Handle fetch request using stale-while-revalidate backed by [CacheSync].
  ///
  /// On reopen the persisted snapshot is served immediately and only the first
  /// page is fetched. The rest of the snapshot stays until the viewer loads the
  /// pages that replace it, see [_withPage].
  ///
  /// [ProfileCollabVideosFetchRequested.completer] fires only once all of that
  /// is done, snapshot write included, so a refresh waiter is released exactly
  /// when the bloc is free to take the next fetch.
  Future<void> _onFetchRequested(
    ProfileCollabVideosFetchRequested event,
    Emitter<ProfileCollabVideosState> emit,
  ) async {
    try {
      await _fetchAndRevalidate(emit);
    } finally {
      completeProfileTabSync(event.completer);
    }
  }

  Future<void> _fetchAndRevalidate(
    Emitter<ProfileCollabVideosState> emit,
  ) async {
    // Flag the revalidation whenever a settled result is on screen — an empty
    // one included — so the sticky cache-revalidation bar runs for the whole
    // re-sync, matching the liked/reposted/saved tabs.
    if (state.status != ProfileCollabVideosStatus.initial &&
        !state.isRefreshing) {
      emit(state.copyWith(isRefreshing: true));
    }

    final cached = state.videos.isEmpty ? await _readCachedSnapshot() : null;
    if (isClosed) return;
    if (cached != null && cached.videos.isNotEmpty) {
      emit(
        state.copyWith(
          status: ProfileCollabVideosStatus.success,
          videos: cached.videos,
          hasMoreContent: cached.hasMoreContent,
          isRefreshing: true,
        ),
      );
    }

    try {
      await _loadFirstPage(emit);
    } catch (e, stackTrace) {
      Log.error(
        'ProfileCollabVideosBloc: Failed to fetch collab videos - $e',
        name: 'ProfileCollabVideosBloc',
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      if (isClosed) return;
      if (state.videos.isNotEmpty) {
        emit(state.copyWith(isRefreshing: false));
        return;
      }
      // Clearing the flag is what lets the refresh settle: an empty grid now
      // enters here with isRefreshing on, and the tab bar waits for it to
      // drop.
      emit(
        state.copyWith(
          status: ProfileCollabVideosStatus.failure,
          isRefreshing: false,
        ),
      );
    }
  }

  /// Fetches the first page, from which paging goes on again.
  ///
  /// A settled-empty grid re-syncs through here too. Tearing it down for the
  /// full-tab spinner would flash the tab on every pull-to-refresh, so the
  /// loading state is only emitted when there is no settled result to keep. A
  /// failure screen is still replaced by the spinner — an explicit retry should
  /// look like one.
  Future<void> _loadFirstPage(Emitter<ProfileCollabVideosState> emit) async {
    if (state.status != ProfileCollabVideosStatus.success) {
      emit(state.copyWith(status: ProfileCollabVideosStatus.loading));
    }

    final page = await _videosRepository.getCollabVideos(
      taggedPubkey: _targetUserPubkey,
      limit: ProfileTabPagination.pageSize,
    );
    if (isClosed) return;

    final held = state.videos;
    final next = _withPage(page, listed: const [], rest: held);
    final unchanged =
        held.isNotEmpty && listEquals(_ids(next.videos), _ids(held));
    emit(next.copyWith(videos: unchanged ? held : null, isRefreshing: false));
    if (!unchanged) await _persistSnapshot();
  }

  /// The state once [page] is shown behind the [listed] videos, which the pages
  /// before it brought.
  ///
  /// The [rest] is from before the last refresh. The page replaces it up to the
  /// last video both have, and the last page replaces all of it. Paging again
  /// from the first page is what brings back a video that a changed list on the
  /// server had moved past the offset.
  ///
  /// The list also ends after too many pages in a row without a video;
  /// [emptyPages] counts those before this one. The rest then stays, because
  /// the pages did not get to it.
  ProfileCollabVideosState _withPage(
    ({List<VideoEvent> videos, int? nextOffset}) page, {
    required List<VideoEvent> listed,
    required List<VideoEvent> rest,
    int emptyPages = 0,
  }) {
    final kept = _stillAllowed(listed);
    final keys = kept.map(canonicalProfileFeedVideoKey).toSet();
    final added = _stillAllowed(page.videos)
        .where((v) => v.isSupportedOnCurrentPlatform)
        .where((v) => keys.add(canonicalProfileFeedVideoKey(v)))
        .toList();

    // By event id: an edited video has a new one, and a new place in the list.
    final addedIds = added.map((v) => v.id).toSet();
    final lastShared = rest.lastIndexWhere((v) => addedIds.contains(v.id));
    // A first page that does not reach the rest leaves unknown videos between.
    final leavesGap = listed.isEmpty && added.isNotEmpty && lastShared < 0;
    final hasNextPage = page.nextOffset != null;
    final emptyInARow = added.isEmpty ? emptyPages + 1 : 0;

    return state.copyWith(
      status: ProfileCollabVideosStatus.success,
      videos: [
        ...kept,
        ...added,
        if (hasNextPage && !leavesGap)
          ..._stillAllowed(
            rest.skip(lastShared + 1),
          ).where((v) => !keys.contains(canonicalProfileFeedVideoKey(v))),
      ],
      listedCount: kept.length + added.length,
      hasMoreContent:
          hasNextPage && emptyInARow < ProfileTabPagination.maxEmptyPages,
      nextOffset: page.nextOffset,
      emptyPages: emptyInARow,
    );
  }

  List<String> _ids(List<VideoEvent> videos) => [
    for (final video in videos) video.id,
  ];

  /// The [videos] that may still be shown.
  ///
  /// A video held from before can expire or be deleted, or its author blocked,
  /// since. A new page leaves such a video out, which does not take it off the
  /// list when the list ends before a page got past it.
  List<VideoEvent> _stillAllowed(Iterable<VideoEvent> videos) =>
      _videosRepository.applyContentPreferences(
        videos.where((v) => !v.isExpired && !_deletedVideoFilter(v)).toList(),
      );

  Future<ProfileVideoSnapshot?> _readCachedSnapshot() async {
    try {
      // Expired snapshots are served too; the sync revalidates right after.
      final entry = await CacheSync.readEntry<ProfileVideoSnapshot>(
        key: _cacheKey,
        fromJson: ProfileVideoSnapshot.fromJson,
      );
      return entry == null ? null : _filterSnapshot(entry.data);
    } on Object catch (e) {
      Log.warning(
        'ProfileCollabVideosBloc: Failed to read cached snapshot - $e',
        name: 'ProfileCollabVideosBloc',
        category: LogCategory.video,
      );
      return null;
    }
  }

  ProfileVideoSnapshot _filterSnapshot(
    ProfileVideoSnapshot snapshot,
  ) => ProfileVideoSnapshot(
    videos: _stillAllowed(snapshot.videos),
    nextBefore: snapshot.nextBefore,
    totalVideoCount: snapshot.totalVideoCount,
    hasMoreContent: snapshot.hasMoreContent,
  );

  Future<void> _persistSnapshot() async {
    try {
      await CacheSync.write<ProfileVideoSnapshot>(
        key: _cacheKey,
        value: ProfileVideoSnapshot.capped(
          videos: state.videos,
          // Paging starts over when the tab is opened again.
          nextBefore: null,
          totalVideoCount: null,
          hasMoreContent: state.hasMoreContent,
        ),
        toJson: (s) => s.toJson(),
      );
    } on Object catch (e) {
      Log.warning(
        'ProfileCollabVideosBloc: Failed to persist snapshot - $e',
        name: 'ProfileCollabVideosBloc',
        category: LogCategory.video,
      );
    }
  }

  /// Handle load more request - fetches the next page of collab videos.
  Future<void> _onLoadMoreRequested(
    ProfileCollabVideosLoadMoreRequested event,
    Emitter<ProfileCollabVideosState> emit,
  ) async {
    // Skip if not in success state, already loading, or no more content
    if (state.status != ProfileCollabVideosStatus.success ||
        state.isLoadingMore ||
        !state.hasMoreContent) {
      return;
    }

    Log.info(
      'ProfileCollabVideosBloc: Loading more collab videos '
      '(current: ${state.videos.length})',
      name: 'ProfileCollabVideosBloc',
      category: LogCategory.video,
    );

    emit(state.copyWith(isLoadingMore: true));

    try {
      final before = state;
      final page = await _videosRepository.getCollabVideos(
        taggedPubkey: _targetUserPubkey,
        limit: ProfileTabPagination.pageSize,
        offset: before.nextOffset ?? 0,
      );
      if (isClosed) return;
      // The videos before this page changed meanwhile, so it could leave a gap.
      if (state.nextOffset != before.nextOffset ||
          !listEquals(_ids(state.listedVideos), _ids(before.listedVideos))) {
        emit(state.copyWith(isLoadingMore: false));
        add(const ProfileCollabVideosLoadMoreRequested());
        return;
      }

      final last = state.videos.lastOrNull;
      emit(
        _withPage(
          page,
          listed: state.listedVideos,
          rest: state.videos.skip(state.listedCount).toList(),
          emptyPages: state.emptyPages,
        ).copyWith(isLoadingMore: false),
      );
      // Nothing new at the end, where the viewer is waiting.
      if (state.hasMoreContent && state.videos.lastOrNull?.id == last?.id) {
        add(const ProfileCollabVideosLoadMoreRequested());
      }
      Log.info(
        'ProfileCollabVideosBloc: Loaded a page of collab videos '
        '(total: ${state.videos.length})',
        name: 'ProfileCollabVideosBloc',
        category: LogCategory.video,
      );
      await _persistSnapshot();
    } catch (e) {
      Log.error(
        'ProfileCollabVideosBloc: Failed to load more collab videos - $e',
        name: 'ProfileCollabVideosBloc',
        category: LogCategory.video,
      );
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onVideoRemoved(
    ProfileCollabVideosVideoRemoved event,
    Emitter<ProfileCollabVideosState> emit,
  ) async {
    bool isKept(VideoEvent video) =>
        video.id != event.videoId && !_deletedVideoFilter(video);

    final videos = state.videos.where(isKept).toList();
    if (videos.length == state.videos.length) return;

    final listedCount = state.listedVideos.where(isKept).length;
    final offset = state.nextOffset;
    emit(
      state.copyWith(
        videos: videos,
        listedCount: listedCount,
        // The videos behind a removed one move up on the server.
        nextOffset: offset == null
            ? null
            : offset - (state.listedCount - listedCount),
      ),
    );
    await _persistSnapshot();
  }

  @override
  Future<void> close() async {
    final removedVideoIdsCancelled = _removedVideoIdsSubscription.cancel();
    await super.close();
    await removedVideoIdsCancelled;
  }
}
