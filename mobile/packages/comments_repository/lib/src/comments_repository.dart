// ABOUTME: Repository for managing NIP-22 text comments and video replies.
// ABOUTME: Provides loading, posting, and streaming of threaded comments.
// ABOUTME: Uses NostrClient for relay operations and organizes comments
// chronologically.

import 'dart:async';
import 'dart:math';

import 'package:comments_repository/src/blocked_comment_filter.dart';
import 'package:comments_repository/src/comment_moderation_repository.dart';
import 'package:comments_repository/src/exceptions.dart';
import 'package:comments_repository/src/models/models.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';

/// Kind 1111 is the NIP-22 comment kind for replying to non-Kind-1 events.
const int _commentKind = EventKind.comment;

/// Kind 5 is the NIP-09 deletion request kind.
const int _deletionKind = EventKind.eventDeletion;

/// Default limit for comment queries.
const _defaultLimit = 100;

/// The most video replies funnelcake returns in one page.
const _maxVideoRepliesPerRequest = 100;

/// The latest second a [DateTime] can hold.
const _latestDateSeconds = 8640000000000;

/// How long the first page waits for video replies once the REST comments have
/// answered. A slow answer must not hold up first paint: the live watch
/// backfills them (#5087).
const _defaultVideoRepliesBootstrapGrace = Duration(seconds: 1);

/// Relay hint used for diVine mention `p` tags.
const _divineRelayHint = 'wss://relay.divine.video';

final _hexPubkeyPattern = RegExp(r'^[0-9a-fA-F]{64}$');

List<int> _threadKinds({required bool includeVideoReplies}) => [
  _commentKind,
  if (includeVideoReplies) EventKind.videoVertical,
];

List<List<String>> _buildMentionTags({
  required Iterable<String> mentionedPubkeys,
  required Iterable<String> excludedPubkeys,
}) {
  final seenPubkeys = <String>{
    for (final pubkey in excludedPubkeys) pubkey.trim().toLowerCase(),
  };
  final tags = <List<String>>[];

  for (final pubkey in mentionedPubkeys) {
    final normalizedPubkey = pubkey.trim().toLowerCase();
    if (!_hexPubkeyPattern.hasMatch(normalizedPubkey)) continue;
    if (!seenPubkeys.add(normalizedPubkey)) continue;

    tags.add(['p', normalizedPubkey, _divineRelayHint, 'mention']);
  }

  return tags;
}

/// Repository for managing comments and video replies on Nostr events.
///
/// This repository provides a unified interface for:
/// - Loading comments with thread structure
/// - Watching real-time comment streams
/// - Posting new comments and replies
/// - Counting comments on events
///
/// Comments use NIP-22 threading with uppercase/lowercase tags:
/// - Uppercase tags (`E`, `K`, `P`): Point to the root scope (e.g., video)
/// - Lowercase tags (`e`, `k`, `p`): Point to the parent item (for replies)
class CommentsRepository {
  /// Creates a new comments repository.
  ///
  /// Parameters:
  /// - [nostrClient]: Client for Nostr relay communication (handles signing)
  /// - [viewerPubkey]: Returns the signed-in user's hex pubkey from session
  ///   state, or `null` when signed out. Prefer this over
  ///   [NostrClient.publicKey] so own-profile reads stay off the public index
  ///   even before signer initialization.
  /// - [clock]: Injectable time source for the recently-posted-comment
  ///   self-heal window (see [_recentlyPostedComments]). Defaults to
  ///   [DateTime.now]; override in tests for deterministic TTL behaviour.
  /// - [videoRepliesBootstrapGrace]: How long the first page waits for video
  ///   replies after the REST comments have answered (default one second).
  CommentsRepository({
    required NostrClient nostrClient,
    FunnelcakeApiClient? funnelcakeApiClient,
    String? Function()? viewerPubkey,
    BlockedCommentFilter? blockFilter,
    DateTime Function()? clock,
    Duration videoRepliesBootstrapGrace = _defaultVideoRepliesBootstrapGrace,
  }) : _nostrClient = nostrClient,
       _funnelcakeApiClient = funnelcakeApiClient,
       _viewerPubkey = viewerPubkey,
       _blockFilter = blockFilter,
       _now = clock ?? DateTime.now,
       _videoRepliesBootstrapGrace = videoRepliesBootstrapGrace;

  final NostrClient _nostrClient;
  final FunnelcakeApiClient? _funnelcakeApiClient;
  final String? Function()? _viewerPubkey;
  final BlockedCommentFilter? _blockFilter;
  final DateTime Function() _now;
  final Duration _videoRepliesBootstrapGrace;

  /// In-memory cache of comment counts keyed by root event ID.
  ///
  /// Prevents redundant relay queries when the same video is scrolled
  /// back into view. Adjusted on post/delete, and automatically updated
  /// when [loadComments] receives an authoritative total count from the
  /// server or relay (so callers never need to push counts back in).
  final Map<String, int> _commentCountCache = {};

  /// Companion cache keyed by NIP-71 addressable id (`kind:pubkey:d-tag`).
  ///
  /// For addressable video events (Kind 30000-39999), a metadata edit
  /// publishes a replacement event with a new `id` but the same address.
  /// Keying [_commentCountCache] purely by the volatile event id loses
  /// the carried count on every edit and forces a relay re-query whose
  /// NIP-45 COUNT on `#A` for kind 1111 can transiently return 0 (mirror
  /// of the kind-7 issue in #4432). This companion cache lets a fresh
  /// [getCommentsCount] for the new event id reuse the prior count via
  /// the stable address.
  ///
  /// All writes are dual-keyed via [_writeCachedCommentCount] when a
  /// `rootAddressableId` is in scope; reads check this map when the
  /// event-id cache misses ([_readCachedCommentCount]).
  final Map<String, int> _commentCountCacheByAddressableId = {};

  /// Comments this user has just posted, retained briefly so the user's own
  /// comment stays visible when the comment sheet is reopened before the
  /// Funnelcake REST index (the primary read source in [loadComments]) has
  /// ingested it. Keyed by root event id.
  ///
  /// Issue #5598 (recurrence of #211): a comment publishes to relays
  /// instantly, but [loadComments] reads REST-first and only falls back to
  /// relays when REST is unavailable. A stale-but-non-empty REST response
  /// short-circuits, so a fresh read after posting omits the user's own
  /// comment until the index catches up. Entries are merged into read results
  /// and pruned once the fetched thread contains them, when [deleteComment]
  /// deletes them, or after [_recentlyPostedRetention].
  final Map<String, List<_RecentlyPostedComment>> _recentlyPostedComments = {};

  /// How long a just-posted comment is retained for the self-heal merge before
  /// it is assumed stale. Long enough to cover worst-case REST index lag, short
  /// enough that a never-indexed comment (relay-rejected, or deleted from
  /// another client) cannot linger locally indefinitely.
  static const _recentlyPostedRetention = Duration(minutes: 10);

  /// Ids of comments deleted through [deleteComment], or found deleted by
  /// their author's NIP-09 request, hidden from every read.
  ///
  /// A published NIP-09 deletion reaches read sources late: a relay that has
  /// not stored the comment yet applies it only in a later sweep, and the
  /// edge-cached REST list is not purged. Until then they still return the
  /// comment, so an edit showed the old text beside the new (#9643). Kept
  /// across [clearCommentCountCache] because a deletion holds for every
  /// viewer; bounded by how many deleted comments one session sees.
  final Set<String> _deletedCommentIds = {};

  /// Pubkeys whose deletion requests [watchCommentDeletions] saw, by the
  /// comment id each request names.
  ///
  /// A request hides a comment only when the comment's author made it, and the
  /// comment can arrive after the request: a reconnect replays stored requests
  /// in no set order, and a second relay can deliver one first. Holds at most
  /// [_maxRememberedDeletionRequests] comments, oldest forgotten first.
  final Map<String, Set<String>> _deletionRequesters = {};

  /// Characters in the token that gives each watch a subscription id of its
  /// own.
  static const _watchTokenLength = 8;

  /// How far before now the live deletion watch starts, so a request published
  /// while the first page was loading is still seen.
  static const _liveDeletionLookback = Duration(minutes: 1);

  /// The most comments one deletion lookup names, so checking a long thread
  /// does not become one oversized relay filter.
  static const _deletionLookupBatchSize = 50;

  /// How long one deletion lookup waits for relays. Requests already in the
  /// local cache answer at once; past this, the comments stay as shown.
  static const _deletionLookupTimeout = Duration(seconds: 2);

  /// How long [deleteComment] waits for relays to accept a deletion request.
  static const _deletionPublishTimeout = Duration(seconds: 5);

  /// The most comments [_deletionRequesters] remembers requests for; the
  /// oldest are forgotten first. A forgotten request is still found by
  /// [findAuthorDeletedComments].
  static const _maxRememberedDeletionRequests = 2000;

  /// The most requesters [_deletionRequesters] keeps for one comment; the
  /// oldest are dropped first. Only the comment's author can count, and
  /// [findAuthorDeletedComments] still finds an author's request a flood of
  /// others pushed out.
  static const _maxRequestersPerComment = 8;

  /// Default page size for author comment queries.
  static const _authorCommentsLimit = 50;

  /// The most a page of an author's comments may take, for relays that keep
  /// sending.
  static const _authorCommentsReadCap = Duration(seconds: 60);

  /// [_authorCommentsReadCap] for the newest page, which a profile refresh
  /// waits for on every tab.
  static const _newestAuthorCommentsReadCap = Duration(seconds: 15);

  /// How long a relay that still owes its answer may send nothing before a
  /// page of an author's comments ends without it.
  static const _authorCommentsSilenceBound = Duration(seconds: 5);

  /// The most stored events that [watchComments] backfills from a relay per
  /// root tag before it goes live. Older ones come with the pages.
  static const watchBackfillLimit = 100;

