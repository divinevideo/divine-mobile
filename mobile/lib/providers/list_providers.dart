// ABOUTME: Riverpod providers for user lists (kind 30000) and curated video lists (kind 30005)
// ABOUTME: Manages list state and provides reactive updates for the Lists tab

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show Provider, ProviderListenableSelect;
import 'package:flutter_riverpod/misc.dart' show ProviderFamily;
import 'package:models/models.dart';
import 'package:nostr_sdk/aid.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/video_event_service.dart'
    show VideoEventService;
import 'package:openvine/utils/curated_lists_snapshot.dart';
import 'package:openvine/utils/list_video_order.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'list_providers.g.dart';

/// Checks whether a resolved video is eligible for automatic list playback.
/// Waits for the same broken-video tracker used by the fullscreen feed.
final curatedListPlaybackEligibilityProvider =
    Provider<bool Function(VideoEvent)>((ref) {
      final tracker = ref.watch(brokenVideoTrackerProvider);
      if (tracker.isLoading) return (_) => false;
      final cache = kIsWeb ? null : ref.watch(mediaCacheProvider);
      return (video) =>
          tracker.value?.isVideoBroken(video.id) != true &&
          (video.videoUrl?.trim().isNotEmpty == true ||
              cache?.getCachedFileSync(video.id) != null);
    });

/// Provider for videos in a specific curated list
@riverpod
Future<List<String>> curatedListVideos(Ref ref, String listId) async {
  final service = ref.read(curatedListsStateProvider.notifier).service;
  final list = service?.getListById(listId);

  if (list == null) {
    return [];
  }

  // Return video IDs in the order specified by the list's playOrder setting
  return service?.getOrderedVideoIds(listId) ?? [];
}

/// Provider reads that stop once the owning provider is torn down.
///
/// An `async*` provider body does not start until the returned stream is
/// listened to, and it keeps running for a moment after Riverpod tears the
/// provider down — so any `Ref` touched across one of its `await`s can land on
/// a dead `Ref` and throw "Cannot use the Ref … after it has been disposed"
/// (#6274, #7294). Bundling the reads here keeps the `async*` helpers below
/// free of `Ref` entirely.
///
/// The flag cannot be replaced by `ref.mounted`: `invalidateSelf` runs
/// `onDispose` immediately but only *schedules* the rebuild, so `ref.mounted`
/// still reports `true` while the old body is running against a `Ref` that is
/// already being torn down. Pull-to-refresh takes exactly that path, and the
/// two disposal tests in `list_providers_test.dart` fail against `ref.mounted`.
///
/// A `null` return means the body abandons its work rather than fetching on
/// behalf of something nobody is listening to any more.
class _LiveDeps {
  _LiveDeps(this._ref, {required Object list})
    : _onScreen = _ref.watch(_listOnScreenProvider(list)) {
    _ref.onDispose(() => _torndown = true);
  }

  final Ref _ref;
  final _ListOnScreen _onScreen;
  bool _torndown = false;

  /// What the previous read of the same [videoRefs] showed last.
  List<VideoEvent> shownFor(List<String> videoRefs) =>
      listEquals(_onScreen.videoRefs, videoRefs) ? _onScreen.videos : const [];

  /// Remembers [videos] for the next read, and returns them.
  List<VideoEvent> show(List<String> videoRefs, List<VideoEvent> videos) {
    if (!_torndown) {
      _onScreen
        ..videoRefs = videoRefs
        ..videos = videos;
    }
    return videos;
  }

  VideoEventService? get videoEventService =>
      _torndown ? null : _ref.read(videoEventServiceProvider);

  VideosRepository? get videosRepository =>
      _torndown ? null : _ref.read(videosRepositoryProvider);

  /// Whether the viewer never sees videos by [pubkey], whatever copy is read.
  bool isAuthorBlocked(String pubkey) =>
      !_torndown &&
      _ref
          .read(contentBlocklistRepositoryProvider)
          .shouldFilterFromFeeds(pubkey);

