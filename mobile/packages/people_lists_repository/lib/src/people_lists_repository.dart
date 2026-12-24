// ABOUTME: Abstract interface for NIP-51 kind 30000 people-list repository.
// ABOUTME: Defines publish, sync, and delete surface without leaking clients.

import 'package:models/models.dart';
import 'package:people_lists_repository/src/people_list_publish_result.dart';
import 'package:people_lists_repository/src/people_list_search_result.dart';

/// Repository that owns NIP-51 kind `30000` people-list state.
///
/// Implementations compose a `NostrClient` for relay IO and a local cache for
/// offline reads. Callers interact with this interface only; they must not
/// reach into lower layers.
///
/// All publish operations return a [PeopleListPublishResult] that reports
/// whether at least one relay acknowledged acceptance with `OK true`. This
/// does not guarantee durable storage on that relay.
abstract interface class PeopleListsRepository {
  /// Emits the current people lists owned by [ownerPubkey], then re-emits on
  /// every subsequent cache mutation for that owner.
  ///
  /// Excludes reserved and application-managed machinery lists, and lists
  /// whose NIP-40 expiration has passed.
  Stream<List<UserList>> watchLists({required String ownerPubkey});

  /// Reads the current people lists owned by [ownerPubkey] from the cache.
  ///
  /// Excludes reserved and application-managed machinery lists, and lists
  /// whose NIP-40 expiration has passed. Ordinary mutations of any of them
  /// return a failed publish result.
  Future<List<UserList>> readLists({required String ownerPubkey});

  /// Queries relays for kind `30000` events authored by [ownerPubkey] and
  /// merges the decoded lists into the local cache.
  ///
  /// Stale relay echoes older than the locally-stored state must not overwrite
  /// newer local data.
  ///
  /// Throws `PublicPeopleListReadUnavailableException` when the relay read
  /// is inconclusive (disconnected, timed out, or failed before completion).
  /// Callers must retain cached lists and report an unavailable read rather
  /// than interpreting that exception as a successfully empty owner list.
  Future<void> syncOwner({required String ownerPubkey});

  /// Creates a new people list for [ownerPubkey] with the given metadata and
  /// optional [initialPubkeys].
  Future<PeopleListPublishResult> createList({
    required String ownerPubkey,
    required String name,
    String? description,
    String? imageUrl,
    Iterable<String> initialPubkeys = const [],
  });

  /// Updates the public title and description, preserving membership and all
  /// other source tags/content except a `client` tag, which the signing path
  /// re-adds per the attribution setting. An empty [description] removes that
  /// tag.
  Future<PeopleListPublishResult> updateList({
    required String ownerPubkey,
    required String listId,
    required String name,
    required String description,
  });

  /// Updates the list's name and optional description while preserving all
  /// other source tags except `client`, their positions, and opaque content.
  ///
  /// An absent or blank [description] removes that tag. Writes share the
  /// owner's acknowledged mutation queue with [updateList] and membership
  /// edits. Returns [PeopleListPublishStatus.noop] when neither value changes.
  Future<PeopleListPublishResult> updateListInfo({
    required String ownerPubkey,
    required String listId,
    required String name,
    String? description,
  });