  /// Loads comments for a root event and returns them in a flat list.
  ///
  /// This is a one-shot query that returns all comments organized
  /// chronologically (newest first) with reply relationships maintained
  /// through each Comment's replyToEventId field.
  ///
  /// Parameters:
  /// - [rootEventId]: The ID of the event to load comments for
  /// - [rootEventKind]: The kind of the root event (e.g., 34236 for videos)
  /// - [rootAddressableId]: Optional addressable identifier for the root event
  ///   (format: `kind:pubkey:d-tag`). When provided, queries by both E and A
  ///   tags to find comments that reference the event by either identifier.
  ///   This is important for Kind 34236 addressable events where some clients
  ///   may use E tags and others may use A tags.
  /// - [limit]: Maximum number of comments to fetch (default: 100)
  /// - [before]: Cursor for pagination - fetch comments created
  ///   before this time.
  ///   Note: Nostr `until` filter is inclusive, so subtract 1 second from the
  ///   oldest loaded comment's timestamp when paginating.
  /// - [offset]: Position of the next REST page, as reported by
  ///   [CommentThread.nextOffset] of the previous page. A positive [offset]
  ///   asks REST for that page even when [before] is set, because the relay
  ///   cannot see comments scoped to a superseded revision of an edited
  ///   video. If REST fails, the page is read from the relay with [before].
  /// - [includeVideoReplies]: Whether Kind 34236 video replies are part of the
  ///   thread. Funnelcake's comments are kind 1111 only, so on the REST first
  ///   page the replies are asked of its video replies endpoint beside the
  ///   comments and merged in, and counted in the total. The page waits for
  ///   them at most `videoRepliesBootstrapGrace` after the comments answer;
  ///   without an answer it is the comments alone and the live watch backfills
  ///   the replies. Later pages keep text comments on revision-aware REST
  ///   offsets and read older video replies from the relay with [before].
  ///
  /// Returns a [CommentThread] containing:
  /// - All comments in chronological order
  /// - Comment cache for quick lookup by ID
  /// - Total comment count
  ///
  /// Throws [LoadCommentsFailedException] if the query fails.
  Future<CommentThread> loadComments({
    required String rootEventId,
    required int rootEventKind,
    String? rootAddressableId,
    int limit = _defaultLimit,
    DateTime? before,
    int offset = 0,
    bool includeVideoReplies = false,
  }) async {
    try {
      if ((before == null || offset > 0 || includeVideoReplies) &&
          (_funnelcakeApiClient?.isAvailable ?? false)) {
        try {
          final videoReplies = includeVideoReplies && before == null
              ? _loadRestVideoReplies(rootEventId: rootEventId, limit: limit)
              : Future<VideoResponsesResponse?>.value();
          final response = await _funnelcakeApiClient!.getVideoComments(
            videoId: rootEventId,
            limit: limit,
            offset: offset,
            // Skip the un-purged edge cache while the local user has a
            // just-posted comment/reply for this video, so a post-action
            // reload reflects it (and other fresh comments) instead of a
            // stale ~120s cached list. Self-clears once the pending set
            // prunes. Other viewers still need a backend surrogate purge.
            cacheBustToken: _commentsCacheBustToken(rootEventId),
          );
          if (response != null) {
            final restThread = _dropDeletedComments(
              _mergeVideoReplies(
                _buildThreadFromRestComments(
                  response,
                  rootEventId,
                  rootEventKind,
                  offset: offset,
                  rootAddressableId: rootAddressableId,
                ),
                includeVideoReplies && before != null
                    ? await _loadOlderVideoReplies(
                        rootEventId: rootEventId,
                        rootAddressableId: rootAddressableId,
                        limit: limit,
                        before: before,
                      )
                    : await videoReplies.timeout(
                        _videoRepliesBootstrapGrace,
                        onTimeout: () => null,
                      ),
                rootEventId,
                rootEventKind,
                rootAddressableId,
                restComments: response.comments,
                offset: offset,
                repliesHaveExactTotal: before == null,
              ),
            );
            // Merge the user's own just-posted comment when the REST index has
            // not yet ingested it, so a sheet reopen doesn't drop it (#5598).
            // Only the first page can hold it.
            final firstPage = before == null && offset == 0;
            final thread = firstPage
                ? _mergeRecentlyPostedComments(restThread, rootEventId)
                : restThread;
            if (firstPage && thread.hasExactTotal) {
              // Auto-update the count cache with the authoritative REST total.
              // Later pages do not carry the first-page adjustments.
              // Zero is written too so a previously cached positive value
              // can't outlive the comments it counted — important with the
              // addressable-id companion cache, which would otherwise serve
              // that stale positive for the post-edit event id.
              _writeCachedCommentCount(
                rootEventId,
                thread.totalCount,
                rootAddressableId: rootAddressableId,
              );
            }
            return _filterThread(
              thread,
              rootAddressableId: rootAddressableId,
            );
          }
        } on FunnelcakeException {
          // Fall back to the relay query when REST is unavailable.
        }
      }

      final untilTimestamp = before != null
          ? before.millisecondsSinceEpoch ~/ 1000
          : null;

      // NIP-22: Filter by Kind 1111 and uppercase E tag for root scope
      final filterByE = Filter(
        kinds: _threadKinds(includeVideoReplies: includeVideoReplies),
        uppercaseE: [rootEventId],
        limit: limit,
        until: untilTimestamp,
      );

      CommentThread thread;

      // If we have an addressable ID, also query by uppercase A tag
      // Some clients may reference addressable events using A instead of E
      if (rootAddressableId != null && rootAddressableId.isNotEmpty) {
        final filterByA = Filter(
          kinds: _threadKinds(includeVideoReplies: includeVideoReplies),
          uppercaseA: [rootAddressableId],
          limit: limit,
          until: untilTimestamp,
        );

        // Run both queries in parallel and merge results
        final results = await Future.wait([
          _nostrClient.queryEvents([filterByE]),
          _nostrClient.queryEvents([filterByA]),
        ]);

        // Merge and deduplicate by event ID
        final eventMap = <String, Event>{};
        for (final event in results[0]) {
          eventMap[event.id] = event;
        }
        for (final event in results[1]) {
          eventMap[event.id] = event;
        }

        thread = _buildThreadFromEvents(
          eventMap.values.toList(),
          rootEventId,
          rootEventKind,
          rootAddressableId: rootAddressableId,
        );
      } else {
        // No addressable ID - just query by E tag
        final events = await _nostrClient.queryEvents([filterByE]);
        thread = _buildThreadFromEvents(
          events,
          rootEventId,
          rootEventKind,
        );
      }
      thread = _dropDeletedComments(thread);

      // Merge the user's own just-posted comment on first-page loads when the
      // relay query has not yet returned it, mirroring the REST path (#5598).
      if (before == null) {
        thread = _mergeRecentlyPostedComments(thread, rootEventId);
      }

      // Auto-update the count cache with the authoritative total so that
      // callers (e.g. VideoInteractionsBloc) don't need to push counts back
      // into the repository manually. Pagination (`before != null`) returns
      // a slice rather than the full total, so the guard stays. Zero is
      // written on a first-page result: trusting it for the empty UI but
      // distrusting it for the cache would let the addressable-id companion
      // serve a stale positive across a metadata edit.
      if (before == null) {
        _writeCachedCommentCount(
          rootEventId,
          thread.totalCount,
          rootAddressableId: rootAddressableId,
        );
      }

      return _filterThread(thread, rootAddressableId: rootAddressableId);
    } on Exception catch (e) {
      throw LoadCommentsFailedException('Failed to load comments: $e');
    }
  }

  /// Posts a new comment using NIP-22 format.
  ///
  /// Creates a Kind 1111 event with proper NIP-22 threading tags
  /// and broadcasts it to relays.
  ///
  /// Parameters:
  /// - [content]: The comment text
  /// - [rootEventId]: The ID of the root event (e.g., video)
  /// - [rootEventKind]: The kind of the root event (e.g., 34236)
  /// - [rootEventAuthorPubkey]: Public key of the root event author
  /// - [rootAddressableId]: Optional addressable identifier for the root event
  ///   (format: `kind:pubkey:d-tag`). When provided, includes both E and A tags
  ///   to ensure the comment can be found by clients querying either way.
  /// - [replyToEventId]: ID of parent comment (for nested replies)
  /// - [replyToAuthorPubkey]: Public key of parent comment author
  /// - [mentionedPubkeys]: Optional full hex pubkeys to publish as generic
  ///   mention `p` tags.
  /// - [emojiTags]: Optional NIP-30 `emoji` tags for the `:shortcode:`s in
  ///   [content], such as a sticker's.
  ///
  /// Returns the created [Comment] with its event ID.
  ///
  /// Throws [InvalidCommentContentException] if content is empty.
  /// Throws [PostCommentFailedException] if no account is signed in to post
  /// as, or if broadcasting fails.
  Future<Comment> postComment({
    required String content,
    required String rootEventId,
    required int rootEventKind,
    required String rootEventAuthorPubkey,
    String? rootAddressableId,
    String? replyToEventId,
    String? replyToAuthorPubkey,
    List<String> mentionedPubkeys = const [],
    List<List<String>> emojiTags = const [],
  }) async {
    final trimmedContent = content.trim();
    if (trimmedContent.isEmpty) {
      throw const InvalidCommentContentException('Comment cannot be empty');
    }

    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) {
      throw const PostCommentFailedException('No signed-in account');
    }