  void settleVideoEventsByIds(List<String> videoIds) {
    if (_torndown) return;
    _ref.read(videoEventsByIdsSettledProvider(videoIds).notifier).settle();
  }
}

/// What a list provider showed last. A provider cannot read its own previous
/// value, and the next read needs it: videos on screen stay there while it
/// runs, unless they are hidden now.
class _ListOnScreen {
  List<String> videoRefs = const [];
  List<VideoEvent> videos = const [];
}

/// Keyed by the list provider, which keeps it alive from one read to the next.
final ProviderFamily<_ListOnScreen, Object> _listOnScreenProvider = Provider
    .autoDispose
    .family<_ListOnScreen, Object>((ref, list) => _ListOnScreen());

/// Re-runs the calling provider when what the viewer may see changes.
///
/// A broad block change (account switch / identity adoption, relay-synced
/// blocked-by-others, mute-list recovery) emits no granular removed-id signal,
/// so watching the version is the only way a loaded list drops a newly blocked
/// author without a manual refresh (#5104). The video settings and the content
/// filters need the same (#12472). Not the repository, which also follows
/// them: finishing sign-in replaces it too, and no list has to be read again
/// for that.
void _watchVideoVisibility(Ref ref) {
  ref
    ..watch(blocklistVersionProvider)
    ..watch(divineHostFilterVersionProvider)
    ..watch(videoProvenanceFilterVersionProvider)
    ..watch(contentFilterVersionProvider);
}

/// Riverpod's default retries a failed provider ten times with backoff, and
/// every attempt here is a relay query with its own timeout — the viewer
/// would sit on a spinner for minutes. While it retries the state is loading
/// that carries the error, so a screen never reaches its retry view. A failed
/// read surfaces at once instead, with a retry the viewer drives.
Duration? _noAutomaticRetry(int retryCount, Object error) => null;

/// Provider for the videos published by the members of a user list.
///
/// The members' newest videos come from
/// [VideosRepository.watchVideosByAuthors]: Funnelcake's as soon as they
/// arrive, then the relays' merged in. A read that fails before anything
/// showed surfaces the error at once, with no automatic retry, so a network
/// failure never reads as "no videos yet" or as endless loading.
///
/// It re-runs when the blocklist changes, as the other list providers here
/// do (#5104), and when the repository is rebuilt for a filter change or an
/// account switch.
///
/// Equal member sets reuse the same feed across cache decoding and metadata
/// changes without mutating the caller's roster.
UserListMemberVideosByRosterProvider userListMemberVideosProvider(
  List<String> pubkeys,
) {
  final members = pubkeys.toSet().toList()..sort();
  return userListMemberVideosByRosterProvider(jsonEncode(members));
}

/// The feed behind [userListMemberVideosProvider], keyed by its roster.
@Riverpod(retry: _noAutomaticRetry)
Stream<List<VideoEvent>> userListMemberVideosByRoster(
  Ref ref,
  String rosterKey,
) {
  final pubkeys = (jsonDecode(rosterKey) as List<dynamic>).cast<String>();
  ref.watch(blocklistVersionProvider);
  return ref
      .watch(videosRepositoryProvider)
      .watchVideosByAuthors(authorPubkeys: pubkeys);
}

/// Provider that fetches a public curated list (kind 30005) by author +
/// d-tag for the `/list/:pubkey/:listId` universal-link route.
///
/// Unlike [curatedListVideos], this does not require the list to be in
/// local storage — it resolves from cache + relays, so deep links to lists
/// the user has never seen still work. Returns `null` when no matching
/// list event exists.
@riverpod
Future<CuratedList?> publicCuratedList(
  Ref ref, {
  required String authorPubkey,
  required String listId,
}) async {
  // Depend on the notifier (stable across state emissions), not the state:
  // CuratedListsState re-emits on every CuratedListService.notifyListeners
  // (background relay sync, list add/remove), and watching the state future
  // would re-run this fetch — resetting the deep-link screen to loading —
  // on every one of those emissions.
  final notifier = ref.watch(curatedListsStateProvider.notifier);
  // One-shot await so the service exists on cold-start deep links;
  // deliberately read, not watch (see above).
  await ref.read(curatedListsStateProvider.future);
  final service = notifier.service;
  return service?.fetchPublicList(authorPubkey: authorPubkey, listId: listId);
}