  /// Adds [pubkey] to the list identified by [listId] and publishes the
  /// replacement event.
  ///
  /// Returns a [PeopleListPublishResult] with status
  /// [PeopleListPublishStatus.noop] when [pubkey] is already a member.
  Future<PeopleListPublishResult> addPubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
  });

  /// Removes [pubkey] from the list identified by [listId] and publishes the
  /// replacement event.
  ///
  /// Returns a [PeopleListPublishResult] with status
  /// [PeopleListPublishStatus.noop] when [pubkey] is not a member.
  Future<PeopleListPublishResult> removePubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
  });

  /// Publishes a NIP-09 kind `5` deletion event for the list identified by
  /// [listId] and tombstones the list locally once submission succeeds.
  ///
  /// Reconciliation is best-effort: an inconclusive relay read does not prevent
  /// deletion, whose timestamp advances beyond the newest known revision.
  Future<PeopleListPublishResult> deleteList({
    required String ownerPubkey,
    required String listId,
  });

  /// Searches public kind `30000` people lists for [query], FunnelCake's list
  /// index first.
  ///
  /// When the index answers, its lists are the result, at most [limit] in the
  /// server's order (every word of [query] matching the title or
  /// description), and no relay is read. Each result's [UserList.pubkeys] is
  /// then a preview of at most five members, and
  /// [PeopleListSearchResult.memberCount] counts them all. The index leaves
  /// out lists published since its last refresh, which runs every 30
  /// minutes.
  ///
  /// When the index is unconfigured, fails or does not answer in time, the
  /// discovery relays are searched instead, for lists whose decoded name or
  /// description contains [query] (case-insensitive). That search fetches at
  /// least 500 candidates independently of the displayed [limit], and is
  /// bounded to that recent candidate window.
  ///
  /// The stream emits **at most one** list of [PeopleListSearchResult]. When
  /// the query is blank, or when no list matches the filters, the stream
  /// closes without emitting.
  ///
  /// Results are filtered so that:
  /// * lists with no `p` tag members are excluded,
  /// * app-managed lists (`d=block`, `d=notify`) and other clients'
  ///   machinery sets are excluded,
  /// * lists whose author has never posted on Divine are excluded, except
  ///   [viewerPubkey]'s own — kind `30000` is every client's follow-set kind,
  ///   so the author having posted here is what ties a list to Divine,
  /// * duplicates sharing the addressable coordinate
  ///   (`kind:ownerPubkey:d-tag`) keep the newest by `updatedAt`.
  ///
  /// An inconclusive relay read throws
  /// `PublicPeopleListReadUnavailableException` rather than reporting no
  /// matches. Cancelling before the read completes discards its outcome,
  /// failure included.
  /// Deployment-configured exclusions affect search/discovery only.
  ///
  /// Two owners publishing a list with the same `d` tag both survive the
  /// dedup — [PeopleListSearchResult.ownerPubkey] preserves the distinction.
  Stream<List<PeopleListSearchResult>> searchPublicLists(
    String query, {
    int limit = 50,
    String? viewerPubkey,
  });

  /// Discovers one page of public kind `30000` people lists, FunnelCake's
  /// list index first, at most [limit] of them from the index. [cursor] is the
  /// [PeopleListDiscoveryPage.nextCursor] of the page before; without it, the
  /// first page.
  ///
  /// The index's lists come in its order, most recently updated first today,
  /// each holding a preview of at most five members, with
  /// [PeopleListSearchResult.memberCount] counting them all; the index keeps
  /// only lists whose owner has posted a video. For the first page only, when
  /// it is unconfigured, fails or does not answer in time, the discovery
  /// relays stand in, with the same relay query, decoding, filtering, author
  /// check, and addressable-coordinate dedup as [searchPublicLists], without
  /// the text match, newest first by `updatedAt`, and with no next page.
  /// [relayLimit] sets the relay event window independently of the index page
  /// size and defaults to [limit].
  ///
  /// Lists authored by [excludeAuthor] are dropped, so a discovery surface
  /// can keep the viewer's own lists on their profile instead. A page can
  /// therefore hold fewer than [limit] lists, or none, and still have a next
  /// page.
  ///
  /// With [onlyMadeInDivine], only lists whose latest revision names Divine
  /// in its `client` tag (NIP-89) are kept: the index is asked for them, on
  /// every page, and the relays' lists are checked with the same rule
  /// (`Nip89ClientTag.namesDivine`). When the relays stand in and hold no
  /// list made in Divine, before the author check, throws
  /// `PublicPeopleListReadUnavailableException` rather than answer "none":
  /// Divine's relay may just have missed the deadline. Without it, lists from
  /// every app come back.
  ///
  /// For a page after the first, throws
  /// `PublicPeopleListReadUnavailableException` when the index is not
  /// configured, and rethrows the index's read failure.
  Future<PeopleListDiscoveryPage> discoverPublicLists({
    int limit = 50,
    int? relayLimit,
    String? cursor,
    String? excludeAuthor,
    bool onlyMadeInDivine = false,
  });

  /// Fetches one public kind `30000` list addressed by author + `d` tag.
  ///
  /// Re-checks both against each result because relay/cache filter support
  /// can be loose, and dedup keeps the newest replaceable version. Returns
  /// `null` when relays hold no matching decodable list.
  Future<UserList?> fetchPublicList({
    required String ownerPubkey,
    required String listId,
  });

  /// Emits the public lists [viewerPubkey] follows, oldest follow first,
  /// then re-emits on every follow, unfollow or refreshed copy.
  ///
  /// Following is local to this device, like following a video list: nothing
  /// is published. Lists whose owner the viewer has blocked are left out, and
  /// so is a follow whose copy is not held at the moment, until
  /// [syncFollowedLists] brings it back.
  Stream<List<PeopleListSearchResult>> watchFollowedLists({
    required String viewerPubkey,
  });

  /// Reads the public lists [viewerPubkey] follows, oldest follow first,
  /// under the same rules as [watchFollowedLists].
  Future<List<PeopleListSearchResult>> readFollowedLists({
    required String viewerPubkey,
  });

  /// Whether [viewerPubkey] follows the list [ownerPubkey] published as
  /// [listId].
  ///
  /// This is the follow itself, so it holds while the copy is not held —
  /// after a cache reset, until [syncFollowedLists] brings it back — and
  /// while the owner is blocked, both of which leave the list out of
  /// [readFollowedLists].
  Future<bool> isFollowingList({
    required String viewerPubkey,
    required String ownerPubkey,
    required String listId,
  });

  /// Follows [list], published by [ownerPubkey], on behalf of [viewerPubkey],
  /// keeping a read-only copy so its members are known offline.
  ///
  /// Following a list that is already followed keeps its place.
  Future<void> followList({
    required String viewerPubkey,
    required String ownerPubkey,
    required UserList list,
  });

  /// Stops [viewerPubkey] following the list [ownerPubkey] published as
  /// [listId]. A no-op when it is not followed.
  Future<void> unfollowList({
    required String viewerPubkey,
    required String ownerPubkey,
    required String listId,
  });

  /// Re-reads every list [viewerPubkey] follows from relays, replacing the
  /// copies that have a newer revision and restoring the ones a cache reset
  /// removed, so a followed list keeps up with the members its owner adds and
  /// removes.
  ///
  /// A relay failure is logged and leaves the stored copies as they are; a
  /// list relays no longer hold keeps its last copy. Never throws for a relay
  /// failure.
  /// Concurrent calls share a refresh. Results are discarded when every
  /// caller's [isCancelled] predicate is true; relay requests remain bounded
  /// by their read timeout.
  Future<void> syncFollowedLists({
    required String viewerPubkey,
    bool Function()? isCancelled,
  });
}
