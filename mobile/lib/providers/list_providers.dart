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
    show SubscriptionType, VideoEventService;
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
/// A `null` return means the body starts no read on behalf of something nobody
/// is listening to any more. A read already under way ends with the instances
/// it has.
class _LiveDeps {
  _LiveDeps(this._ref, {required Object list})
    : _onScreen = _ref.watch(_listOnScreenProvider(list)),
      _known = _ref.watch(_knownRevisionsProvider) {
    _ref.onDispose(() => _torndown = true);
  }

  final Ref _ref;
  final _ListOnScreen _onScreen;
  final _KnownRevisions _known;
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

  /// See [_KnownRevisions.remember].
  void remember(VideoEvent video) => _known.remember(video);

  /// See [_KnownRevisions.revisionsOf].
  List<VideoEvent> revisionsOf(VideoEvent video) => _known.revisionsOf(video);

  /// See [_KnownRevisions.rememberHiddenEdit].
  void rememberHiddenEdit(VideoEvent edit) => _known.rememberHiddenEdit(edit);

  /// See [_KnownRevisions.isDeleted].
  bool isDeleted(VideoEvent video, {required bool isKnownDeleted}) =>
      _known.isDeleted(video, isKnownDeleted: isKnownDeleted);

  /// See [_KnownRevisions.newestEditOf].
  VideoEvent? newestEditOf(
    VideoEvent video, {
    required bool Function(VideoEvent) isDeleted,
  }) => _known.newestEditOf(video, isDeleted: isDeleted);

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

  /// See [VideoEventsByIdsSettled].
  void markVideoEventsByIds(List<String> videoIds, {required bool settled}) {
    if (_torndown) return;
    _ref
        .read(videoEventsByIdsSettledProvider(videoIds).notifier)
        .mark(settled: settled);
  }
}

/// What a list provider showed last. A provider cannot read its own previous
/// value, and the next read needs it: videos on screen stay there while it
/// runs, unless they are hidden now.
class _ListOnScreen {
  List<String> videoRefs = const [];
  List<VideoEvent> videos = const [];
}

/// What the open lists know of their videos. The pool forgets it when it drops
/// a video, which hiding it can do.
class _KnownRevisions {
  /// Each event that a read came across, by id, with what the server told any
  /// copy of it.
  final _events = <String, VideoEvent>{};

  /// The video each of [_events] is a revision of, and its other revisions.
  final _addresses = <String, AId>{};
  final _revisions = <AId, Set<String>>{};

  /// Edits by address that only the video service told of, by id. It keeps an
  /// edit from the pool when a setting hides it, and forgets it when signing in
  /// replaces the service. They count for their warnings alone: the repository
  /// already decides whether they take an older revision away.
  final _hiddenEdits = <AId, Map<String, VideoEvent>>{};

  /// The events found deleted, by id. Signing in replaces the service, which
  /// can forget a deletion that a relay sent, but an event never comes back.
  final _deleted = <String>{};

  /// Whether [video] is deleted, or was when an open list last asked.
  bool isDeleted(VideoEvent video, {required bool isKnownDeleted}) {
    final id = video.id.toLowerCase();
    if (isKnownDeleted) _deleted.add(id);
    return _deleted.contains(id);
  }

  /// Remembers [edit] for [newestEditOf].
  void rememberHiddenEdit(VideoEvent edit) {
    final address = ListVideoOrder.addressOf(edit);
    if (address == null) return;
    final id = edit.id.toLowerCase();
    _hiddenEdits.putIfAbsent(address, () => {})[id] = edit;
    if (_events[id] case final known?) {
      _events[id] = _withAnswersOf(known, edit);
    }
  }

  /// The newest known revision of [video] that is newer than it and not
  /// deleted. [video] has to be remembered.
  VideoEvent? newestEditOf(
    VideoEvent video, {
    required bool Function(VideoEvent) isDeleted,
  }) {
    final edits = [
      ...revisionsOf(video),
      ...?_hiddenEdits[_addresses[video.id.toLowerCase()]]?.values,
    ];
    return newestRevisionAfter(video, edits.where((edit) => !isDeleted(edit)));
  }