/// The viewer's own video lists with card-fan thumbnails resolved.
///
/// The profile's My Lists gallery renders instantly from the service's
/// lists (placeholder fans) and swaps to these enriched copies when the
/// resolver returns.
@riverpod
Future<List<CuratedList>> myListsWithThumbnails(Ref ref) async {
  var disposed = false;
  ref.onDispose(() => disposed = true);
  final notifier = ref.watch(curatedListsStateProvider.notifier);
  final repository = ref.watch(curatedListRepositoryProvider);
  // The repository keeps its subscription stream stable across policy changes;
  // this consumer still retires loaded and in-flight preview snapshots.
  final policy = ref.watch(curatedListThumbnailFilterProvider);
  final previewRefresh = ref.watch(curatedListThumbnailRefreshProvider);
  final policyInitialized = ref.watch(
    curatedListThumbnailPolicyInitializedProvider.future,
  );
  final authService = ref.watch(authServiceProvider);
  final owner = authService.currentPublicKeyHex;
  // Service rebuilds retain the notifier, so its construction dependencies
  // must also invalidate a pending thumbnail pass.
  ref.watch(currentAuthStateProvider);
  ref.watch(nostrServiceProvider);
  ref.watch(sharedPreferencesProvider);
  final selectedFuture = ref.watch(
    curatedListsStateProvider.selectAsync((_) {
      final service = notifier.service;
      return (
        service: service,
        snapshot: CuratedListsSnapshot(
          service?.myLists ?? const <CuratedList>[],
        ),
      );
    }),
  );
  final (selected, _) = await (selectedFuture, policyInitialized).wait;
  bool isCurrent() =>
      !disposed &&
      ref.mounted &&
      identical(notifier.service, selected.service) &&
      authService.currentPublicKeyHex == owner &&
      identical(ref.read(curatedListThumbnailFilterProvider), policy) &&
      identical(ref.read(curatedListThumbnailRefreshProvider), previewRefresh);
  if (!isCurrent()) return const <CuratedList>[];
  final lists = selected.snapshot.lists;
  if (lists.isEmpty) return lists;
  final resolved = await repository.resolveListThumbnails(lists);
  return isCurrent() ? resolved : const <CuratedList>[];
}

/// Resolves a discovered public people list by author + d-tag from relays.
///
/// The owner-scoped [PeopleListsBloc] only holds the viewer's own lists, so
/// discovery cards and deep links to someone else's list resolve through
/// this instead.
@Riverpod(retry: _noAutomaticRetry)
Future<UserList?> publicPeopleList(
  Ref ref, {
  required String ownerPubkey,
  required String listId,
}) {
  final repository = ref.watch(peopleListsRepositoryProvider);
  return repository.fetchPublicList(ownerPubkey: ownerPubkey, listId: listId);
}

/// The stored list [listId], or null when none is known here.
CuratedList? _storedList(Ref ref, String listId) =>
    ref.read(curatedListsStateProvider.notifier).service?.getListById(listId);

/// The signed-in account, or null while it is unknown or signed out.
String? _viewer(Ref ref) =>
    ref.watch(nostrSessionProvider.select((session) => session.signedInPubkey));

/// Whether [videoRefs] of the stored [list] are read from the relays alone.
///
/// A private list's decrypted contents must not reach Funnelcake as one
/// request. A public list's may, and only Funnelcake marks an archived Vine.
bool _relaysOnly(
  CuratedList? list,
  List<String> videoRefs, {
  required String? viewer,
}) => list == null || !list.publiclyNames(videoRefs, viewer: viewer);