    // Build tags for NIP-22 threading
    // Uppercase tags point to root scope, lowercase to parent item
    final tags = <List<String>>[
      // Root scope tags (uppercase) - always point to the original event
      ['E', rootEventId, '', rootEventAuthorPubkey],
      // Include A tag for addressable events (Kind 30000-39999)
      // This ensures comments can be found by clients querying by either E or A
      // NIP-22: A tags use 3 elements [A, address, relay_hint]
      if (rootAddressableId != null && rootAddressableId.isNotEmpty)
        ['A', rootAddressableId, ''],
      ['K', rootEventKind.toString()],
      ['P', rootEventAuthorPubkey],
      // Parent item tags (lowercase)
      if (replyToEventId != null && replyToAuthorPubkey != null) ...[
        // Replying to another comment
        ['e', replyToEventId, '', replyToAuthorPubkey],
        ['k', _commentKind.toString()],
        ['p', replyToAuthorPubkey],
      ] else ...[
        // Top-level comment - parent is the same as root
        ['e', rootEventId, '', rootEventAuthorPubkey],
        // Include lowercase 'a' tag for addressable events too
        // NIP-22: a tags use 3 elements [a, address, relay_hint]
        if (rootAddressableId != null && rootAddressableId.isNotEmpty)
          ['a', rootAddressableId, ''],
        ['k', rootEventKind.toString()],
        ['p', rootEventAuthorPubkey],
      ],
      ..._buildMentionTags(
        mentionedPubkeys: mentionedPubkeys,
        excludedPubkeys: [
          rootEventAuthorPubkey,
          ?replyToAuthorPubkey,
        ],
      ),
      ..._emojiTagsOf(emojiTags),
    ];

    // Create the event
    final event = Event(
      owner,
      _commentKind,
      tags,
      trimmedContent,
    );