  /// Remembers [video], with what is known of the event already.
  void remember(VideoEvent video) {
    final id = video.id.toLowerCase();
    final address = ListVideoOrder.addressOf(video);
    _events[id] = _withAnswersOf(
      _withAnswersOf(video, _events[id]),
      _hiddenEdits[address]?[id],
    );
    // A copy that lacks the d-tag has the event's id in its address instead.
    if (address == null ||
        _addresses.containsKey(id) && address.dTag.toLowerCase() == id) {
      return;
    }
    _addresses[id] = address;
    _revisions.putIfAbsent(address, () => {}).add(id);
  }

  /// All that is known of the video that [video] is a copy of, the newest
  /// revision first. [video] has to be remembered.
  List<VideoEvent> revisionsOf(VideoEvent video) {
    final id = video.id.toLowerCase();
    final ids = _revisions[_addresses[id]] ?? {id};
    return [for (final id in ids) _events[id]!]
      ..sort((a, b) => isNewerVideoRevision(a, b) ? -1 : 1);
  }
}

/// [video] with what the server told [other], another copy of the same event:
/// its moderation labels, its proof and its place in the Vine archive. Also
/// with the event's NIP-40 expiry, file hash and creator's warnings, which a
/// Funnelcake copy can leave out.
VideoEvent _withAnswersOf(VideoEvent copy, VideoEvent? other) {
  if (other == null) return copy;
  final video = _withCreatorWarningsOf(copy, other);
  final proof = _laterProof(video.proofSummary, other.proofSummary);
  final expiry = video.expirationTimestamp ?? other.expirationTimestamp;
  final digest = video.sha256 ?? other.sha256;
  final complete = expiry == video.expirationTimestamp && digest == video.sha256
      ? video
      : video.copyWith(
          expirationTimestamp: expiry,
          sha256: digest,
          rawTags: {
            ...video.rawTags,
            if (expiry != null) 'expiration': '$expiry',
          },
        );
  final answered = mergeArchiveAnswer(complete, other);
  return _withLabels(
    proof == answered.proofSummary
        ? answered
        : answered.copyWith(proofSummary: proof),
    {...other.moderationLabels, ...video.moderationLabels},
  );
}

/// [video] with the warnings and hashtags its creator gave it according to
/// [other], another copy of the same event.
VideoEvent _withCreatorWarningsOf(VideoEvent video, VideoEvent other) {
  final warnings = {
    ...video.contentWarningLabels,
    ...other.contentWarningLabels,
  };
  final hashtags = {...video.hashtags, ...other.hashtags};
  return warnings.length == video.contentWarningLabels.toSet().length &&
          hashtags.length == video.hashtags.toSet().length
      ? video
      : video.copyWith(
          contentWarningLabels: warnings.toList(),
          hashtags: hashtags.toList(),
        );
}

/// The later of two answers about the proof of one event.
///
/// A verdict wins over none, however old it is. Where the times do not tell, a
/// rejection wins over an acceptance, whichever copy was met first.
///
/// So an undated rejection wins over every acceptance and an undated
/// acceptance over no rejection. Of two equal verdicts the harder one to
/// overturn is kept, so the order the copies were met in does not matter.
ProofVerificationSummary? _laterProof(
  ProofVerificationSummary? own,
  ProofVerificationSummary? other,
) {
  if (own == null || other == null) return own ?? other;
  if (_isVerdict(own) != _isVerdict(other)) {
    return _isVerdict(own) ? own : other;
  }
  final (ownCheck, otherCheck) = (own.checkedAt, other.checkedAt);
  if (ownCheck != null &&
      otherCheck != null &&
      !ownCheck.isAtSameMomentAs(otherCheck)) {
    return otherCheck.isAfter(ownCheck) ? other : own;
  }
  if (own.verdict != other.verdict) {
    return other.verdict == ProofVerdict.rejected ? other : own;
  }
  return switch (own.verdict) {
    ProofVerdict.rejected when otherCheck == null => other,
    ProofVerdict.verified when ownCheck == null => other,
    _ => own,
  };
}

/// Whether [answer] accepts or rejects the proof.
bool _isVerdict(ProofVerificationSummary? answer) =>
    (answer?.verdict ?? ProofVerdict.undecided) != ProofVerdict.undecided;

/// Whether the server has accepted or rejected the proof of [video].
bool _isJudged(VideoEvent video) => _isVerdict(video.proofSummary);

/// [video] with [labels], which include its own.
VideoEvent _withLabels(VideoEvent video, Set<String> labels) =>
    video.moderationLabels.toSet().containsAll(labels)
    ? video
    : video.copyWith(moderationLabels: labels.toList());