/// The videos of a curated list held in local storage (the viewer's own lists
/// and the ones they follow), as [_listVideos] reads them. [_relaysOnly] says
/// when that is from the relays alone.
///
/// For a series it reads only the episodes
/// ([CuratedList.seriesEpisodes]), so another entry on it never
/// shows, not even while it resolves before any episode.
///
/// `Ref` is either read synchronously in `build` or guarded by [_LiveDeps] —
/// this provider is the one that matters most, because
/// `curated_list_feed_screen` calls
/// `ref.invalidate(curatedListVideoEventsProvider(listId))` on pull-to-refresh,
/// which disposes the previous build while it is still awaiting its reads.
@riverpod
Stream<List<VideoEvent>> curatedListVideoEvents(Ref ref, String listId) {
  _watchVideoVisibility(ref);

  return _curatedListVideoEvents(
    listId: listId,
    list: _storedList(ref, listId),
    viewer: _viewer(ref),
    // Watched (not awaited) here so the dependency is registered during build;
    // the future itself is awaited inside the helper below.
    videoIdsFuture: ref.watch(curatedListVideosProvider(listId).future),
    live: _LiveDeps(ref, list: curatedListVideoEventsProvider(listId)),
  );
}

Stream<List<VideoEvent>> _curatedListVideoEvents({
  required String listId,
  required CuratedList? list,
  required String? viewer,
  required Future<List<String>> videoIdsFuture,
  required _LiveDeps live,
}) async* {
  Log.info(
    '📋 Fetching videos for curated list: $listId',
    name: 'CuratedListVideoEvents',
    category: LogCategory.video,
  );
  final videoRefs = await videoIdsFuture;
  final orderedRefs = list == null || !list.isSeries
      ? videoRefs
      : () {
          final present = videoRefs.toSet();
          return [
            for (final episode in list.seriesEpisodes)
              if (present.contains(episode)) episode,
          ];
        }();
  yield* _listVideos(
    videoRefs: orderedRefs,
    live: live,
    logName: 'CuratedListVideoEvents',
    relayOnly: _relaysOnly(list, orderedRefs, viewer: viewer),
  );
}

/// The videos a list names, for a discovered list that is not in local
/// storage, as [_listVideos] reads them.
///
/// The body is a plain function, and the reads it needs after an `await` go
/// through [_LiveDeps] — see there for why an `async*` body cannot touch `Ref`.
@riverpod
Stream<List<VideoEvent>> videoEventsByIds(Ref ref, List<String> videoIds) {
  _watchVideoVisibility(ref);
  // Lives as long as this read, so a screen that asks after it ended knows.
  ref.listen(videoEventsByIdsSettledProvider(videoIds), (_, _) {});

  return _videoEventsByIds(
    videoIds,
    _LiveDeps(ref, list: videoEventsByIdsProvider(videoIds)),
    logName: 'VideoEventsByIds',
  );
}

Stream<List<VideoEvent>> _videoEventsByIds(
  List<String> videoIds,
  _LiveDeps live, {
  required String logName,
  bool relayOnly = false,
}) async* {
  yield* _listVideos(
    videoRefs: videoIds,
    live: live,
    logName: logName,
    relayOnly: relayOnly,
  );
  live.settleVideoEventsByIds(videoIds);
}

/// The videos of some items of the stored list [listId], as [_listVideos]
/// reads them. [_relaysOnly] says when that is from the relays alone.
///
/// [videoEventsByIdsSettledProvider] tells when the read has finished, as it
/// does for [videoEventsByIds].
@riverpod
Stream<List<VideoEvent>> storedListVideoEventsByIds(
  Ref ref,
  String listId,
  List<String> videoIds,
) {
  _watchVideoVisibility(ref);
  ref.listen(videoEventsByIdsSettledProvider(videoIds), (_, _) {});

  return _videoEventsByIds(
    videoIds,
    _LiveDeps(ref, list: storedListVideoEventsByIdsProvider(listId, videoIds)),
    logName: 'StoredListVideoEventsByIds',
    relayOnly: _relaysOnly(
      _storedList(ref, listId),
      videoIds,
      viewer: _viewer(ref),
    ),
  );
}