    try {
      // Broadcast the event (NostrClient handles signing)
      final result = await _nostrClient.publishEvent(event);

      if (result is! PublishSuccess) {
        throw const PostCommentFailedException('Failed to publish comment');
      }
      final sentEvent = result.event;

      _adjustCachedCommentCount(
        rootEventId,
        1,
        rootAddressableId: rootAddressableId,
      );
      final videoMetadata = _parseVideoMetadataFromImetaTags(sentEvent.tags);

      final comment = Comment(
        id: sentEvent.id,
        content: trimmedContent,
        authorPubkey: sentEvent.pubkey,
        createdAt: sentEvent.createdAtDateTime,
        rootEventId: rootEventId,
        rootAuthorPubkey: rootEventAuthorPubkey,
        rootAddressableId: rootAddressableId,
        replyToEventId: replyToEventId,
        replyToAuthorPubkey: replyToAuthorPubkey,
        videoUrl: videoMetadata.videoUrl,
        thumbnailUrl: videoMetadata.thumbnailUrl,
        videoDimensions: videoMetadata.videoDimensions,
        videoDuration: videoMetadata.videoDuration,
        videoBlurhash: videoMetadata.videoBlurhash,
        videoSha256: videoMetadata.videoSha256,
        stickerTags: _stickerTagsOf(sentEvent.tags),
        contentWarningTags: _contentWarningTagsOf(sentEvent.tags),
        emojiTags: _emojiTagsOf(sentEvent.tags),
      );

      // Retain so a comment-sheet reopen shows the user's own comment even
      // while the REST read source has not yet indexed it (#5598).
      _recordRecentlyPostedComment(rootEventId, comment);

      return comment;
    } on CommentsRepositoryException {
      rethrow;
    } on Exception catch (e) {
      throw PostCommentFailedException('Failed to post comment: $e');
    }
  }

  /// Gets the comment count for an event from NIP-45 COUNT requests.
  ///
  /// Parameters:
  /// - [rootEventId]: The ID of the event to count comments for
  /// - [rootAddressableId]: Optional addressable identifier for the root event
  ///   (format: `kind:pubkey:d-tag`). When provided, counts comments from both
  ///   E and A tag queries to get an accurate total.
  /// - [includeVideoReplies]: Whether to include Kind 34236 video replies in
  ///   the count. Defaults to `false` so text-only callers do not inflate the
  ///   comment badge with reply-only videos.
  ///
  /// Returns the number of comments on the event, or `null` when the count is
  /// unknown because a relay did not answer. When both the E and A counts are
  /// needed and only one answers, the result is `null` too: the answer is the
  /// larger of the two, and one side alone is only a floor. Nothing is cached
  /// for an unknown count, so the next call asks again.
  ///
  /// A count some relay did not settle is returned but not cached, so the next
  /// call asks again.
  ///
  /// Throws [CountCommentsFailedException] if counting fails for any other
  /// reason.
  Future<int?> getCommentsCount(
    String rootEventId, {
    String? rootAddressableId,
    bool includeVideoReplies = false,
  }) async {
    final cached = _readCachedCommentCount(
      rootEventId,
      rootAddressableId: rootAddressableId,
    );
    if (cached != null) return cached;

    try {
      // NIP-22: Filter by Kind 1111 and uppercase E tag
      final filterByE = Filter(
        kinds: _threadKinds(includeVideoReplies: includeVideoReplies),
        uppercaseE: [rootEventId],
      );

      int count;
      bool isComplete;

      // If we have an addressable ID, also query by uppercase A tag
      if (rootAddressableId != null && rootAddressableId.isNotEmpty) {
        final filterByA = Filter(
          kinds: _threadKinds(includeVideoReplies: includeVideoReplies),
          uppercaseA: [rootAddressableId],
        );

        // Run both COUNT queries in parallel. The larger count avoids
        // counting overlapping tags twice, but can miss disjoint matches.
        final results = await Future.wait([
          _nostrClient.countEvents([filterByE]),
          _nostrClient.countEvents([filterByA]),
        ]);

        // Return the maximum of the two counts
        // (since comments should have at least one of these tags)
        final countByE = results[0].count;
        final countByA = results[1].count;
        count = countByE > countByA ? countByE : countByA;
        isComplete = results.every((result) => result.isComplete);
      } else {
        final result = await _nostrClient.countEvents([filterByE]);
        count = result.count;
        isComplete = result.isComplete;
      }

      // A COUNT a relay did not settle is a floor: show it, then ask again.
      if (isComplete) {
        _writeCachedCommentCount(
          rootEventId,
          count,
          rootAddressableId: rootAddressableId,
        );
      }
      return count;
    } on CountUnavailableException {
      return null;
    } on Exception catch (e) {
      throw CountCommentsFailedException('Failed to count comments: $e');
    }
  }

  /// Updates the cached comment count for a root event.
  ///
  /// Called by the UI layer (e.g. after the comments sheet is dismissed)
  /// to keep the cache in sync with the authoritative count from the
  /// loaded comment thread. This avoids a stale NIP-45 COUNT when the
  /// user scrolls back to the same video.
  ///
  /// Pass [rootAddressableId] for addressable videos so the count
  /// survives a future metadata edit that changes the event id.
  void updateCachedCommentCount(
    String rootEventId,
    int count, {
    String? rootAddressableId,
  }) {
    _writeCachedCommentCount(
      rootEventId,
      count,
      rootAddressableId: rootAddressableId,
    );
  }

  /// Clears the in-memory comment count cache and the recently-posted-comment
  /// self-heal buffer.
  ///
  /// Should be called on logout so stale counts and a previous user's pending
  /// comments are not served after re-login.
  void clearCommentCountCache() {
    _commentCountCache.clear();
    _commentCountCacheByAddressableId.clear();
    _recentlyPostedComments.clear();
  }

  /// Reads the cached comment count, checking event-id first then the
  /// addressable-id companion cache. Returns `null` on a full miss.
  int? _readCachedCommentCount(
    String rootEventId, {
    String? rootAddressableId,
  }) {
    final byEventId = _commentCountCache[rootEventId];
    if (byEventId != null) return byEventId;
    if (rootAddressableId == null || rootAddressableId.isEmpty) return null;
    return _commentCountCacheByAddressableId[rootAddressableId];
  }

  /// Writes [count] into both caches when [rootAddressableId] is provided.
  /// Otherwise writes only the event-id cache.
  void _writeCachedCommentCount(
    String rootEventId,
    int count, {
    String? rootAddressableId,
  }) {
    _commentCountCache[rootEventId] = count;
    if (rootAddressableId != null && rootAddressableId.isNotEmpty) {
      _commentCountCacheByAddressableId[rootAddressableId] = count;
    }
  }

  /// Adjusts the cached comment count by [delta] (clamped at zero),
  /// dual-writing both caches. No-op if neither cache has a baseline
  /// value yet — an isolated delta without a known total would lie.
  void _adjustCachedCommentCount(
    String rootEventId,
    int delta, {
    String? rootAddressableId,
  }) {
    final current = _readCachedCommentCount(
      rootEventId,
      rootAddressableId: rootAddressableId,
    );
    if (current == null) return;
    final updated = current + delta;
    _writeCachedCommentCount(
      rootEventId,
      updated < 0 ? 0 : updated,
      rootAddressableId: rootAddressableId,
    );
  }

  /// Returns a cache-bust token for [rootEventId]'s comments REST read, or
  /// `null` when the local user has no recently-posted comment for the video.
  ///
  /// The token is the newest retained post time (microseconds), so it is stable
  /// across reads within a post window (the edge can still cache that variant)
  /// and changes when a newer comment is posted. Once [_recentlyPostedComments]
  /// prunes (merged in, deleted, or older than [_recentlyPostedRetention]), it
  /// returns `null` and reads fall back to the normal cached URL (#5854); a
  /// stale cached list cannot bring back a deleted comment because
  /// [_deletedCommentIds] filters it out.
  String? _commentsCacheBustToken(String rootEventId) {
    final pending = _recentlyPostedComments[rootEventId];
    if (pending == null || pending.isEmpty) return null;
    final latestMicros = pending
        .map((p) => p.postedAt.microsecondsSinceEpoch)
        .reduce((a, b) => a > b ? a : b);
    return latestMicros.toString();
  }

  /// Records a just-posted [comment] so [loadComments] can keep it visible on
  /// a comment-sheet reopen while the REST read source catches up (#5598).
  void _recordRecentlyPostedComment(String rootEventId, Comment comment) {
    _recentlyPostedComments.putIfAbsent(rootEventId, () => [])
      ..removeWhere((p) => p.comment.id == comment.id)
      ..add(_RecentlyPostedComment(comment, _now()));
  }

  /// Removes a deleted comment from every root's recently-posted cache.
  ///
  /// [deleteComment] may be called without a root event id, so search all
  /// roots by the globally unique Nostr event id.
  void _removeRecentlyPostedComment(String commentId) {
    for (final pending in _recentlyPostedComments.values) {
      pending.removeWhere((p) => p.comment.id == commentId);
    }
    _recentlyPostedComments.removeWhere((_, pending) => pending.isEmpty);
  }

  /// Reads the video replies to a video from funnelcake, or `null` when it
  /// cannot be asked.
  ///
  /// The REST comments are kind 1111 only, so the replies come from their own
  /// endpoint. Without it the live watch still backfills them, only later.
  Future<VideoResponsesResponse?> _loadRestVideoReplies({
    required String rootEventId,
    required int limit,
  }) async {
    try {
      return await _funnelcakeApiClient!.getVideoResponses(
        videoId: rootEventId,
        type: VideoResponseType.replies,
        limit: min(limit, _maxVideoRepliesPerRequest),
      );
    } on FunnelcakeException {
      return null;
    }
  }

  /// REST supplies the first reply page; older replies still use the relay's
  /// time cursor while text comments keep REST's revision-aware offset.
  /// Unlike first paint, paging must wait for both sources or fail without
  /// advancing either cursor: the live backfill cannot cover this old window.
  Future<VideoResponsesResponse> _loadOlderVideoReplies({
    required String rootEventId,
    required String? rootAddressableId,
    required int limit,
    required DateTime before,
  }) async {
    try {
      // An answering relay can finish a normal scrolling read even when
      // another user-configured relay is silent or refuses it. Unlike a
      // destructive replacement, paging needs no all-relays veto. Actual
      // timeout/no-participant reads below remain retryable.
      final result = await _nostrClient.queryEventsDetailed([
        Filter(
          kinds: const [EventKind.videoVertical],
          uppercaseE: [rootEventId],
          limit: limit,
          until: before.millisecondsSinceEpoch ~/ 1000,
        ),
        if (rootAddressableId != null && rootAddressableId.isNotEmpty)
          Filter(
            kinds: const [EventKind.videoVertical],
            uppercaseA: [rootAddressableId],
            limit: limit,
            until: before.millisecondsSinceEpoch ~/ 1000,
          ),
      ]);
      if (result.timedOut || result.noRelays) {
        throw const LoadCommentsFailedException(
          'Older video reply page did not finish; retry without advancing',
        );
      }
      final unique = {for (final event in result.events) event.id: event};
      return VideoResponsesResponse(
        videos: const [],
        rows: [for (final event in unique.values) event.toJson()],
        total: unique.length,
        hasMore: unique.length >= limit,
      );
    } on Exception catch (e) {
      throw LoadCommentsFailedException(
        'Failed to load older video replies: $e',
      );
    }
  }

  /// Puts [replies] on [restThread], the page the REST comments made.
  ///
  /// A page is a window of the thread, newest first, and paging resumes from
  /// the oldest comment in it. When either source has more beyond what it
  /// returned, anything older than the oldest it returned is left out so the
  /// window has no hole that paging would step over; the rest comes with the
  /// next page.
  CommentThread _mergeVideoReplies(
    CommentThread restThread,
    VideoResponsesResponse? replies,
    String rootEventId,
    int rootEventKind,
    String? rootAddressableId, {
    required List<VideoComment> restComments,
    required int offset,
    required bool repliesHaveExactTotal,
  }) {
    if (replies == null) return restThread;

    final known = {for (final comment in restThread.comments) comment.id};
    final replyComments = [
      for (final row in replies.rows)
        ?_videoReplyRowToComment(
          row,
          rootEventId,
          rootEventKind,
          rootAddressableId,
        ),
    ].where((reply) => !known.contains(reply.id)).toList();

    DateTime? floor;
    if (restThread.hasMore ?? false) {
      floor = _oldest(restThread.comments);
    }
    if (replies.hasMore) {
      final oldestReply = _oldest(replyComments);
      if (oldestReply != null &&
          (floor == null || oldestReply.isAfter(floor))) {
        floor = oldestReply;
      }
    }

    final window = floor;
    // Only advance over the REST prefix actually represented by this time
    // window. Counting the whole raw page would skip comments trimmed by the
    // reply floor, including comments on older revisions only REST can find.
    final consumed = window == null
        ? restComments.length
        : restComments
              .takeWhile(
                (comment) =>
                    comment.createdAt >= window.millisecondsSinceEpoch ~/ 1000,
              )
              .length;
    final commentMap = {
      for (final comment in [...restThread.comments, ...replyComments])
        if (window == null || !comment.createdAt.isBefore(window))
          comment.id: comment,
    };
    return _buildThreadFromComments(commentMap, rootEventId).copyWith(
      totalCount: restThread.totalCount + replies.total,
      hasMore: replies.hasMore || consumed < restComments.length
          ? true
          : restThread.hasMore,
      hasExactTotal: restThread.hasExactTotal && repliesHaveExactTotal,
      nextOffset: offset + consumed,
    );
  }

  DateTime? _oldest(List<Comment> comments) => comments.isEmpty
      ? null
      : comments
            .map((c) => c.createdAt)
            .reduce((a, b) => a.isBefore(b) ? a : b);

  /// Reads a row of funnelcake's video replies the way a relay's event is
  /// read, so a reply reads the same whichever copy arrives first.
  ///
  /// The row is the server's word and carries no signature, so it is checked
  /// before it is trusted: a video, to this video, with ids and a time that
  /// are what an event has. Anything else is `null` and costs the page
  /// nothing.
  Comment? _videoReplyRowToComment(
    Map<String, dynamic> row,
    String rootEventId,
    int rootEventKind,
    String? rootAddressableId,
  ) {
    final id = _rowHex(row['id']);
    final pubkey = _rowHex(row['pubkey']);
    final createdAt = row['created_at'];
    final tags = row['tags'];
    if (id == null ||
        pubkey == null ||
        row['kind'] != EventKind.videoVertical ||
        createdAt is! num ||
        !createdAt.isFinite ||
        createdAt < 0 ||
        createdAt > _latestDateSeconds ||
        tags is! List<dynamic>) {
      return null;
    }
    final event = Event.fromJson({
      'id': id,
      'pubkey': pubkey,
      'created_at': createdAt.toInt(),
      'kind': EventKind.videoVertical,
      'tags': [
        for (final tag in tags)
          if (tag is List<dynamic>) [for (final part in tag) '$part'],
      ],
      'content': row['content']?.toString() ?? '',
    });
    if (!_eventMatchesRoot(event, rootEventId, rootAddressableId)) return null;
    return _eventToComment(event, rootEventId, rootEventKind);
  }

  /// An id or pubkey of a row as 64 lowercase hex characters, or `null`.
  ///
  /// Funnelcake sends text, or on some endpoints the ASCII codes of it.
  String? _rowHex(Object? raw) {
    final text = switch (raw) {
      final String value => value,
      final List<dynamic> codes
          when codes.every((code) => code is int && code >= 0 && code < 128) =>
        String.fromCharCodes(codes.cast<int>()),
      _ => null,
    };
    return text != null && _hexPubkeyPattern.hasMatch(text)
        ? text.toLowerCase()
        : null;
  }

  /// Merges any retained just-posted comments for [rootEventId] into [thread]
  /// when the fetched thread does not already contain them (#5598).
  ///
  /// Self-pruning: entries already present in [thread] (the backend caught up)
  /// or older than [_recentlyPostedRetention] are dropped. Deduplication is by
  /// event id, so a later relay echo or REST refresh cannot create a duplicate
  /// row. [CommentThread.totalCount] is bumped by the number of injected
  /// comments so the count badge stays consistent with the rendered list.
  CommentThread _mergeRecentlyPostedComments(
    CommentThread thread,
    String rootEventId,
  ) {
    final pending = _recentlyPostedComments[rootEventId];
    if (pending == null || pending.isEmpty) return thread;

    final now = _now();
    pending
      ..removeWhere(
        (p) => now.difference(p.postedAt) > _recentlyPostedRetention,
      )
      ..removeWhere((p) => thread.commentCache.containsKey(p.comment.id))
      ..removeWhere((p) => _isDeleted(p.comment.id, p.comment.authorPubkey));

    if (pending.isEmpty) {
      _recentlyPostedComments.remove(rootEventId);
      return thread;
    }

    final mergedCache = <String, Comment>{
      ...thread.commentCache,
      for (final p in pending) p.comment.id: p.comment,
    };
    final mergedComments = mergedCache.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return thread.copyWith(
      comments: mergedComments,
      commentCache: Map<String, Comment>.unmodifiable(mergedCache),
      totalCount: thread.totalCount + pending.length,
    );
  }

  /// Deletes a comment by publishing a NIP-09 deletion request.
  ///
  /// Creates a Kind 5 event with an `e` tag referencing the comment
  /// and a `k` tag specifying the comment kind (1111).
  ///
  /// Parameters:
  /// - [commentId]: The ID of the comment event to delete
  /// - [rootEventId]: Optional root event ID. When provided, the cached
  ///   comment count for that root event is decremented so subsequent
  ///   [getCommentsCount] calls return the correct value.
  /// - [rootAddressableId]: Optional addressable id of the root event.
  ///   Pass alongside [rootEventId] for addressable videos so the
  ///   decrement is mirrored into the companion cache and survives a
  ///   subsequent metadata edit.
  /// - [reason]: Optional reason for the deletion
  ///
  /// The comment is treated as deleted only once a relay accepts the request.
  /// A comment already known deleted returns without publishing again:
  /// relays keep every deletion request, so a repeat would be a second
  /// permanent record and a second decrement of the cached count.
  ///
  /// Throws [DeleteCommentFailedException] if no account is signed in to
  /// delete as, if no relay accepts the request within five seconds, or if
  /// publishing it fails.
  Future<void> deleteComment({
    required String commentId,
    String? rootEventId,
    String? rootAddressableId,
    String? reason,
  }) async {
    if (_deletedCommentIds.contains(commentId)) return;
    final owner = await _nostrClient.resolvePublicKey();
    if (owner == null) {
      throw const DeleteCommentFailedException('No signed-in account');
    }
    try {
      // NIP-09: Build deletion request tags
      final tags = <List<String>>[
        ['e', commentId],
        ['k', _commentKind.toString()],
      ];

      final event = Event(
        owner,
        _deletionKind,
        tags,
        reason ?? '',
      );

      // A request no relay accepted would hide the comment for its author
      // alone, so wait for the relays' answer before treating it as deleted.
      final outcome = await _nostrClient.publishEventAwaitOk(
        event,
        timeout: _deletionPublishTimeout,
      );
      if (outcome.failed) {
        throw DeleteCommentFailedException(
          'No relay accepted the deletion request: ${outcome.summary}',
        );
      }

      _deletedCommentIds.add(commentId);
      _removeRecentlyPostedComment(commentId);

      if (rootEventId != null) {
        _adjustCachedCommentCount(
          rootEventId,
          -1,
          rootAddressableId: rootAddressableId,
        );
      }
    } on CommentsRepositoryException {
      rethrow;
    } on Exception catch (e) {
      throw DeleteCommentFailedException('Failed to delete comment: $e');
    }
  }

  /// Watches for new comments in real-time via a persistent Nostr subscription.
  ///
  /// Opens a subscription for Kind 1111 events (and Kind 34236 video replies
  /// when [includeVideoReplies]) matching the root event, returning a
  /// [Stream<Comment>] that emits each new comment as it arrives.
  ///
  /// The relay first sends what it has stored, newest first, at most
  /// [watchBackfillLimit] events per root tag; [onEose] fires when it is done.
  ///
  /// Parameters:
  /// - [rootEventId]: The ID of the root event to watch comments for
  /// - [rootEventKind]: The kind of the root event (e.g., 34236 for videos)
  /// - [rootAddressableId]: Optional addressable identifier (format:
  ///   `kind:pubkey:d-tag`). When provided, subscribes to both E and A tags.
  /// - [since]: Only receive comments created after this time
  /// - [includeVideoReplies]: Whether Kind 34236 video replies are watched too
  ///
  /// Returns a [Stream<Comment>] that emits new comments as they arrive.
  /// Each call opens a relay subscription of its own, which cancelling the
  /// stream's subscription closes.
  ///
  /// Throws [WatchCommentsFailedException] if the subscription fails.
  Stream<Comment> watchComments({
    required String rootEventId,
    required int rootEventKind,
    DateTime? since,
    String? rootAddressableId,
    void Function()? onEose,
    bool includeVideoReplies = false,
  }) {
    try {
      final sinceTimestamp = since != null
          ? since.millisecondsSinceEpoch ~/ 1000
          : null;

      // One newest-first set per root tag, kinds together: the oldest event
      // held sets where paging resumes, so the backfill must not reach back
      // further for one kind than for the other.
      final kinds = _threadKinds(includeVideoReplies: includeVideoReplies);
      final filters = <Filter>[
        Filter(
          kinds: kinds,
          uppercaseE: [rootEventId],
          since: sinceTimestamp,
          limit: watchBackfillLimit,
        ),
        if (rootAddressableId != null && rootAddressableId.isNotEmpty)
          Filter(
            kinds: kinds,
            uppercaseA: [rootAddressableId],
            since: sinceTimestamp,
            limit: watchBackfillLimit,
          ),
      ];

      final eventStream = _nostrClient.subscribe(
        filters,
        subscriptionId: _watchSubscriptionId('comments_watch', rootEventId),
        onEose: onEose,
      );

      // When dual-filter subscriptions are active (E + A tags), the same
      // comment event can arrive from both filters. Deduplicate by event ID
      // to prevent consumers from processing duplicates.
      final seenIds = <String>{};

      final filter = _blockFilter;
      final rootAuthorPubkey = _rootAuthorOf(rootAddressableId);
      return eventStream
          .where((event) => !_isDeleted(event.id, event.pubkey))
          .where((event) => seenIds.add(event.id))
          .map((event) => _eventToComment(event, rootEventId, rootEventKind))
          .where((comment) => comment != null)
          .cast<Comment>()
          .where(
            (c) =>
                !(filter?.call(
                      c.authorPubkey,
                      rootAuthorPubkey: rootAuthorPubkey,
                    ) ??
                    false),
          );
    } on Exception catch (e) {
      throw WatchCommentsFailedException('Failed to watch comments: $e');
    }
  }

  /// Watches for NIP-09 deletion requests of comments by [commentAuthors],
  /// live.
  ///
  /// Only a comment's author can delete it, so the relay is asked only for
  /// the requests of [commentAuthors], the authors of the listed comments,
  /// emitted again whenever that list changes. Nothing is asked while none is
  /// listed, and a request published from a minute before the watch began is
  /// delivered once its author is listed.
  ///
  /// Emits one [CommentDeletion] per `e` tag of each request whose `k` tag
  /// names a comment (kind 1111, and kind 34236 when [includeVideoReplies]).
  /// The stream carries no author check: hide a comment only when
  /// [CommentDeletion.appliesTo] holds. A request without a `k` tag is not
  /// seen here; [findAuthorDeletedComments] still finds it.
  ///
  /// The watch retains the previous relay subscription until its replacement
  /// finishes backfill. Cancelling the stream closes both. A subscription
  /// refusal reaches the stream as a [WatchCommentsFailedException]. A new
  /// request is sent only when an author is listed for the first time, so a
  /// watch the relay refuses or closes stays off until another author is
  /// listed or a new watch is opened.
  Stream<CommentDeletion> watchCommentDeletions({
    required String rootEventId,
    required Stream<Set<String>> commentAuthors,
    bool includeVideoReplies = false,
  }) {
    final since = _now().subtract(_liveDeletionLookback);
    final commentKinds = [
      _commentKind.toString(),
      if (includeVideoReplies) EventKind.videoVertical.toString(),
    ];
    final seenAuthors = <String>{};
    StreamSubscription<Set<String>>? authorsSubscription;
    StreamSubscription<CommentDeletion>? requests;
    StreamSubscription<CommentDeletion>? pending;
    late final StreamController<CommentDeletion> deletions;

    void reportFailure(Object error, StackTrace stackTrace) {
      deletions.addError(
        WatchCommentsFailedException(
          'Failed to watch comment deletions: $error',
        ),
        stackTrace,
      );
    }

    void cancelDetached(StreamSubscription<CommentDeletion>? subscription) {
      unawaited(subscription?.cancel().catchError(reportFailure));
    }

    void watch(Set<String> authors) {
      // Relays match authors as lowercase hex, and a REST key can arrive in
      // upper case.
      final listed = {for (final author in authors) author.toLowerCase()};
      // Unrelated sheet state changes must not retry a refused filter.
      if (seenAuthors.containsAll(listed)) return;
      seenAuthors.addAll(listed);
      late final StreamSubscription<CommentDeletion> opened;
      try {
        opened =
            _commentDeletionRequests(
              rootEventId: rootEventId,
              authors: seenAuthors.toList(),
              commentKinds: commentKinds,
              since: since,
              onEose: () {
                if (!identical(pending, opened)) return;
                final replaced = requests;
                requests = opened;
                pending = null;
                cancelDetached(replaced);
              },
            ).listen(
              deletions.add,
              onError: reportFailure,
              onDone: () {
                if (identical(pending, opened)) {
                  pending = null;
                }
                if (identical(requests, opened)) {
                  requests = null;
                }
              },
            );
      } on Exception catch (error, stackTrace) {
        reportFailure(error, stackTrace);
        return;
      }
      final superseded = pending;
      pending = opened;
      cancelDetached(superseded);
    }

    deletions = StreamController<CommentDeletion>(
      onListen: () => authorsSubscription = commentAuthors.listen(
        watch,
        onError: deletions.addError,
      ),
      onCancel: () async {
        final candidate = pending;
        pending = null;
        await Future.wait(
          [
            authorsSubscription?.cancel(),
            requests?.cancel(),
            candidate?.cancel(),
          ].nonNulls,
        );
      },
    );
    return deletions.stream;
  }

  /// The relay's deletion requests by [authors] for comments of
  /// [commentKinds], published from [since].
  Stream<CommentDeletion> _commentDeletionRequests({
    required String rootEventId,
    required List<String> authors,
    required List<String> commentKinds,
    required DateTime since,
    required void Function() onEose,
  }) => _nostrClient
      .subscribe(
        [
          Filter(
            kinds: const [_deletionKind],
            authors: authors,
            k: commentKinds,
            since: since.millisecondsSinceEpoch ~/ 1000,
          ),
        ],
        subscriptionId: _watchSubscriptionId(
          'comment_deletions_watch',
          rootEventId,
        ),
        handleDeletionRequests: false,
        onEose: onEose,
      )
      .where((event) => event.kind == _deletionKind)
      .expand(
        (request) => [
          for (final tag in request.tags)
            if (tag.length >= 2 && tag[0] == 'e')
              CommentDeletion(
                commentId: tag[1],
                requesterPubkey: request.pubkey,
              ),
        ],
      )
      .map(_rememberDeletionRequest);

  /// A subscription id of its own for one watch of [rootEventId].
  ///
  /// The client hands a second caller of an open id the same subscription,
  /// without its stored events or EOSE, and closing it ends it for both
  /// (#9690).
  static String _watchSubscriptionId(String prefix, String rootEventId) {
    final id =
        '${scopedSubscriptionId(prefix, rootEventId)}_'
        '${StringUtil.rndSecureNameStr(_watchTokenLength)}';
    assert(
      id.length <= nip01MaxSubscriptionIdLength,
      'Subscription id "$id" is ${id.length} characters, over NIP-01\'s '
      '$nip01MaxSubscriptionIdLength',
    );
    return id;
  }

  CommentDeletion _rememberDeletionRequest(CommentDeletion deletion) {
    final requester = deletion.requesterPubkey.toLowerCase();
    final requesters =
        (_deletionRequesters.remove(deletion.commentId) ?? <String>{})
          ..remove(requester)
          ..add(requester);
    while (requesters.length > _maxRequestersPerComment) {
      requesters.remove(requesters.first);
    }
    _deletionRequesters[deletion.commentId] = requesters;
    while (_deletionRequesters.length > _maxRememberedDeletionRequests) {
      _deletionRequesters.remove(_deletionRequesters.keys.first);
    }
    return deletion;
  }

  /// Whether the comment [commentId] by [authorPubkey] is hidden as deleted.
  bool _isDeleted(String commentId, String authorPubkey) =>
      _deletedCommentIds.contains(commentId) ||
      (_deletionRequesters[commentId]?.contains(authorPubkey.toLowerCase()) ??
          false);

  /// Loads comments authored by a specific user across all videos.
  ///
  /// Returns a page of comments sorted newest first, without the ones their
  /// author deleted. Supports cursor-based pagination via [before]: pass the
  /// page's [AuthorCommentsPage.activityCursor] for exact index pagination,
  /// and the page's [AuthorCommentsPage.nextCursor] minus one second as
  /// [before] for relays. [before] is inclusive, so the list would otherwise
  /// never end. Relay pages can overlap.
  ///
  /// By default this returns text comments only. Callers that render a
  /// dedicated video-replies surface should opt in with
  /// [includeVideoReplies].
  ///
  /// Throws:
  ///
  /// * [LoadCommentsByAuthorFailedException] if the query fails, or if a relay
  ///   did not finish its answer and there is nothing to show or go on from. A
  ///   relay that refused the request does not count once another one answered.
  Future<AuthorCommentsPage> loadCommentsByAuthor({
    required String authorPubkey,
    int limit = _authorCommentsLimit,
    DateTime? before,
    String? activityCursor,
    bool includeVideoReplies = false,
  }) async {
    try {
      final untilTimestamp = before != null
          ? before.millisecondsSinceEpoch ~/ 1000
          : null;

      final indexPage = await _loadAuthorCommentsFromIndex(
        authorPubkey: authorPubkey,
        limit: limit,
        untilTimestamp: untilTimestamp,
        activityCursor: activityCursor,
        includeVideoReplies: includeVideoReplies,
      );
      if (indexPage != null) return indexPage;

      final filter = Filter(
        kinds: _threadKinds(includeVideoReplies: includeVideoReplies),
        authors: [authorPubkey],
        limit: limit,
        until: untilTimestamp,
      );

      final read = await _nostrClient.readEvents(
        [filter],
        requireAllRelaysSettled: true,
        timeout: before == null
            ? _newestAuthorCommentsReadCap
            : _authorCommentsReadCap,
        silentRelayTimeout: _authorCommentsSilenceBound,
      );
      final comments = read.events
          .map(_eventToCommentFromRawEvent)
          .whereType<Comment>()
          .toList();
      await findAuthorDeletedComments(comments);

      final deleted = {
        for (final comment in comments)
          if (_isDeleted(comment.id, comment.authorPubkey)) comment.id,
      };
      final kept =
          comments.where((comment) => !deleted.contains(comment.id)).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final answered = read.answeredNetworkRelayCount > 0;
      // An empty answer can still say there are more comments, or have spent
      // its limit on events nobody asked for. Any answer can say that some need
      // a login, which counts as a refusal: those can be newer than what the
      // relay sent.
      final withEvents = {for (final relay in read.relays) relay.url};
      final needLogin = read.authRestrictedRelays.toSet();
      final heldBack = {
        ...read.moreRelays,
        ...read.cappedWithoutEvents.where((url) => !needLogin.contains(url)),
      }.difference(withEvents);
      final withheld = {...heldBack, ...needLogin};
      final finished =
          answered &&
          withheld.isEmpty &&
          (read.isComplete || NostrClient.isSettledByRefusals(read));
      final reasons = read.closedRelayReasons;
      // A login that never completes holds the read until it is cut off. The
      // relay can have refused with either reason before it.
      final loginNeverCompleted =
          read.endedBy == QueryEnd.deadline &&
          read.unansweredRelayCount == 0 &&
          (reasons.containsValue('auth-required') ||
              reasons.containsValue('restricted'));
      final answeredInFull = read.answeredRelays.any(
        (url) => !withheld.contains(url),
      );
      // `error` is an answer that broke off, not a refusal: the relay may hold
      // the comments the others don't have.
      final refused =
          answered &&
          answeredInFull &&
          heldBack.isEmpty &&
          (read.isComplete ||
              read.endedBy == QueryEnd.relayClosed ||
              loginNeverCompleted) &&
          !reasons.containsValue('error');
      final nextCursor = _authorCommentsCursor(read, limit: limit);
      if (!finished && !refused && nextCursor == null && kept.isEmpty) {
        throw LoadCommentsByAuthorFailedException(
          'A relay did not finish its answer (${read.endedBy.name})',
          deleted,
        );
      }

      return AuthorCommentsPage(
        comments: kept,
        nextCursor: nextCursor,
        relaysAnswered: finished && read.unsentNetworkRelayCount == 0,
        answeringRelays: read.answeredRelays.toSet().difference(withheld),
        deletedCommentIds: deleted,
      );
    } on LoadCommentsByAuthorFailedException {
      rethrow;
    } on Exception catch (e) {
      throw LoadCommentsByAuthorFailedException(e.toString());
    }
  }

  /// Reads one page of [authorPubkey]'s comments from the activity index, or
  /// returns null when the relays should be read instead: text-only reads,
  /// no index client, the signed-in author's own comments, or an index error.
  ///
  /// The signed-in author stays on local cache and relays so newly posted
  /// comments and video replies appear without index lag. Ownership comes
  /// from the session callback when wired, because [NostrClient.publicKey] is
  /// a cache that can be empty before the signer is ready.
  Future<AuthorCommentsPage?> _loadAuthorCommentsFromIndex({
    required String authorPubkey,
    required int limit,
    required int? untilTimestamp,
    required String? activityCursor,
    required bool includeVideoReplies,
  }) async {
    final client = _funnelcakeApiClient;
    if (!includeVideoReplies || client == null) return null;
    final signedInPubkey = _viewerPubkey != null
        ? _viewerPubkey()
        : _nostrClient.publicKey;
    final isOwnAuthor =
        signedInPubkey != null &&
        signedInPubkey.isNotEmpty &&
        signedInPubkey.toLowerCase() == authorPubkey.toLowerCase();
    if (isOwnAuthor) return null;

    final ProfileActivityPage page;
    try {
      page = await client.getProfileActivity(
        authorPubkey,
        ProfileActivity.comments,
        limit: limit,
        until: activityCursor == null ? untilTimestamp : null,
        cursor: activityCursor,
      );
    } on FunnelcakeException {
      // Keep the time bound when relays cannot use an index cursor.
      return null;
    }

    final comments = page.events
        .map(_eventToCommentFromRawEvent)
        .whereType<Comment>()
        .toList();
    // The index applies author deletions. Locally observed tombstones still
    // count while it catches up; the NIP-09 read runs after display instead.
    final deleted = {
      for (final comment in comments)
        if (_isDeleted(comment.id, comment.authorPubkey)) comment.id,
    };
    final kept =
        comments.where((comment) => !deleted.contains(comment.id)).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    // Advance over the raw page even if every entry was filtered out.
    final nextCursor = page.events.isEmpty || page.nextCursor == null
        ? null
        : page.events
              .map((event) => event.createdAtDateTime)
              .reduce((a, b) => a.isBefore(b) ? a : b);

    return AuthorCommentsPage(
      comments: kept,
      nextCursor: nextCursor,
      activityCursor: page.nextCursor,
      deletedCommentIds: deleted,
      visibilityDenied: page.visibilityDenied,
      requiresDeletionCheck: kept.isNotEmpty,
    );
  }

  /// Where the page after [read] starts, or null when [read] found nothing
  /// older to go on to.
  ///
  /// Each relay sends its newest events first and may stop before the limit,
  /// so what they sent is complete only down to the latest of their oldest
  /// events. Saved events alone lead on only from a full page of them.
  static DateTime? _authorCommentsCursor(
    QueryResult read, {
    required int limit,
  }) {
    if (read.relays.isEmpty && read.events.length < limit) return null;
    final reached = [
      if (read.events.isNotEmpty)
        read.events.map((event) => event.createdAt).reduce(min),
      for (final relay in read.relays) relay.oldestCreatedAt,
    ];
    return DateTime.fromMillisecondsSinceEpoch(
      reached.reduce(max) * 1000,
      isUtc: true,
    );
  }

  /// Removes comments authored by blocked/muted users from a thread.
  ///
  /// Replies to filtered comments are kept — consumers that build threaded
  /// views already treat orphaned replies (missing parent) as root-level items.
  /// The original [CommentThread.totalCount] (server-authoritative) is
  /// preserved so pagination logic remains correct.
  CommentThread _filterThread(
    CommentThread thread, {
    required String? rootAddressableId,
  }) {
    final filter = _blockFilter;
    if (filter == null) return thread;
    final rootAuthorPubkey = _rootAuthorOf(rootAddressableId);
    final filtered = thread.comments
        .where(
          (c) => !filter(c.authorPubkey, rootAuthorPubkey: rootAuthorPubkey),
        )
        .toList();
    if (filtered.length == thread.comments.length) return thread;
    return thread.copyWith(
      comments: filtered,
      commentCache: Map<String, Comment>.unmodifiable({
        for (final c in filtered) c.id: c,
      }),
    );
  }

  /// The owner named in [rootAddressableId], which the caller asked for, so
  /// unlike a comment's own `P` tag a commenter cannot forge it.
  static String? _rootAuthorOf(String? rootAddressableId) =>
      rootAddressableId == null
      ? null
      : CommentModerationRepository.ownerOf(rootAddressableId);

  /// Returns the ids of [comments] whose own author published a NIP-09
  /// deletion request naming them, including ones found earlier, and hides
  /// those comments from every later read and from [watchComments]. Only
  /// comments not already known to be deleted are looked up.
  ///
  /// A relay that receives the request before it has indexed the comment goes
  /// on serving the comment until a later batch, and so does every read source
  /// built on it (#7048). NIP-09 has the client hide the comment, and requires
  /// the request's pubkey to match the comment's first, so a request naming
  /// someone else's comment changes nothing.
  ///
  /// [loadComments] does not wait for this lookup, so a page paints before a
  /// relay answers; call this once the page is shown. Asks about at most 50
  /// comments per relay query, one query at a time. Fails open: a query that
  /// errors hides nothing from its comments.
  Future<Set<String>> findAuthorDeletedComments(
    Iterable<Comment> comments,
  ) async {
    final deleted = <String>{};
    final authorById = <String, String>{};
    for (final comment in comments) {
      if (_isDeleted(comment.id, comment.authorPubkey)) {
        deleted.add(comment.id);
      } else {
        authorById[comment.id] = comment.authorPubkey.toLowerCase();
      }
    }

    // One batch at a time: the lookups share the client's small query pool.
    final ids = authorById.keys.toList();
    for (var start = 0; start < ids.length; start += _deletionLookupBatchSize) {
      final found = await _findAuthorDeletedIn(
        ids.skip(start).take(_deletionLookupBatchSize).toList(),
        authorById,
      );
      _deletedCommentIds.addAll(found);
      deleted.addAll(found);
    }
    return deleted;
  }

  /// Looks up deletion requests for one batch of [ids], whose authors are in
  /// [authorById]. Fails open: an unanswered batch hides none of its comments.
  Future<Set<String>> _findAuthorDeletedIn(
    List<String> ids,
    Map<String, String> authorById,
  ) async {
    final List<Event> requests;
    try {
      requests = await _nostrClient.queryEvents([
        Filter(
          kinds: const [_deletionKind],
          authors: {for (final id in ids) authorById[id]!}.toList(),
          e: ids,
        ),
      ], timeout: _deletionLookupTimeout);
    } on Exception {
      // Fail open: without an answer the comments stay as their source sent.
      return const <String>{};
    }

    final deleted = <String>{};
    for (final request in requests) {
      if (request.kind != _deletionKind) continue;
      final requester = request.pubkey.toLowerCase();
      for (final tag in request.tags) {
        if (tag.length < 2 || tag[0] != 'e') continue;
        if (authorById[tag[1]] == requester) deleted.add(tag[1]);
      }
    }
    return deleted;
  }

  /// Drops comments hidden as deleted from [thread], lowering
  /// [CommentThread.totalCount] by the number dropped since the source
  /// counted them too.
  CommentThread _dropDeletedComments(CommentThread thread) {
    if (_deletedCommentIds.isEmpty && _deletionRequesters.isEmpty) {
      return thread;
    }
    final kept = thread.comments
        .where((c) => !_isDeleted(c.id, c.authorPubkey))
        .toList();
    final dropped = thread.comments.length - kept.length;
    if (dropped == 0) return thread;
    final totalCount = thread.totalCount - dropped;
    return thread.copyWith(
      comments: kept,
      commentCache: Map<String, Comment>.unmodifiable({
        for (final c in kept) c.id: c,
      }),
      totalCount: totalCount < 0 ? 0 : totalCount,
    );
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Converts a raw Nostr event to a Comment by extracting root info
  /// from the event's own NIP-22 tags.
  ///
  /// Unlike [_eventToComment] which requires root context from the caller,
  /// this method reads the uppercase `E` and `K` tags directly from the event.
  /// Returns `null` if the required root tags are missing.
  Comment? _eventToCommentFromRawEvent(Event event) {
    try {
      String? rootEventId;
      String? rootEventKind;

      for (final rawTag in event.tags) {
        final tag = rawTag as List<dynamic>;
        if (tag.length < 2) continue;
        final tagType = tag[0] as String;
        final tagValue = tag[1] as String;

        if (tagType == 'E') {
          rootEventId = tagValue;
        } else if (tagType == 'K') {
          rootEventKind = tagValue;
        }
      }

      if (rootEventId == null || rootEventKind == null) return null;

      final kind = int.tryParse(rootEventKind);
      if (kind == null) return null;

      return _eventToComment(event, rootEventId, kind);
    } on Exception {
      return null;
    }
  }

  /// Converts a Nostr event to a Comment model using NIP-22 format.
  Comment? _eventToComment(Event event, String rootEventId, int rootEventKind) {
    try {
      String? parsedRootEventId;
      String? parsedRootAddressableId;
      String? replyToEventId;
      String? replyToAddressableId;
      String? rootAuthorPubkey;
      String? replyToAuthorPubkey;
      String? parentKind;

      // Parse NIP-22 tags to determine comment relationships
      // Uppercase tags (E, A, K, P) = root scope
      // Lowercase tags (e, a, k, p) = parent item
      for (final rawTag in event.tags) {
        final tag = rawTag as List<dynamic>;
        if (tag.length < 2) continue;

        final tagType = tag[0] as String;
        final tagValue = tag[1] as String;

        switch (tagType) {
          case 'E':
            // Root event ID (uppercase = root scope)
            parsedRootEventId = tagValue;
            if (tag.length >= 4) {
              rootAuthorPubkey = tag[3] as String;
            }
          case 'A':
            // Root addressable ID (uppercase = root scope)
            // Format: kind:pubkey:d-tag
            parsedRootAddressableId = tagValue;
          case 'P':
            // Root author pubkey (uppercase = root scope)
            rootAuthorPubkey ??= tagValue;
          case 'e':
            // A video can cite a sound after its parent. The audio marker
            // follows the event ID or its optional relay hint.
            if (tagValue.startsWith('bundled_') ||
                (tag.length == 3 && tag[2] == 'audio') ||
                (tag.length >= 4 && tag[3] == 'audio')) {
              continue;
            }
            replyToEventId = tagValue;
            if (tag.length >= 4) {
              replyToAuthorPubkey = tag[3] as String;
            }
          case 'a':
            replyToAddressableId = tagValue;
          case 'k':
            // Parent kind (lowercase = parent item)
            parentKind = tagValue;
          case 'p':
            // Parent author pubkey (lowercase = parent item)
            replyToAuthorPubkey ??= tagValue;
        }
      }

      // Extract root author pubkey from addressable ID if not found in tags
      // A tag format: kind:pubkey:d-tag
      if (rootAuthorPubkey == null && parsedRootAddressableId != null) {
        final parts = parsedRootAddressableId.split(':');
        if (parts.length >= 2) {
          rootAuthorPubkey = parts[1];
        }
      }

      // A video reply can share the root's kind, so compare its reference too.
      final isTopLevel =
          (parentKind == rootEventKind.toString() &&
              replyToAddressableId != null &&
              replyToAddressableId == parsedRootAddressableId) ||
          replyToEventId == parsedRootEventId;

      final videoMetadata = _parseVideoMetadataFromImetaTags(event.tags);

      return Comment(
        id: event.id,
        content: event.content,
        authorPubkey: event.pubkey,
        createdAt: event.createdAtDateTime,
        eventKind: event.kind,
        addressableId: _ownAddressableId(
          kind: event.kind,
          pubkey: event.pubkey,
          tags: event.tags,
        ),
        rootEventId: parsedRootEventId ?? rootEventId,
        // For top-level comments, replyToEventId should be null
        replyToEventId: isTopLevel ? null : replyToEventId,
        rootAuthorPubkey: rootAuthorPubkey ?? '',
        rootAddressableId: parsedRootAddressableId,
        replyToAuthorPubkey: isTopLevel ? null : replyToAuthorPubkey,
        videoUrl: videoMetadata.videoUrl,
        thumbnailUrl: videoMetadata.thumbnailUrl,
        videoDimensions: videoMetadata.videoDimensions,
        videoDuration: videoMetadata.videoDuration,
        videoBlurhash: videoMetadata.videoBlurhash,
        videoSha256: videoMetadata.videoSha256,
        stickerTags: _stickerTagsOf(event.tags),
        contentWarningTags: _contentWarningTagsOf(event.tags),
        emojiTags: _emojiTagsOf(event.tags),
      );
    } on Exception {
      return null;
    }
  }

  /// Builds an event's **own** addressable coordinate, or `null` when it has
  /// none.
  ///
  /// Only addressable kinds (30000-39999) have coordinates, and only when the
  /// event actually carries a `d` tag. A missing `d` must yield `null` rather
  /// than substituting the event id the way `VideoEvent` does — that would
  /// mint a well-formed coordinate addressing nothing, and a reaction tagged
  /// with it would be unresolvable (#6124).
  ///
  /// Takes raw tags rather than an [Event] so the funnelcake REST payload,
  /// which carries the same tag list on a different type, resolves identically.
  String? _ownAddressableId({
    required int kind,
    required String pubkey,
    required List<dynamic> tags,
  }) {
    if (kind < 30000 || kind > 39999) return null;
    for (final rawTag in tags) {
      final tag = rawTag as List<dynamic>;
      if (tag.length < 2 || tag[0] != 'd') continue;
      final dTag = tag[1] as String;
      return dTag.isEmpty
          ? null
          : AId(kind: kind, pubkey: pubkey, dTag: dTag).toAString();
    }
    return null;
  }

  /// Checks whether an event's uppercase `E` or `A` tag matches the queried
  /// root. This provides client-side filtering for relays that do not support
  /// NIP-22 uppercase tag filters and return all Kind 1111 events.
  bool _eventMatchesRoot(
    Event event,
    String rootEventId,
    String? rootAddressableId,
  ) {
    for (final rawTag in event.tags) {
      final tag = rawTag as List<dynamic>;
      if (tag.length < 2) continue;
      final tagType = tag[0] as String;
      final tagValue = tag[1] as String;
      if (tagType == 'E' && tagValue == rootEventId) return true;
      if (tagType == 'A' &&
          rootAddressableId != null &&
          tagValue == rootAddressableId) {
        return true;
      }
    }
    return false;
  }

  /// Builds a CommentThread from a list of Nostr events.
  ///
  /// Events that do not reference the queried root (via uppercase `E` or `A`
  /// tags) are filtered out to guard against relays that ignore uppercase tag
  /// filters.
  CommentThread _buildThreadFromEvents(
    List<Event> events,
    String rootEventId,
    int rootEventKind, {
    String? rootAddressableId,
  }) {
    final commentMap = <String, Comment>{};

    for (final event in events) {
      if (!_eventMatchesRoot(event, rootEventId, rootAddressableId)) continue;
      final comment = _eventToComment(event, rootEventId, rootEventKind);
      if (comment != null) {
        commentMap[comment.id] = comment;
      }
    }

    return _buildThreadFromComments(commentMap, rootEventId);
  }

  CommentThread _buildThreadFromRestComments(
    VideoCommentsResponse response,
    String rootEventId,
    int rootEventKind, {
    required int offset,
    String? rootAddressableId,
  }) {
    final commentMap = <String, Comment>{};

    for (final restComment in response.comments) {
      final comment = _restCommentToComment(
        restComment,
        rootEventId,
        rootEventKind,
        rootAddressableId: rootAddressableId,
      );
      if (comment != null) {
        commentMap[comment.id] = comment;
      }
    }

    final thread = _buildThreadFromComments(commentMap, rootEventId);
    return thread.copyWith(
      totalCount: response.total,
      hasMore: response.hasMore,
      hasExactTotal: response.hasExactTotal,
      nextOffset: offset + response.comments.length,
    );
  }

  Comment? _restCommentToComment(
    VideoComment restComment,
    String rootEventId,
    int rootEventKind, {
    String? rootAddressableId,
  }) {
    try {
      String? parsedRootEventId;
      String? parsedRootAddressableId;
      String? rootAuthorPubkey;
      String? parentKind;
      String? parentAddressableId;

      for (final tag in restComment.tags) {
        if (tag.length < 2) continue;
        switch (tag[0]) {
          case 'E':
            parsedRootEventId = tag[1];
            if (tag.length >= 4) {
              rootAuthorPubkey = tag[3];
            }
          case 'A':
            parsedRootAddressableId = tag[1];
          case 'P':
            rootAuthorPubkey ??= tag[1];
          case 'k':
            parentKind = tag[1];
          case 'a':
            parentAddressableId = tag[1];
        }
      }

      if (rootAuthorPubkey == null && parsedRootAddressableId != null) {
        final parts = parsedRootAddressableId.split(':');
        if (parts.length >= 2) {
          rootAuthorPubkey = parts[1];
        }
      }
      if (rootAuthorPubkey == null && rootAddressableId != null) {
        final parts = rootAddressableId.split(':');
        if (parts.length >= 2) {
          rootAuthorPubkey = parts[1];
        }
      }

      // REST names the parent from the lowercase `e` tag, which for a
      // top-level comment is the video revision it was posted on. After an
      // edit that is no longer [rootEventId], so compare the comment's own
      // root and parent references (#11203), as for relay comments.
      final parsedReplyToEventId = restComment.replyToEventId;
      final isTopLevel =
          parsedReplyToEventId == null ||
          parsedReplyToEventId == rootEventId ||
          parsedReplyToEventId == parsedRootEventId ||
          (parentKind == rootEventKind.toString() &&
              parentAddressableId != null &&
              parentAddressableId ==
                  (parsedRootAddressableId ?? rootAddressableId));
      final videoMetadata = _parseVideoMetadataFromImetaTags(restComment.tags);

      return Comment(
        id: restComment.id,
        content: restComment.content,
        authorPubkey: restComment.pubkey,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          restComment.createdAt * 1000,
        ),
        // Funnelcake's comments are kind 1111 only today, so this is null for
        // them. It is derived all the same, as the relay path does, so a
        // comments read model that widens to video replies votes with their
        // own coordinate and kind (#6124). `kind` defaults to 0 when the
        // payload omits it; map that back to null so the vote handler still
        // falls back to Kind 1111.
        eventKind: restComment.kind > 0 ? restComment.kind : null,
        addressableId: _ownAddressableId(
          kind: restComment.kind,
          pubkey: restComment.pubkey,
          tags: restComment.tags,
        ),
        rootEventId: parsedRootEventId ?? rootEventId,
        rootAuthorPubkey: rootAuthorPubkey ?? '',
        rootAddressableId: parsedRootAddressableId ?? rootAddressableId,
        replyToEventId: isTopLevel ? null : parsedReplyToEventId,
        replyToAuthorPubkey: isTopLevel ? null : restComment.replyToPubkey,
        videoUrl: videoMetadata.videoUrl,
        thumbnailUrl: videoMetadata.thumbnailUrl,
        videoDimensions: videoMetadata.videoDimensions,
        videoDuration: videoMetadata.videoDuration,
        videoBlurhash: videoMetadata.videoBlurhash,
        videoSha256: videoMetadata.videoSha256,
        stickerTags: _stickerTagsOf(restComment.tags),
        contentWarningTags: _contentWarningTagsOf(restComment.tags),
        emojiTags: _emojiTagsOf(restComment.tags),
        authorName: restComment.authorName,
        authorAvatar: restComment.authorAvatar,
        upvotes: restComment.upvotes,
        downvotes: restComment.downvotes,
      );
    } on Exception {
      return null;
    }
  }

  // Keep the wire tags for the same creator-label parser as ordinary videos.
  static List<List<String>> _contentWarningTagsOf(List<List<String>> tags) => [
    for (final tag in tags)
      if (tag
          case ['content-warning', ...] ||
              ['l', _, 'content-warning', ...] ||
              ['t', _, ...])
        List.unmodifiable(tag),
  ];

  /// The `sticker` tags among [tags], which a video reply keeps so a viewer
  /// can tap its stickers wherever it plays.
  static List<List<String>> _stickerTagsOf(List<List<String>> tags) => [
    for (final tag in tags)
      if (tag.isNotEmpty && tag.first == 'sticker') List.unmodifiable(tag),
  ];

  /// The NIP-30 `emoji` tags among [tags]: a shortcode, then the address of
  /// its image.
  static List<List<String>> _emojiTagsOf(List<List<String>> tags) => [
    for (final tag in tags)
      if (tag.length >= 3 && tag.first == 'emoji') List.unmodifiable(tag),
  ];

  _CommentVideoMetadata _parseVideoMetadataFromImetaTags(
    List<List<String>> tags,
  ) {
    String? videoUrl;
    String? thumbnailUrl;
    String? videoDimensions;
    int? videoDuration;
    String? videoBlurhash;
    String? videoSha256;

    for (final tag in tags) {
      if (tag case ['x', final hash, ...]) videoSha256 = hash;
      if (tag.isEmpty || tag.first != 'imeta') continue;

      String? imetaUrlCandidate;
      String? imetaMimeType;

      parseImetaTag(tag, (key, rawValue) {
        final value = rawValue.trim();
        switch (key) {
          case 'url':
            imetaUrlCandidate = value;
          case 'm':
            imetaMimeType = value.toLowerCase();
          case 'image':
          case 'thumb':
            thumbnailUrl = value;
          case 'dim':
            videoDimensions = value;
          case 'duration':
            videoDuration = int.tryParse(value);
          case 'blurhash':
            videoBlurhash = value;
          case 'x':
            videoSha256 ??= value;
        }
      });

      final candidate = imetaUrlCandidate;
      if (candidate != null &&
          ((imetaMimeType?.startsWith('video/') ?? false) ||
              _isVideoUrl(candidate))) {
        videoUrl = candidate;
      }
    }

    return _CommentVideoMetadata(
      videoUrl: videoUrl,
      thumbnailUrl: thumbnailUrl,
      videoDimensions: videoDimensions,
      videoDuration: videoDuration,
      videoBlurhash: videoBlurhash,
      videoSha256: videoSha256,
    );
  }

  bool _isVideoUrl(String url) =>
      switch (Uri.tryParse(url)?.path.toLowerCase()) {
        final String path
            when path.endsWith('.mp4') ||
                path.endsWith('.mov') ||
                path.endsWith('.webm') =>
          true,
        _ => false,
      };

  /// Builds a CommentThread from a map of comments.
  ///
  /// Organizes comments into a flat list sorted chronologically (newest first).
  /// Reply relationships are maintained through each Comment's
  /// replyToEventId field.
  CommentThread _buildThreadFromComments(
    Map<String, Comment> commentMap,
    String rootEventId,
  ) {
    if (commentMap.isEmpty) {
      return CommentThread.empty(rootEventId);
    }

    // Simple chronological sort: newest first
    final sortedComments = commentMap.values.toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return CommentThread(
      rootEventId: rootEventId,
      comments: sortedComments,
      totalCount: commentMap.length,
      commentCache: Map<String, Comment>.unmodifiable(commentMap),
    );
  }
}

class _CommentVideoMetadata {
  const _CommentVideoMetadata({
    this.videoUrl,
    this.thumbnailUrl,
    this.videoDimensions,
    this.videoDuration,
    this.videoBlurhash,
    this.videoSha256,
  });

  final String? videoUrl;
  final String? thumbnailUrl;
  final String? videoDimensions;
  final int? videoDuration;
  final String? videoBlurhash;
  final String? videoSha256;
}

/// A comment the local user just posted, retained briefly in
/// [CommentsRepository] so it survives a comment-sheet reopen while the REST
/// read source catches up. See [CommentsRepository] field
/// `_recentlyPostedComments` and issue #5598.
class _RecentlyPostedComment {
  _RecentlyPostedComment(this.comment, this.postedAt);

  final Comment comment;
  final DateTime postedAt;
}