/// Shared, so that a list that goes on from another provider, as when it is
/// followed while open, still knows why its videos are hidden.
final Provider<_KnownRevisions> _knownRevisionsProvider = Provider.autoDispose(
  (ref) => _KnownRevisions(),
);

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

/// Watches whether [refsOf] the stored list [listId] are read from the relays
/// alone ([_relaysOnly]), so that saving the list public or private reads it
/// again that way. A private list's tiles can pass by a Vine's tag and date,
/// which a public list leaves to Funnelcake's mark.
void _watchRelaysOnly(
  Ref ref,
  String listId,
  List<String> Function(CuratedList list) refsOf,
) {
  final notifier = ref.watch(curatedListsStateProvider.notifier);
  final viewer = _viewer(ref);
  ref.watch(
    curatedListsStateProvider.select((_) {
      final list = notifier.service?.getListById(listId);
      return _relaysOnly(
        list,
        list == null ? const [] : refsOf(list),
        viewer: viewer,
      );
    }),
  );
}

/// [videoRefs] of the stored [list] as they are read: for a series only the
/// episodes ([CuratedList.seriesEpisodes]), in their order.
List<String> _readOrder(CuratedList? list, List<String> videoRefs) {
  if (list == null || !list.isSeries) return videoRefs;
  final present = videoRefs.toSet();
  return [
    for (final episode in list.seriesEpisodes)
      if (present.contains(episode)) episode,
  ];
}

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
  // In any play order: what counts is which of them the list names.
  _watchRelaysOnly(ref, listId, (list) => _readOrder(list, list.videoEventIds));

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
  final orderedRefs = _readOrder(list, await videoIdsFuture);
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
  // Saving a stored list public or private starts its read over too, which
  // the flag does not see by itself.
  live.markVideoEventsByIds(videoIds, settled: false);
  yield* _listVideos(
    videoRefs: videoIds,
    live: live,
    logName: logName,
    relayOnly: relayOnly,
  );
  live.markVideoEventsByIds(videoIds, settled: true);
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
  _watchRelaysOnly(ref, listId, (_) => videoIds);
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

  void mark({required bool settled}) => state = settled;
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
/// What the read finds passes the same checks as the pool, with the moderation
/// labels of every copy of the video met while a list was open. While the
/// newest revision met is hidden, an older one is not shown in its place,
/// unless only a blocked reposter hides the newest, or only the archive mark
/// it lacks while it keeps the older one's file. An edit that arrives during
/// the read and is hidden takes its video off, even where the feeds refuse it
/// and it does not reach the pool.
///
/// With [relayOnly] the server is not asked, so a Vine without that mark
/// counts by its own tag and date ([VideoEvent.withArchiveClaim]). That holds
/// for this list's checks and the tiles it shows alone. The pool, the
/// revisions other lists judge by and what the next read starts from keep only
/// what the server said, so a public list still asks it.
///
/// A read that fails with an [Exception] after the list showed videos keeps
/// those still allowed; one that fails with nothing shown surfaces the error.
/// Relays that stay silent raise none, so what only they hold leaves the list.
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
  final serviceNow = live.videoEventService;
  final repositoryNow = live.videosRepository;
  if (serviceNow == null || repositoryNow == null) return;
  // Signing in replaces both while a list is read.
  var videoEventService = serviceNow;
  var repository = repositoryNow;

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
  // So does a revision met earlier, which can have expired since (NIP-40).
  // The author chose these videos, so a reply kept in its comment thread stays,
  // and one that no longer plays is left to the player to explain.
  // With [relayOnly] the claim decides, and the copy returned keeps only what
  // the server said.
  VideoEvent? visible(VideoEvent? video) {
    if (video == null) return null;
    final allowed = repository
        .applyContentPreferences(
          [if (relayOnly) video.withArchiveClaim else video],
          includeReplacementWarnings: false,
          includeFeedShape: false,
          includeReplyOnly: true,
          includeUnavailable: true,
        )
        .firstOrNull;
    return relayOnly
        ? allowed?.copyWith(
            isArchiveVerificationUnknown: video.isArchiveVerificationUnknown,
          )
        : allowed;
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
      // [visible] knows the warnings of this revision alone.
      tiles[key] = withWarningsOf(merged, video);
    }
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

  // Shows the tiles, with the claim on screen too where [relayOnly] is set.
  List<VideoEvent> showTiles() {
    final videos = live.show(videoRefs, inListOrder());
    return relayOnly
        ? [for (final video in videos) video.withArchiveClaim]
        : videos;
  }

  // The newest revision of each video that any subscription's pool has held
  // during this read, by address.
  final pooledByAddress = <AId, VideoEvent>{};
  void lookAtPool() {
    for (final video in [
      ...videoEventService.discoveryVideos,
      ...videoEventService.homeFeedVideos,
      ...videoEventService.profileVideos,
      ...videoEventService.getVideos(SubscriptionType.hashtag),
    ]) {
      live.remember(video);
      final address = ListVideoOrder.addressOf(video);
      if (address == null) continue;
      final pooled = pooledByAddress[address];
      if (pooled == null || isNewerVideoRevision(video, pooled)) {
        pooledByAddress[address] = video;
      }
    }
  }

  lookAtPool();

  bool isDeleted(VideoEvent video) => live.isDeleted(
    video,
    isKnownDeleted: repository.isVideoKnownDeleted(video),
  );

  // [shown] with the viewer's warnings for what the creator says of the video
  // in its newest edit, or null when the viewer hides that. The edit is judged
  // on its own, with its own id, file and time: a trusted labeler can name the
  // id or the file, and a warning that names no category counts as nudity only
  // beside none that does.
  VideoEvent? withEditWarnings(VideoEvent shown) {
    final edit = live.newestEditOf(shown, isDeleted: isDeleted);
    if (edit == null) return shown;
    final edited = visible(
      shown.copyWith(
        id: edit.id,
        // Null would keep the file of [shown].
        sha256: edit.sha256 ?? '',
        eventCreatedAt: edit.nostrCreatedAt,
        contentWarningLabels: edit.contentWarningLabels,
        hashtags: edit.hashtags,
      ),
    );
    return edited == null ? null : withWarningsOf(shown, edited);
  }

  // A copy can lack the labels that hide the video, or be older than a hidden
  // revision, so it is judged by all that is known of the video.
  VideoEvent? stillVisible(VideoEvent? copy) {
    if (copy == null || isDeleted(copy)) return null;
    // The pool lacks a copy that a setting hid, which can say what
    // Funnelcake's leaves out. One that waits for the server's verdict is not
    // there either, and its creator's warnings do not wait.
    if (videoEventService.relayCopyOf(copy) case final sent?) {
      live.remember(sent);
    }
    live.remember(copy);
    if (videoEventService.newerRevisionOf(copy, orHeld: true)
        case final edit?) {
      live.rememberHiddenEdit(edit);
    }
    // An edit its creator deleted replaces nothing.
    final revisions = [
      for (final video in live.revisionsOf(copy))
        if (!isDeleted(video)) video,
    ];
    final labels = {for (final video in revisions) ...video.moderationLabels};
    VideoEvent? allowed(int index) {
      final video = _withLabels(revisions[index], labels);
      // Until the server has judged an edit, a rejection of the same file
      // stands. An acceptance does not carry over.
      final judged = _isJudged(video)
          ? null
          : revisions
                .skip(index + 1)
                .where(
                  (older) => _isJudged(older) && hasSameMedia(video, older),
                )
                .firstOrNull;
      if (judged != null &&
          visible(video.copyWith(proofSummary: judged.proofSummary)) == null) {
        return null;
      }
      return visible(video);
    }

    final own = revisions.indexWhere(
      (video) => video.id.toLowerCase() == copy.id.toLowerCase(),
    );
    if (own > 0) {
      final (newest, older) = (revisions.first, revisions[own]);
      // Funnelcake marks only the exact event it archived, so an edit that
      // keeps the file is still the archived Vine ([mergeRepublishedVideo]).
      // "Could not check" carries over only where the older revision has the
      // `platform` tag itself, because the edit can have added it.
      final archived = older.isVerifiedArchive && hasSameMedia(newest, older);
      // Blocking whoever reposted the newer revision hides that repost alone.
      revisions[0] = newest.copyWith(
        reposterPubkey: '',
        reposterPubkeys: const [],
        isVerifiedArchive: archived ? true : null,
        isArchiveVerificationUnknown:
            keepsUncheckedArchive(
              relayOnly ? older.withArchiveClaim : older,
              newest,
            )
            ? true
            : null,
      );
      if (allowed(0) == null) return null;
    }
    final shown = allowed(own);
    return shown == null ? null : withEditWarnings(shown);
  }

  // Judges the tile at [key] by all that is known of its video by now: takes it
  // away, or gives it the warnings that hold now. Returns whether it changed.
  bool judgeAgain(String key) {
    final tile = tiles[key]!;
    final judged = stillVisible(tile);
    if (judged == null) {
      tiles.remove(key);
      return true;
    }
    if (listEquals(tile.warnLabels, judged.warnLabels)) return false;
    tiles[key] = tile.copyWith(warnLabels: judged.warnLabels);
    return true;
  }

  // Applies what Funnelcake knows of a video that it returned and the viewer's
  // settings withheld. Returns whether the tiles changed.
  bool applyWithheld(VideoEvent video) {
    live.remember(video);
    final shown = tiles[video.feedDedupKey];
    if (shown == null) return false;
    if (shown.id == video.id) return keepNewest(video);
    // The tile is judged again with the newer revision known, as any older
    // revision is, so an edit that keeps the file and lacks only the archive
    // mark does not take it off.
    if (!isNewerVideoRevision(video, shown)) return false;
    // [feedDedupKey] ignores case, which an address does not.
    if (ListVideoOrder.addressOf(video) != ListVideoOrder.addressOf(shown)) {
      return false;
    }
    final key = shown.feedDedupKey;
    final changed = judgeAgain(key);
    // Funnelcake just answered for this video, so the read has found it.
    if (tiles.containsKey(key)) unconfirmed.remove(key);
    return changed;
  }

  // Judges every tile again after another look at the pool, and returns whether
  // any changed.
  bool judgeTilesAgain() {
    videoEventService = live.videoEventService ?? videoEventService;
    repository = live.videosRepository ?? repository;
    lookAtPool();
    var changed = false;
    for (final key in tiles.keys.toList()) {
      if (judgeAgain(key)) changed = true;
    }
    return changed;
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
    if (stillVisible(pooled) case final shown?) {
      keepNewest(shown);
      if (!relayOnly &&
          !shown.countsAsArchiveVine &&
          (shown.isOriginalVine || shown.isFromVineYears)) {
        refsToRead.add(ref);
      }
      continue;
    }
    if (pooled != null && live.isAuthorBlocked(pooled.pubkey)) continue;
    refsToRead.add(ref);
    if (pooled != null && address != null) {
      // Where only a blocked reposter hides it, or only the archive mark it
      // lacks while it keeps the file, an older revision shows meanwhile.
      final older = live
          .revisionsOf(pooled)
          .where((older) => isNewerVideoRevision(pooled!, older))
          .map(stillVisible)
          .nonNulls
          .firstOrNull;
      if (older != null) keepNewest(older);
    }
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
    final pooledLegacy = stillVisible(pooledByAddress[legacyAddress]);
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
    yield showTiles();
  }

  if (refsToRead.isNotEmpty) {
    // Null once the provider is disposed — see the pool lookup above.
    final reader = live.videosRepository;
    if (reader == null) return;

    var withheldChanged = false;
    try {
      await for (final videos in reader.watchVideosForList(
        refsToRead,
        includeFeedShape: false,
        relayOnly: relayOnly,
        prioritizeFirstPage: true,
        onApiVideoWithheld: (video) =>
            withheldChanged = applyWithheld(video) || withheldChanged,
      )) {
        var changed = withheldChanged;
        withheldChanged = false;
        if (judgeTilesAgain()) changed = true;
        for (final found in videos) {
          // A read from the relays alone asks no server, so it carries only
          // the claim, which [visible] makes again.
          final read = relayOnly
              ? found.copyWith(isArchiveVerificationUnknown: false)
              : found;
          final address = ListVideoOrder.addressOf(read);
          final legacy = legacyHits[address];
          if (legacy != null) {
            // A read without media cannot replace a playable stand-in.
            if (read.videoUrl?.trim().isNotEmpty != true) continue;
            legacyHits.remove(address);
            tiles.remove(legacy.feedDedupKey);
            changed = true;
          }
          final video = stillVisible(read);
          if (video == null) continue;
          // The pool may have lost a video that is still on screen.
          final confirmed = unconfirmed.remove(video.feedDedupKey);
          final tileChanged = keepNewest(video);
          if (tileChanged || confirmed) {
            videoEventService.addVideoEvent(video);
          }
          if (tileChanged) changed = true;
        }
        if (changed) yield showTiles();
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
  if (refsToRead.isNotEmpty) judgeTilesAgain();
  yield showTiles();
}

final _hexEventId = RegExp(r'^[a-fA-F0-9]{64}$');