/// Whether [videoEventsByIds] has finished reading these ids, so a video it
/// has not shown is not coming. The stream itself cannot tell: a read that
/// fails after a first paint keeps what is shown and surfaces no error.
@riverpod
class VideoEventsByIdsSettled extends _$VideoEventsByIdsSettled {
  @override
  bool build(List<String> videoIds) {
    // The read starts over when these change, so it is unsettled again.
    _watchVideoVisibility(ref);
    return false;
  }

  void settle() => state = true;
}

/// The videos [videoRefs] names (64-hex event ids and `kind:pubkey:d-tag`
/// coordinates) in the list's order, those the feed pool already holds
/// first.
///
/// Pooled videos show at once. So do those the list showed before it was read
/// again, unless they are hidden now; one the read no longer finds leaves the
/// list when the read ends. The rest come from
/// [VideosRepository.watchVideosForList]: Funnelcake first, the relays for
/// what it does not hold, or the relays alone when [relayOnly] is set, and
/// are added to the pool. Every emission is put back into the list's order
/// (#8105), whatever order the pool and the read return them in. The
/// viewer's feed-shape preference does not apply, because the list's author
/// chose these videos; blocked authors, the viewer's video settings and the
/// content filters do. A reference of any other shape is skipped.
///
/// A list can name an old event id and the current coordinate of the same
/// video, so revisions share a tile: the newest is shown, at the earliest
/// position that names any of them. Older Divine lists used 34236 for
/// regular-length addressable videos, so a 34235 video with the same author
/// and d-tag, pooled or shown before, stands in for a 34236 coordinate until
/// the read finds the exact address with media.
///
/// A hidden pooled video is read again, unless its author is blocked: only the
/// server's copy of an archived Vine carries the mark that lets it pass the
/// camera-verified setting. Its label needs that mark too, so a pooled Vine
/// that shows without it is also read again, unless [relayOnly] is set. Any
/// publisher can leave out the `platform` tag, so an old date is enough for
/// that. Such a read also brings the moderation labels, which a pooled copy
/// lacks as well and which can take its tile away.
///
/// With [relayOnly] the server is not asked, so a Vine without that mark
/// counts by its own tag and date ([VideoEvent.withArchiveClaim]). That holds
/// for this list alone: the pool gets the copy without the claim, so a public
/// list still asks the server.
///
/// A read that fails with an [Exception] after the list showed videos keeps
/// those still allowed; one that fails with nothing shown surfaces the error.
/// An [Error] is a bug and always surfaces.
Stream<List<VideoEvent>> _listVideos({
  required List<String> videoRefs,
  required _LiveDeps live,
  required String logName,
  bool relayOnly = false,
}) async* {
  if (videoRefs.isEmpty) {
    yield const [];
    return;
  }

  // Null means the provider was disposed while this body was suspended —
  // abandon the fetch instead of reading a dead Ref (#7294).
  final videoEventService = live.videoEventService;
  final repository = live.videosRepository;
  if (videoEventService == null || repository == null) return;

  final order = ListVideoOrder(videoRefs);
  // One tile per video, by feedDedupKey, in arrival order.
  final tiles = <String, VideoEvent>{};
  // The earliest list position that names each tile.
  final positions = <String, int>{};
  // The 34235 video standing in for each 34236 coordinate.
  final legacyHits = <AId, VideoEvent>{};
  final refsToRead = <String>[];
  final shownBefore = live.shownFor(videoRefs);
  // The tiles only [shownBefore] holds, until the read finds them again.
  final unconfirmed = <String>{};

  void place(String videoKey, int? position) {
    if (position == null) return;
    final current = positions[videoKey];
    if (current == null || position < current) positions[videoKey] = position;
  }

  // The pool can hold a video that a block (#5104) or a setting has hidden
  // since it arrived, so a pool hit passes the same checks as a video read now.
  VideoEvent? visible(VideoEvent? pooled) {
    final video = relayOnly ? pooled?.withArchiveClaim : pooled;
    return video == null || videoEventService.shouldHideVideo(video)
        ? null
        : repository.applyContentPreferences([
            video,
          ], includeFeedShape: false).firstOrNull;
  }

  // Returns whether the tiles changed.
  bool keepNewest(VideoEvent video) {
    final key = video.feedDedupKey;
    place(key, order.positionOf(video));
    final shown = tiles[key];
    if (shown == null || isNewerVideoRevision(video, shown)) {
      tiles[key] = video;
      return true;
    }
    if (video.id != shown.id) return false;
    final answered = shown.isVerifiedArchive
        ? shown
        : mergeArchiveAnswer(shown, video);
    final labels = {...shown.moderationLabels, ...video.moderationLabels};
    final isLabelled = labels.length > shown.moderationLabels.toSet().length;
    if (identical(answered, shown) && !isLabelled) return false;
    final merged = isLabelled
        ? visible(answered.copyWith(moderationLabels: labels.toList()))
        : answered;
    if (merged == null) {
      tiles.remove(key);
    } else {
      tiles[key] = merged;
    }
    return true;
  }

  // Applies what Funnelcake knows of a video that it returned and the viewer's
  // settings withheld. Returns whether the tiles changed.
  bool applyWithheld(VideoEvent video) {
    final shown = tiles[video.feedDedupKey];
    if (shown == null) return false;
    if (shown.id == video.id) return keepNewest(video);
    if (!isNewerVideoRevision(video, shown) || visible(video) != null) {
      return false;
    }
    tiles.remove(video.feedDedupKey);
    return true;
  }

  // A tile the list does not name keeps its arrival order after the rest.
  List<VideoEvent> inListOrder() {
    final placed =
        [
          for (final (arrival, video) in tiles.values.indexed)
            (
              position: positions[video.feedDedupKey],
              arrival: arrival,
              video: video,
            ),
        ]..sort((a, b) {
          final (pa, pb) = (a.position, b.position);
          if (pa == pb) return a.arrival.compareTo(b.arrival);
          if (pa == null) return 1;
          if (pb == null) return -1;
          return pa.compareTo(pb);
        });
    return [for (final entry in placed) entry.video];
  }

  // Every subscription's pool, by address, for the coordinates.
  final pooledByAddress = <AId, VideoEvent>{};
  for (final video in [
    ...videoEventService.discoveryVideos,
    ...videoEventService.homeFeedVideos,
    ...videoEventService.profileVideos,
  ]) {
    if (ListVideoOrder.addressOf(video) case final address?) {
      pooledByAddress.putIfAbsent(address, () => video);
    }
  }

  // The pool's newer revision hides the one shown before when it is hidden.
  VideoEvent? stillVisible(VideoEvent? shown) {
    if (shown == null) return null;
    final pooled = pooledByAddress[ListVideoOrder.addressOf(shown)];
    return pooled != null &&
            isNewerVideoRevision(pooled, shown) &&
            visible(pooled) == null
        ? null
        : visible(shown);
  }

  // Only a stand-in has no position of its own.
  final standInsShown = {
    for (final video in shownBefore)
      if (order.positionOf(video) == null)
        ListVideoOrder.addressOf(video): video,
  };
  for (final ref in videoRefs) {
    final address = ListVideoOrder.parseAddress(ref);
    final VideoEvent? pooled;
    if (address != null) {
      pooled = pooledByAddress[address];
    } else if (_hexEventId.hasMatch(ref)) {
      pooled = videoEventService.getVideoEventById(ref.toLowerCase());
    } else {
      continue;
    }
    if (visible(pooled) case final video?) {
      keepNewest(video);
      if (!relayOnly &&
          !video.countsAsArchiveVine &&
          (video.isOriginalVine || video.isFromVineYears)) {
        refsToRead.add(ref);
      }
      continue;
    }
    if (pooled != null && live.isAuthorBlocked(pooled.pubkey)) continue;
    refsToRead.add(ref);
    if (pooled != null ||
        address == null ||
        address.kind != NIP71VideoKinds.addressableShortVideo) {
      continue;
    }
    final legacyAddress = AId(
      kind: NIP71VideoKinds.addressableNormalVideo,
      pubkey: address.pubkey,
      dTag: address.dTag,
    );
    final pooledLegacy = visible(pooledByAddress[legacyAddress]);
    final legacy = pooledLegacy ?? stillVisible(standInsShown[legacyAddress]);
    if (legacy == null) continue;
    if (pooledLegacy == null) unconfirmed.add(legacy.feedDedupKey);
    legacyHits[address] = legacy;
    keepNewest(legacy);
    place(legacy.feedDedupKey, order.positionOfReference(ref));
  }

  for (final video in shownBefore) {
    // Stand-ins are placed above.
    if (order.positionOf(video) == null ||
        legacyHits.containsKey(ListVideoOrder.addressOf(video))) {
      continue;
    }
    if (stillVisible(video) case final shown?) {
      if (!tiles.containsKey(shown.feedDedupKey)) {
        unconfirmed.add(shown.feedDedupKey);
      }
      keepNewest(shown);
    }
  }

  Log.info(
    '📋 Found ${tiles.length} of ${videoRefs.length} videos at hand; '
    'reading ${refsToRead.length}',
    name: logName,
    category: LogCategory.video,
  );

  // While a list opens, an empty yield would show "No videos" instead of the
  // loading state. An open one whose videos are all hidden now empties at once.
  if (tiles.isNotEmpty || shownBefore.isNotEmpty) {
    yield live.show(videoRefs, inListOrder());
  }

  if (refsToRead.isNotEmpty) {
    // Null once the provider is disposed — see the pool lookup above.
    final repository = live.videosRepository;
    if (repository == null) return;

    var withheldChanged = false;
    try {
      await for (final videos in repository.watchVideosForList(
        refsToRead,
        includeFeedShape: false,
        relayOnly: relayOnly,
        prioritizeFirstPage: true,
        onApiVideoWithheld: (video) =>
            withheldChanged = applyWithheld(video) || withheldChanged,
      )) {
        var changed = withheldChanged;
        withheldChanged = false;
        for (final video in videos) {
          final address = ListVideoOrder.addressOf(video);
          final legacy = legacyHits[address];
          if (legacy != null) {
            // A read without media cannot replace a playable stand-in.
            if (video.videoUrl?.trim().isNotEmpty != true) continue;
            legacyHits.remove(address);
            tiles.remove(legacy.feedDedupKey);
            changed = true;
          }
          if (videoEventService.shouldHideVideo(video)) continue;
          // The pool may have lost a video that is still on screen.
          final confirmed = unconfirmed.remove(video.feedDedupKey);
          final tileChanged = keepNewest(video);
          if (tileChanged || confirmed) {
            videoEventService.addVideoEvent(
              relayOnly
                  ? video.copyWith(isArchiveVerificationUnknown: false)
                  : video,
            );
          }
          if (tileChanged) changed = true;
        }
        if (changed) yield live.show(videoRefs, inListOrder());
      }
    } on Exception catch (error, stackTrace) {
      if (tiles.isEmpty && shownBefore.isEmpty) rethrow;
      unconfirmed.clear();
      Log.warning(
        "📋 Reading the list's other videos failed; keeping what it shows",
        name: logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  unconfirmed.forEach(tiles.remove);
  yield live.show(videoRefs, inListOrder());
}

final _hexEventId = RegExp(r'^[a-fA-F0-9]{64}$');
