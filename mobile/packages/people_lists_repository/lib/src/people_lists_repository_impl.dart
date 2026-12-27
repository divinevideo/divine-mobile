// ABOUTME: NostrClient-backed implementation of PeopleListsRepository.
// ABOUTME: Orders replacements and caches only after relay acceptance.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:people_lists_repository/src/followed_people_lists_store.dart';
import 'package:people_lists_repository/src/followed_people_lists_write_coordinator.dart';
import 'package:people_lists_repository/src/local_people_lists_cache.dart';
import 'package:people_lists_repository/src/nip51_people_list_codec.dart';
import 'package:people_lists_repository/src/people_list_publish_result.dart';
import 'package:people_lists_repository/src/people_list_revision.dart';
import 'package:people_lists_repository/src/people_list_search_result.dart';
import 'package:people_lists_repository/src/people_lists_repository.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

/// A public list read could not establish whether the list exists.
class PublicPeopleListReadUnavailableException implements Exception {
  /// Creates a retryable failure for an unconfirmed relay read.
  const PublicPeopleListReadUnavailableException();
}

/// Logger name for repository-level diagnostics.
const String _logName = 'people_lists_repository.impl';

/// Read budget for public people-list discovery, search and coordinate reads.
const kPublicPeopleListsRelayReadTimeout = Duration(seconds: 12);

/// How long a people-list search or discovery waits for FunnelCake's list
/// index before the relays stand in.
///
/// Shorter than the API client's own budget, which also spans its retries, so
/// a stalled backend falls back within seconds.
const kPeopleListSearchIndexTimeout = Duration(seconds: 5);

/// How many authors one bulk-profile call answers for.
const _bulkProfilesPageSize = 100;

/// Filter callback for owner-authored people-list search results.
///
/// Returns `true` when content from [ownerPubkey] should be hidden.
typedef BlockedPeopleListOwnerFilter = bool Function(String ownerPubkey);

/// Concrete [PeopleListsRepository] backed by a [NostrClient] and a
/// [LocalPeopleListsCache].
///
/// Writes wait for at least one relay to acknowledge acceptance. This is not
/// a durability guarantee: relays may commit after acknowledging.
/// Owned-list sync and published mutations share an owner queue: reconciling
/// one list reads all of that owner's lists, so its cache merge must not
/// overlap another published mutation.
///
/// Constructor injection only — the repository never resolves dependencies
/// implicitly. List data lives in the injected cache and follow store;
/// owner and followed-list writes share the injected coordinator with account
/// cleanup.
class PeopleListsRepositoryImpl implements PeopleListsRepository {
  /// Creates a repository bound to [nostrClient], [cache] and
  /// [followedListsStore].
  PeopleListsRepositoryImpl({
    required NostrClient nostrClient,
    required LocalPeopleListsCache cache,
    required FollowedPeopleListsStore followedListsStore,
    FollowedPeopleListsWriteCoordinator? followedListsWriteCoordinator,
    BlockedPeopleListOwnerFilter? blockFilter,
    FunnelcakeApiClient? funnelcakeApiClient,
    List<String> discoveryRelayUrls = const [],
    Set<String> additionalExcludedPublicDTags = const {},
    Duration maxFutureDrift = _maxRevisionLead,
  }) : _nostrClient = nostrClient,
       _cache = cache,
       _followedListsStore = followedListsStore,
       _followedListsWriteCoordinator =
           followedListsWriteCoordinator ??
           FollowedPeopleListsWriteCoordinator(),
       _blockFilter = blockFilter,
       _funnelcakeApiClient = funnelcakeApiClient,
       _discoveryRelayUrls = List.unmodifiable(discoveryRelayUrls),
       _additionalExcludedPublicDTags = Set.unmodifiable(
         additionalExcludedPublicDTags,
       ),
       _maxFutureDrift = maxFutureDrift {
    _ownerGenerations = _followedListsWriteCoordinator
        .snapshotOwnedGenerations();
  }

  // Repositories are rebuilt when the signed-in identity changes. A picker
  // may still send a second edit on the old one after removal completes.
  late final Map<String, int> _ownerGenerations;
  final NostrClient _nostrClient;
  final LocalPeopleListsCache _cache;

  /// Which lists each viewer follows. [_cache] only mirrors their contents.
  final FollowedPeopleListsStore _followedListsStore;
  final FollowedPeopleListsWriteCoordinator _followedListsWriteCoordinator;
  final BlockedPeopleListOwnerFilter? _blockFilter;
  final Map<String, Future<void>> _ownerOperations = {};

  Future<T> _serializeOwner<T>(
    String ownerPubkey,
    Future<T> Function(int generation) operation,
  ) async {
    final generation = _ownerGenerations[ownerPubkey] ?? 0;
    final previous = _ownerOperations[ownerPubkey];
    final completed = Completer<void>();
    final tail = completed.future;
    _ownerOperations[ownerPubkey] = tail;
    try {
      if (previous != null) await previous;
      return await operation(generation);
    } finally {
      completed.complete();
      if (identical(_ownerOperations[ownerPubkey], tail)) {
        final _ = _ownerOperations.remove(ownerPubkey);
      }
    }
  }

  Future<bool> _writeOwnedCacheIfCurrent({
    required String ownerPubkey,
    required int generation,
    required Future<void> Function() operation,
  }) => _followedListsWriteCoordinator.writeOwnedIfCurrent(
    ownerPubkey: ownerPubkey,
    generation: generation,
    operation: operation,
  );

  Future<PeopleListPublishResult> _serializeMutation(
    String ownerPubkey,
    Future<PeopleListPublishResult> Function(int generation) operation, {
    String? listId,
  }) => _serializeOwner(ownerPubkey, (generation) async {
    if (_followedListsWriteCoordinator.ownedGeneration(ownerPubkey) !=
        generation) {
      return const PeopleListPublishResult.failed();
    }
    if (listId != null && _isProtectedListId(listId)) {
      return _refuse(listId, 'the list is managed by an application');
    }
    try {
      return await operation(generation);
    } on Object catch (error, stackTrace) {
      Log.error(
        'People-list change for ${pubkeyForLogs(ownerPubkey)} threw',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return PeopleListPublishResult.failed(error: error);
    }
  });

  /// Reports a refusal to publish as a failed result, with the reason logged.
  ///
  /// Every refusal here is a path where the caller sees only a generic
  /// failure, so the reason has nowhere else to surface.
  PeopleListPublishResult _refuse(String listId, String reason) {
    Log.warning(
      'Not publishing a change to people list $listId: $reason',
      name: _logName,
      category: LogCategory.relay,
    );
    return const PeopleListPublishResult.failed();
  }

  /// Avoid walking an imported future timestamp arbitrarily far forward.
  /// This application bound is not a claim about any relay's clock tolerance;
  /// a relay can still reject a nearer revision and the write then fails.
  static const _maxRevisionLead = Duration(minutes: 1);

  // Keep attempted revisions even when a relay fails to acknowledge them:
  // an unacknowledged replacement may still have reached another relay.
  final Duration _maxFutureDrift;
  final Map<String, int> _attemptedSeconds = {};

  int _allocateRevision(
    String ownerPubkey,
    String listId,
    UserList? previous,
  ) {
    final observed = _revisionTimestamp(previous);
    final key = '$ownerPubkey:$listId';
    final attempted = _attemptedSeconds[key];
    final next = attempted != null && attempted >= observed
        ? attempted + 1
        : observed;
    final now = clock.now().millisecondsSinceEpoch ~/ 1000;
    final budget = _maxFutureDrift < _maxRevisionLead
        ? _maxFutureDrift
        : _maxRevisionLead;
    if (next > now + budget.inSeconds) {
      throw StateError('People-list revision is too far ahead of this clock');
    }
    _attemptedSeconds[key] = next;
    return next;
  }

  static int _revisionTimestamp(UserList? previous) {
    final now = clock.now().millisecondsSinceEpoch ~/ 1000;
    final next = previous == null
        ? now
        : previous.updatedAt.millisecondsSinceEpoch ~/ 1000 + 1;
    if (next > now + _maxRevisionLead.inSeconds) {
      throw StateError('People-list revision is too far ahead of this clock');
    }
    return next > now ? next : now;
  }

  /// Answers which list authors have posted on Divine. `null` skips the
  /// check, which is how a build without Funnelcake still discovers lists.
  final FunnelcakeApiClient? _funnelcakeApiClient;

  /// Where public lists are discovered and searched. Empty reads the whole
  /// pool, which for every account includes the NIP-65 indexer relays, and
  /// those hold every client's follow sets: the newest kind-30000 events
  /// there are mostly lists nobody on Divine is in. The Divine relay alone
  /// holds what Divine's own clients publish. A list named by coordinate —
  /// a deep link, a followed list's refresh — is still read from the whole
  /// pool, since it cannot be noise.
  final List<String> _discoveryRelayUrls;

  /// Deployment-owned exclusions apply only to public discovery and search.
  final Set<String> _additionalExcludedPublicDTags;

  static bool _isProtectedListId(String listId) =>
      Nip51PeopleListCodec.reservedDTags.contains(listId) ||
      Nip51PeopleListCodec.machineryDTags.contains(listId);

  static List<UserList> _userFacingLists(List<UserList> lists) =>
      lists.where((list) => !_isProtectedListId(list.id)).toList();

  @override
  Stream<List<UserList>> watchLists({required String ownerPubkey}) {
    return _cache.watchLists(ownerPubkey: ownerPubkey).map(_userFacingLists);
  }

  @override
  Future<List<UserList>> readLists({required String ownerPubkey}) async {
    return _userFacingLists(await _cache.readLists(ownerPubkey: ownerPubkey));
  }

  /// How long an authoritative read waits for every relay to settle.
  ///
  /// Deliberately shorter than the 5s default: an expiry reports `timedOut`,
  /// which refuses a replacement, so erring short errs toward not publishing
  /// over a list we could not read. Deletions use best-effort reconciliation.
  static const _reconcileTimeout = Duration(seconds: 3);

  @override
  Future<void> syncOwner({required String ownerPubkey}) =>
      _serializeOwner(ownerPubkey, (generation) async {
        if (_followedListsWriteCoordinator.ownedGeneration(ownerPubkey) !=
                generation ||
            !await _reconcileOwner(ownerPubkey, generation: generation)) {
          throw const PublicPeopleListReadUnavailableException();
        }
      });

  /// Refresh the cached lists for [ownerPubkey] and report whether the answer
  /// was conclusive.
  ///
  /// Returns `false` when no relay settled the query — a timeout, or a fan-out
  /// no relay took. That is not the same as "this owner has no lists", and the
  /// difference decides whether it is safe to publish a replacement: these are
  /// addressable events, so a full replacement built on a stale cache drops
  /// every member only the relay's copy holds (#8273).
  ///
  /// [NostrClient.queryEvents] cannot express this — it drops `timedOut` and
  /// `noRelays` — which is why the detailed form is used, with
  /// `requireAllRelaysSettled` so a relay abandoned by the settle window
  /// arrives as a timeout rather than as an empty answer.
  ///
  /// [addPubkey] and [removePubkey] report an inconclusive answer as
  /// [PeopleListPublishResult.failed] rather than publishing over it — the
  /// bloc rolls its optimistic update back on that, and unlike a block or a
  /// follow there is no local-only meaning to preserve here: the list *is*
  /// the published artifact.
  Future<bool> _reconcileOwner(
    String ownerPubkey, {
    required int generation,
  }) async {
    final filter = Filter(
      kinds: const [Nip51PeopleListCodec.kind],
      authors: [ownerPubkey],
    );

    final result = await _nostrClient.queryEventsDetailed(
      [filter],
      useCache: false,
      requireAllRelaysSettled: true,
      timeout: _reconcileTimeout,
    );
    final conclusive = !result.timedOut && !result.noRelays;
    final events = result.events;
    if (events.isEmpty) return conclusive;

    final newestByListId = <String, ({Event event, UserList list})>{};
    for (final event in events) {
      if (event.pubkey != ownerPubkey) continue;
      final list = Nip51PeopleListCodec.decode(event);
      if (list == null) continue;
      final candidate = (event: event, list: list);
      final selected = newestByListId[list.id];
      if (selected == null || _isNewerRevision(candidate, selected)) {
        newestByListId[list.id] = candidate;
      }
    }

    final receivedAt = DateTime.now().toUtc();
    for (final candidate in newestByListId.values) {
      final event = candidate.event;
      final list = candidate.list;
      final wrote = await _writeOwnedCacheIfCurrent(
        ownerPubkey: ownerPubkey,
        generation: generation,
        operation: () async {
          // Read the record rather than the list: whether the cached row
          // carries a publish source decides whether a relay revision may
          // replace it.
          final current = await _cache.readRecord(
            ownerPubkey: ownerPubkey,
            listId: list.id,
          );
          if (current != null && !_shouldReplaceCached(current, list)) {
            return;
          }
          await _cache.putList(
            ownerPubkey: ownerPubkey,
            list: list,
            receivedAt: receivedAt,
            sourceTags: event.tags,
            sourceContent: event.content,
          );
        },
      );
      if (!wrote) break;
    }
    return conclusive;
  }

  @override
  Future<PeopleListPublishResult> createList({
    required String ownerPubkey,
    required String name,
    String? description,
    String? imageUrl,
    Iterable<String> initialPubkeys = const [],
  }) => _serializeMutation(ownerPubkey, (generation) async {
    final now = DateTime.now().toUtc();
    final list = UserList(
      id: _generateListId(now),
      name: name,
      description: description,
      imageUrl: imageUrl,
      pubkeys: List<String>.unmodifiable(initialPubkeys),
      createdAt: now,
      updatedAt: now,
    );
    return _publishListReplacement(
      ownerPubkey: ownerPubkey,
      list: list,
      generation: generation,
    );
  });

  @override
  Future<PeopleListPublishResult> updateList({
    required String ownerPubkey,
    required String listId,
    required String name,
    required String description,
  }) => _serializeMutation(ownerPubkey, (generation) async {
    final title = name.trim();
    final summary = description.trim();
    if (title.isEmpty) return _refuse(listId, 'the title is empty');
    if (!await _reconcileOwner(ownerPubkey, generation: generation)) {
      return _refuse(listId, 'the owner read was inconclusive');
    }
    final record = await _findList(ownerPubkey: ownerPubkey, listId: listId);
    if (record == null) return _refuse(listId, 'the list is not cached');
    if (record.hasExpiredAt(clock.now())) {
      return _refuse(listId, 'its NIP-40 expiration has passed');
    }
    if (!record.hasPublishSource) {
      return _refuse(
        listId,
        'the cached row predates source preservation, so no complete '
        'replacement can be built from it',
      );
    }
    final existing = record.list;
    if (existing.name == title && (existing.description ?? '') == summary) {
      return const PeopleListPublishResult.noop();
    }
    // Only metadata owned by this operation changes. The codec carries
    // through every other source tag but `client`, including member relay
    // hints, and the opaque encrypted content without reinterpreting either.
    final tags = <List<String>>[
      for (final tag in record.sourceTags!)
        if (tag.isEmpty || (tag.first != 'title' && tag.first != 'description'))
          List<String>.of(tag),
      ['title', title],
      if (summary.isNotEmpty) ['description', summary],
    ];
    return _publishListReplacement(
      ownerPubkey: ownerPubkey,
      list: existing,
      previous: existing,
      sourceTags: tags,
      sourceContent: record.sourceContent,
      generation: generation,
    );
  }, listId: listId);

  @override
  Future<PeopleListPublishResult> updateListInfo({
    required String ownerPubkey,
    required String listId,
    required String name,
    String? description,
  }) => _serializeMutation(ownerPubkey, (generation) async {
    final title = name.trim();
    final summary = description?.trim() ?? '';
    if (title.isEmpty) return _refuse(listId, 'the title is empty');
    if (!await _reconcileOwner(ownerPubkey, generation: generation)) {
      return _refuse(listId, 'the owner read was inconclusive');
    }
    final record = await _findList(ownerPubkey: ownerPubkey, listId: listId);
    if (record == null) return _refuse(listId, 'the list is not cached');
    if (record.hasExpiredAt(clock.now())) {
      return _refuse(listId, 'its NIP-40 expiration has passed');
    }
    if (!record.hasPublishSource) {
      return _refuse(
        listId,
        'the cached row predates source preservation, so no complete '
        'replacement can be built from it',
      );
    }
    final existing = record.list;
    if (existing.name == title && (existing.description ?? '') == summary) {
      return const PeopleListPublishResult.noop();
    }
    final updated = existing.copyWith(
      name: title,
      description: summary.isEmpty ? null : summary,
      clearDescription: summary.isEmpty,
    );
    // The info editor preserves metadata positions as well as every untouched
    // source tag but `client`. Publication uses the existing acknowledged
    // publisher, which owns the monotonic revision and caches the final
    // signed event only.
    final payload = Nip51PeopleListCodec.encodeInfoEdit(
      updated,
      sourceTags: record.sourceTags!,
      sourceContent: record.sourceContent!,
    );
    return _publishListReplacement(
      ownerPubkey: ownerPubkey,
      list: updated,
      previous: existing,
      sourceTags: payload.tags,
      sourceContent: payload.content,
      generation: generation,
    );
  }, listId: listId);

  @override
  Future<PeopleListPublishResult> addPubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
  }) => _serializeMutation(
    ownerPubkey,
    (generation) => _addPubkey(
      ownerPubkey: ownerPubkey,
      listId: listId,
      pubkey: pubkey,
      generation: generation,
    ),
    listId: listId,
  );

  Future<PeopleListPublishResult> _addPubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
    required int generation,
  }) async {
    // A replacement built on a stale cache drops members only the relay has.
    if (!await _reconcileOwner(ownerPubkey, generation: generation)) {
      return _refuse(listId, 'the owner read was inconclusive');
    }
    final record = await _findList(ownerPubkey: ownerPubkey, listId: listId);
    if (record == null) return _refuse(listId, 'the list is not cached');
    if (record.hasExpiredAt(clock.now())) {
      return _refuse(listId, 'its NIP-40 expiration has passed');
    }
    final existing = record.list;
    if (existing.pubkeys.contains(pubkey)) {
      return const PeopleListPublishResult.noop();
    }
    if (!record.hasPublishSource) {
      Log.warning(
        'Cannot add a member of people list $listId: the cached row '
        'predates source preservation, so no complete replacement '
        'can be built from it',
        name: _logName,
        category: LogCategory.relay,
      );
      return const PeopleListPublishResult.failed();
    }
    final updated = existing.copyWith(
      pubkeys: [...existing.pubkeys, pubkey],
      updatedAt: DateTime.now().toUtc(),
    );
    return _publishListReplacement(
      ownerPubkey: ownerPubkey,
      list: updated,
      previous: existing,
      sourceTags: record.sourceTags,
      sourceContent: record.sourceContent,
      generation: generation,
    );
  }

  @override
  Future<PeopleListPublishResult> removePubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
  }) => _serializeMutation(
    ownerPubkey,
    (generation) => _removePubkey(
      ownerPubkey: ownerPubkey,
      listId: listId,
      pubkey: pubkey,
      generation: generation,
    ),
    listId: listId,
  );

  Future<PeopleListPublishResult> _removePubkey({
    required String ownerPubkey,
    required String listId,
    required String pubkey,
    required int generation,
  }) async {
    // A replacement built on a stale cache drops members only the relay has.
    if (!await _reconcileOwner(ownerPubkey, generation: generation)) {
      return _refuse(listId, 'the owner read was inconclusive');
    }
    final record = await _findList(ownerPubkey: ownerPubkey, listId: listId);
    if (record == null) return _refuse(listId, 'the list is not cached');
    if (record.hasExpiredAt(clock.now())) {
      return _refuse(listId, 'its NIP-40 expiration has passed');
    }
    final existing = record.list;
    if (!existing.pubkeys.contains(pubkey)) {
      return const PeopleListPublishResult.noop();
    }
    if (!record.hasPublishSource) {
      Log.warning(
        'Cannot remove a member of people list $listId: the cached row '
        'predates source preservation, so no complete replacement '
        'can be built from it',
        name: _logName,
        category: LogCategory.relay,
      );
      return const PeopleListPublishResult.failed();
    }
    final updated = existing.copyWith(
      pubkeys: existing.pubkeys.where((p) => p != pubkey).toList(),
      updatedAt: DateTime.now().toUtc(),
    );
    return _publishListReplacement(
      ownerPubkey: ownerPubkey,
      list: updated,
      previous: existing,
      sourceTags: record.sourceTags,
      sourceContent: record.sourceContent,
      generation: generation,
    );
  }

  @override
  Future<PeopleListPublishResult> deleteList({
    required String ownerPubkey,
    required String listId,
  }) => _serializeMutation(
    ownerPubkey,
    (generation) => _deleteList(
      ownerPubkey: ownerPubkey,
      listId: listId,
      generation: generation,
    ),
    listId: listId,
  );

  Future<PeopleListPublishResult> _deleteList({
    required String ownerPubkey,
    required String listId,
    required int generation,
  }) async {
    // Deletion does not replace membership. Use any revisions received before
    // the deadline, but do not require every relay to answer before publishing.
    try {
      await _reconcileOwner(ownerPubkey, generation: generation);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not refresh people list $listId before deletion; '
        'using the latest cached revision',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
    }
    final record = await _findList(ownerPubkey: ownerPubkey, listId: listId);
    final createdAt = _allocateRevision(ownerPubkey, listId, record?.list);
    final addressableId = '${Nip51PeopleListCodec.kind}:$ownerPubkey:$listId';
    final tags = <List<String>>[
      ['a', addressableId],
      ['k', '${Nip51PeopleListCodec.kind}'],
    ];
    final event = Event(
      ownerPubkey,
      EventKind.eventDeletion,
      tags,
      'Deleted people list $listId',
      createdAt: createdAt,
    );

    try {
      final outcome = await _nostrClient.publishEventAwaitOk(event);
      if (!outcome.acceptedByAny) {
        return const PeopleListPublishResult.failed();
      }
      await _writeOwnedCacheIfCurrent(
        ownerPubkey: ownerPubkey,
        generation: generation,
        operation: () => _cache.markDeleted(
          ownerPubkey: ownerPubkey,
          listId: listId,
          deletedAt: DateTime.fromMillisecondsSinceEpoch(
            event.createdAt * 1000,
            isUtc: true,
          ),
        ),
      );
      return PeopleListPublishResult.submitted(eventId: event.id);
    } on Object catch (error, stackTrace) {
      Log.error(
        'Failed to publish people-list deletion for list $listId',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return PeopleListPublishResult.failed(error: error);
    }
  }

  @override
  Stream<List<PeopleListSearchResult>> searchPublicLists(
    String query, {
    int limit = 50,
    String? viewerPubkey,
  }) {
    final trimmed = query.trim();
    if (trimmed.isEmpty || limit <= 0) return const Stream.empty();

    // Not async*: a generator whose read fails after its listener cancelled
    // completes the cancel future with that error, and the bloc emitter
    // never awaits it, so it surfaced as an unhandled zone error.
    return Rx.defer(
      () => Stream.fromFuture(
        _searchPublicLists(trimmed, limit: limit, viewerPubkey: viewerPubkey),
      ).where((results) => results.isNotEmpty),
    );
  }

  Future<List<PeopleListSearchResult>> _searchPublicLists(
    String trimmed, {
    required int limit,
    required String? viewerPubkey,
  }) async {
    final indexed = await _searchListIndex(
      trimmed,
      limit: limit,
      viewerPubkey: viewerPubkey,
    );
    if (indexed != null) return indexed;

    final lowerQuery = trimmed.toLowerCase();
    final results = await _queryPublicLists(
      limit: limit > 500 ? limit : 500,
      logContext: 'for "$trimmed"',
      discovery: true,
      keepAuthor: viewerPubkey,
      where: (list) =>
          list.name.toLowerCase().contains(lowerQuery) ||
          (list.description?.toLowerCase().contains(lowerQuery) ?? false),
    );

    // The candidate window is independent of the displayed result limit.
    // Keep main's deterministic revision/coordinate order before that cut.
    results.sort(_newestFirst);
    return List.unmodifiable(results.take(limit));
  }

  /// Searches FunnelCake's list index for people lists matching [trimmed].
  ///
  /// Returns `null` when the index is unconfigured, fails or takes longer
  /// than [kPeopleListSearchIndexTimeout], so the relay search stands in.
  /// Otherwise the lists come in the server's order, filtered as relay search
  /// results are: no empty, reserved or machinery sets, no blocked owners,
  /// only authors who have posted on Divine ([_keepDivineAuthors]). Each
  /// result's list holds the index's preview of at most five members, and
  /// [PeopleListSearchResult.memberCount] counts them all.
  Future<List<PeopleListSearchResult>?> _searchListIndex(
    String trimmed, {
    required int limit,
    required String? viewerPubkey,
  }) async {
    final api = _funnelcakeApiClient;
    if (api == null || !api.isAvailable) return null;
    final ListSearchResponse page;
    try {
      page = await api
          .searchLists(
            query: trimmed,
            kind: PublicListKind.people,
            limit: limit < FunnelcakeApiClient.maxListSearchLimit
                ? limit
                : FunnelcakeApiClient.maxListSearchLimit,
          )
          .timeout(kPeopleListSearchIndexTimeout);
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'FunnelCake list search for "$trimmed" failed; searching relays',
        name: _logName,
        category: LogCategory.api,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }

    final kept = await _keepDivineAuthors(
      _resultsFromCards(page.cards),
      keepAuthor: viewerPubkey,
    );
    return List.unmodifiable(kept);
  }

  /// The people lists among [cards] from FunnelCake's list index, in their
  /// order, filtered as relay results are: no empty, reserved or machinery
  /// sets, no blocked owners, no repeated coordinates. Each list holds the
  /// card's preview of at most five members.
  List<PeopleListSearchResult> _resultsFromCards(
    Iterable<PublicListCard> cards,
  ) {
    final results = <String, PeopleListSearchResult>{};
    for (final card in cards) {
      if (card.kind != Nip51PeopleListCodec.kind || card.memberCount <= 0) {
        continue;
      }
      if (_isProtectedListId(card.dTag) ||
          _additionalExcludedPublicDTags.contains(card.dTag)) {
        continue;
      }
      final blockFilter = _blockFilter;
      if (blockFilter != null && blockFilter(card.pubkey)) continue;
      final result = PeopleListSearchResult(
        ownerPubkey: card.pubkey,
        list: UserList(
          id: card.dTag,
          name: card.title.isNotEmpty ? card.title : card.dTag,
          description: card.description.isNotEmpty ? card.description : null,
          pubkeys: card.members,
          createdAt: card.updatedAt,
          updatedAt: card.updatedAt,
        ),
        memberCount: card.memberCount,
      );
      results.putIfAbsent(result.addressableId, () => result);
    }
    return results.values.toList();
  }

  @override
  Future<PeopleListDiscoveryPage> discoverPublicLists({
    int limit = 50,
    int? relayLimit,
    String? cursor,
    String? excludeAuthor,
    bool onlyMadeInDivine = false,
  }) async {
    final client = onlyMadeInDivine ? PublicListClientFilter.divine : null;
    if (cursor != null && cursor.isNotEmpty) {
      final api = _funnelcakeApiClient;
      if (api == null || !api.isAvailable) {
        throw const PublicPeopleListReadUnavailableException();
      }
      return _pageFrom(
        await api.discoverLists(
          kind: PublicListKind.people,
          limit: _indexPageLimit(limit),
          cursor: cursor,
          client: client,
        ),
        excludeAuthor: excludeAuthor,
      );
    }

    final indexed = await _discoverListIndex(
      limit: limit,
      excludeAuthor: excludeAuthor,
      client: client,
    );
    if (indexed != null) return indexed;

    final results = await _queryPublicLists(
      limit: relayLimit ?? limit,
      logContext: 'for discovery',
      discovery: true,
      excludeAuthor: excludeAuthor,
      onlyMadeInDivine: onlyMadeInDivine,
    );
    results.sort((a, b) => b.list.updatedAt.compareTo(a.list.updatedAt));
    return PeopleListDiscoveryPage(lists: List.unmodifiable(results));
  }

  /// FunnelCake's first page of people lists without [excludeAuthor]'s, from
  /// [client] alone when given, filtered as [_resultsFromCards] filters them,
  /// or `null` when the index
  /// is unconfigured, fails or takes longer than
  /// [kPeopleListSearchIndexTimeout].
  ///
  /// The index keeps only lists whose owner has posted a video, so the
  /// [_keepDivineAuthors] round trip is not repeated.
  Future<PeopleListDiscoveryPage?> _discoverListIndex({
    required int limit,
    required String? excludeAuthor,
    required PublicListClientFilter? client,
  }) async {
    final api = _funnelcakeApiClient;
    if (api == null || !api.isAvailable) return null;
    final ListSearchResponse page;
    try {
      page = await api
          .discoverLists(
            kind: PublicListKind.people,
            limit: _indexPageLimit(limit),
            client: client,
          )
          .timeout(kPeopleListSearchIndexTimeout);
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'FunnelCake list discovery failed; reading the discovery relays',
        name: _logName,
        category: LogCategory.api,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
    return _pageFrom(page, excludeAuthor: excludeAuthor);
  }

  /// [limit], capped at what one index page may hold.
  static int _indexPageLimit(int limit) =>
      limit < FunnelcakeApiClient.maxListSearchLimit
      ? limit
      : FunnelcakeApiClient.maxListSearchLimit;

  /// The lists of an index [page] without [excludeAuthor]'s, with its cursor.
  PeopleListDiscoveryPage _pageFrom(
    ListSearchResponse page, {
    required String? excludeAuthor,
  }) => PeopleListDiscoveryPage(
    lists: List.unmodifiable(
      _resultsFromCards(
        page.cards.where((card) => card.pubkey != excludeAuthor),
      ),
    ),
    nextCursor: page.nextCursor,
  );

  static int _newestFirst(PeopleListSearchResult a, PeopleListSearchResult b) {
    final byRevision = b.list.updatedAt.compareTo(a.list.updatedAt);
    return byRevision != 0
        ? byRevision
        : a.addressableId.compareTo(b.addressableId);
  }

  @override
  Future<UserList?> fetchPublicList({
    required String ownerPubkey,
    required String listId,
  }) async {
    final results = await _queryPublicLists(
      limit: 10,
      logContext: 'for ${pubkeyForLogs(ownerPubkey)}/$listId',
      author: ownerPubkey,
      dTag: listId,
    );
    for (final result in results) {
      if (result.ownerPubkey == ownerPubkey && result.list.id == listId) {
        // Someone else's list: the members render, the owner affordances
        // (add people, delete) must not.
        return result.list.copyWith(isEditable: false);
      }
    }
    return null;
  }

  /// Shared relay query + decode + filter + coordinate-dedup pipeline behind
  /// [searchPublicLists], [discoverPublicLists], and [fetchPublicList].
  ///
  /// A [discovery] read is an open one — no author, no `d` tag — so it goes
  /// to the discovery relays alone, without the client's local cache, and
  /// its results pass the Divine author check ([_keepDivineAuthors]). With
  /// [onlyMadeInDivine], it also keeps only the lists whose newest revision
  /// names Divine in its `client` tag, and throws
  /// [PublicPeopleListReadUnavailableException] when none does, before the
  /// author check.
  Future<List<PeopleListSearchResult>> _queryPublicLists({
    required int limit,
    required String logContext,
    bool discovery = false,
    bool Function(UserList list)? where,
    String? excludeAuthor,
    String? keepAuthor,
    String? author,
    String? dTag,
    bool onlyMadeInDivine = false,
  }) async {
    final scoped = discovery && _discoveryRelayUrls.isNotEmpty;
    final List<Event> events;
    try {
      final read = await _nostrClient.queryEventsDetailed(
        [
          Filter(
            kinds: const [Nip51PeopleListCodec.kind],
            limit: limit,
            authors: author == null ? null : [author],
            d: dTag == null ? null : [dTag],
          ),
        ],
        tempRelays: scoped ? _discoveryRelayUrls : null,
        relayTypes: scoped ? const [RelayType.temp] : RelayType.all,
        // Cached rows came from whichever relays answered earlier reads, so
        // they would bring the public relays' sets back in.
        useCache: !scoped,
        timeout: kPublicPeopleListsRelayReadTimeout,
        requireAllRelaysSettled: true,
      );
      if (read.events.isEmpty && (read.timedOut || read.noRelays)) {
        throw const PublicPeopleListReadUnavailableException();
      }
      events = read.events;
    } on Object catch (error, stackTrace) {
      Log.error(
        'Failed to query public people lists $logContext',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      rethrow;
    }

    final seen = <String, PeopleListSearchResult>{};
    // Whether the revision kept in [seen] names Divine, by coordinate.
    final madeInDivine = <String, bool>{};
    for (final event in events) {
      if (excludeAuthor != null && event.pubkey == excludeAuthor) continue;
      final blockFilter = _blockFilter;
      if (blockFilter != null && blockFilter(event.pubkey)) continue;

      final list = Nip51PeopleListCodec.decode(event);
      if (list == null) continue;

      final result = PeopleListSearchResult(
        ownerPubkey: event.pubkey,
        list: list,
      );
      final existing = seen[result.addressableId];
      if (existing != null &&
          !peopleListRevisionSupersedes(list, existing.list)) {
        continue;
      }
      seen[result.addressableId] = result;
      madeInDivine[result.addressableId] = Nip89ClientTag.namesDivine(
        event.tags,
      );
    }

    // Select the latest revision before filtering. An empty or renamed
    // replacement must not revive an older discoverable version.
    if (!discovery) return seen.values.toList();
    final results = seen.values.where((result) {
      final list = result.list;
      return list.pubkeys.isNotEmpty &&
          (!onlyMadeInDivine || madeInDivine[result.addressableId]!) &&
          !Nip51PeopleListCodec.machineryDTags.contains(list.id) &&
          !_additionalExcludedPublicDTags.contains(list.id) &&
          (where == null || where(list));
    }).toList();
    // Divine's relay can miss the read's deadline while others answer with
    // other apps' lists alone. No Divine list then means it was not reached,
    // not that there is none, so the gallery shows an error, not "no lists".
    if (onlyMadeInDivine && results.isEmpty) {
      throw const PublicPeopleListReadUnavailableException();
    }
    return _keepDivineAuthors(results, keepAuthor: keepAuthor);
  }

  /// Keeps the lists whose author has posted on Divine, and [keepAuthor]'s.
  ///
  /// Kind 30000 is every Nostr client's follow-set kind, so a list's members
  /// say nothing about Divine; its author having posted here does. Authors
  /// are asked about a page at a time. Without Funnelcake every list is
  /// kept, and so is every list when the check itself fails, with a warning:
  /// the unfiltered gallery is what shipped before this check, while an
  /// empty one would claim there are no lists when the relay just listed
  /// them.
  Future<List<PeopleListSearchResult>> _keepDivineAuthors(
    List<PeopleListSearchResult> lists, {
    String? keepAuthor,
  }) async {
    final api = _funnelcakeApiClient;
    if (api == null || !api.isAvailable || lists.isEmpty) return lists;
    final authors = {
      for (final list in lists)
        if (list.ownerPubkey != keepAuthor) list.ownerPubkey,
    }.toList();
    if (authors.isEmpty) return lists;

    final Set<String> posted;
    try {
      final pages = await Future.wait([
        for (
          var start = 0;
          start < authors.length;
          start += _bulkProfilesPageSize
        )
          api.getBulkProfiles(
            authors.skip(start).take(_bulkProfilesPageSize).toList(),
          ),
      ]);
      posted = {
        for (final page in pages)
          for (final MapEntry(key: pubkey, value: profile)
              in page.profiles.entries)
            if ((profile.stats?.videoCount ?? 0) > 0) pubkey.toLowerCase(),
      };
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not check which public people list authors have posted on '
        'Divine; keeping every list',
        name: _logName,
        category: LogCategory.api,
        error: error,
        stackTrace: stackTrace,
      );
      return lists;
    }

    return [
      for (final list in lists)
        if (list.ownerPubkey == keepAuthor ||
            posted.contains(list.ownerPubkey.toLowerCase()))
          list,
    ];
  }

  @override
  Stream<List<PeopleListSearchResult>> watchFollowedLists({
    required String viewerPubkey,
  }) {
    return Rx.combineLatest2(
      _followedListsStore.watch(viewerPubkey: viewerPubkey),
      _cache.watchFollowedCopies(viewerPubkey: viewerPubkey),
      _followedInOrder,
    ).map(_withoutBlockedOwners);
  }

  @override
  Future<List<PeopleListSearchResult>> readFollowedLists({
    required String viewerPubkey,
  }) async {
    final refs = await _followedListsStore.read(viewerPubkey: viewerPubkey);
    if (refs.isEmpty) return const [];
    final copies = await _cache.readFollowedCopies(viewerPubkey: viewerPubkey);
    return _withoutBlockedOwners(_followedInOrder(refs, copies));
  }

  @override
  Future<bool> isFollowingList({
    required String viewerPubkey,
    required String ownerPubkey,
    required String listId,
  }) async {
    final refs = await _followedListsStore.read(viewerPubkey: viewerPubkey);
    return refs.contains(
      FollowedPeopleListRef(ownerPubkey: ownerPubkey, listId: listId),
    );
  }

  /// The copies of the lists [refs] names, in follow order.
  ///
  /// A follow whose copy is not held yet is left out until a sync brings it
  /// back: after a cache reset there is no name or member to show for it. A
  /// copy no follow names is ignored, so an unfollow holds even when a late
  /// relay refresh rewrites the copy behind it.
  static List<PeopleListSearchResult> _followedInOrder(
    List<FollowedPeopleListRef> refs,
    List<PeopleListSearchResult> copies,
  ) {
    final copyByRef = {
      for (final copy in copies)
        FollowedPeopleListRef(
          ownerPubkey: copy.ownerPubkey,
          listId: copy.list.id,
        ): copy,
    };
    return List.unmodifiable([for (final ref in refs) ?copyByRef[ref]]);
  }

  List<PeopleListSearchResult> _withoutBlockedOwners(
    List<PeopleListSearchResult> lists,
  ) {
    final blockFilter = _blockFilter;
    if (blockFilter == null) return lists;
    return List.unmodifiable(
      lists.where((followed) => !blockFilter(followed.ownerPubkey)),
    );
  }

  @override
  Future<void> followList({
    required String viewerPubkey,
    required String ownerPubkey,
    required UserList list,
  }) => _serializeFollowedListsWrite(
    () async {
      // The copy first, so the follow never shows up with nothing to show.
      await _cache.putFollowedCopy(
        viewerPubkey: viewerPubkey,
        ownerPubkey: ownerPubkey,
        // Someone else's list: the copy must never offer the owner's
        // affordances, whatever the caller resolved it as.
        list: list.copyWith(isEditable: false),
      );
      try {
        await _followedListsStore.add(
          viewerPubkey: viewerPubkey,
          ref: FollowedPeopleListRef(ownerPubkey: ownerPubkey, listId: list.id),
        );
      } on Object {
        // The follow was not recorded, so the copy is nobody's: take it back
        // out rather than leave it in the box until account cleanup.
        await _removeCopyQuietly(
          viewerPubkey: viewerPubkey,
          ownerPubkey: ownerPubkey,
          listId: list.id,
        );
        rethrow;
      }
    },
    viewerPubkey: viewerPubkey,
  );

  @override
  Future<void> unfollowList({
    required String viewerPubkey,
    required String ownerPubkey,
    required String listId,
  }) => _serializeFollowedListsWrite(
    () async {
      await _followedListsStore.remove(
        viewerPubkey: viewerPubkey,
        ref: FollowedPeopleListRef(ownerPubkey: ownerPubkey, listId: listId),
      );
      await _removeCopyQuietly(
        viewerPubkey: viewerPubkey,
        ownerPubkey: ownerPubkey,
        listId: listId,
      );
    },
    viewerPubkey: viewerPubkey,
  );

  /// Removes the copy of a list no follow names.
  ///
  /// A copy that cannot be removed is left where it is: it is never shown,
  /// and the next follow of the same list replaces it. Failing the caller
  /// over it would report a failed unfollow that in fact held, or hide why
  /// a follow failed behind why its cleanup did.
  Future<void> _removeCopyQuietly({
    required String viewerPubkey,
    required String ownerPubkey,
    required String listId,
  }) async {
    try {
      await _cache.removeFollowedCopy(
        viewerPubkey: viewerPubkey,
        ownerPubkey: ownerPubkey,
        listId: listId,
      );
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Failed to remove the copy of a people list that is not followed',
        name: _logName,
        category: LogCategory.storage,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<void> syncFollowedLists({
    required String viewerPubkey,
    bool Function()? isCancelled,
  }) => _followedListsWriteCoordinator.refresh(
    viewerPubkey: viewerPubkey,
    isCancelled: isCancelled,
    isOperationUnavailable: () => _nostrClient.isDisposed,
    operation: (isCancelled) =>
        _refreshFollowedLists(viewerPubkey, isCancelled),
  );

  Future<void> _refreshFollowedLists(
    String viewerPubkey,
    bool Function() isCancelled,
  ) async {
    if (isCancelled()) return;
    final refs = await _followedListsStore.read(viewerPubkey: viewerPubkey);
    if (refs.isEmpty || isCancelled()) return;

    final List<Event> events;
    try {
      // One filter for the whole set. Authors and `d` tags combine as AND, so
      // it can also match an owner's other list that shares a followed
      // list's `d` tag; the lookup below drops those.
      events = await _nostrClient.queryEvents(
        [
          Filter(
            kinds: const [Nip51PeopleListCodec.kind],
            authors: {for (final ref in refs) ref.ownerPubkey}.toList(),
            d: {for (final ref in refs) ref.listId}.toList(),
          ),
        ],
        timeout: kPublicPeopleListsRelayReadTimeout,
      );
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Failed to refresh followed people lists; keeping the stored copies',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return;
    }

    if (isCancelled()) return;
    final followed = refs.toSet();
    final newest = <FollowedPeopleListRef, UserList>{};
    for (final event in events) {
      final list = Nip51PeopleListCodec.decode(event);
      if (list == null) continue;
      final ref = FollowedPeopleListRef(
        ownerPubkey: event.pubkey,
        listId: list.id,
      );
      if (!followed.contains(ref)) continue;
      final existing = newest[ref];
      if (existing != null && !peopleListRevisionSupersedes(list, existing)) {
        continue;
      }
      newest[ref] = list;
    }

    for (final MapEntry(key: ref, value: list) in newest.entries) {
      // The relay read can take seconds, long enough to unfollow in. A copy
      // written for a list nobody follows any more would never be shown, but
      // would stay in the box until the account's data is deleted.
      await _serializeFollowedListsWrite(
        () async {
          final stillFollowed = await _followedListsStore.read(
            viewerPubkey: viewerPubkey,
          );
          if (isCancelled() || !stillFollowed.contains(ref)) return;
          await _cache.refreshFollowedCopy(
            viewerPubkey: viewerPubkey,
            ownerPubkey: ref.ownerPubkey,
            list: list.copyWith(isEditable: false),
          );
        },
        viewerPubkey: viewerPubkey,
      );
    }
  }

  Future<T> _serializeFollowedListsWrite<T>(
    Future<T> Function() operation, {
    required String viewerPubkey,
  }) => _followedListsWriteCoordinator.run(
    viewerPubkey: viewerPubkey,
    operation: operation,
  );

  Future<PeopleListPublishResult> _publishListReplacement({
    required String ownerPubkey,
    required UserList list,
    required int generation,
    UserList? previous,
    List<List<String>>? sourceTags,
    String? sourceContent,
  }) async {
    try {
      // encode throws ArgumentError on a malformed or mismatched source, so
      // it belongs inside the catch: callers only ever see the documented
      // failure result, never a raw programming-invariant throw.
      final payload = Nip51PeopleListCodec.encode(
        list,
        sourceTags: sourceTags,
        sourceContent: sourceContent,
      );
      final event = Event(
        ownerPubkey,
        payload.kind,
        payload.tags,
        payload.content,
        createdAt: _allocateRevision(ownerPubkey, list.id, previous),
      );
      final outcome = await _nostrClient.publishEventAwaitOk(event);
      if (!outcome.acceptedByAny) {
        return const PeopleListPublishResult.failed();
      }
      final persisted = Nip51PeopleListCodec.decode(event)!;
      // Cache what was published, not what was handed to the client: the
      // client rebinds event.tags while applying the NIP-89 client tag, so the
      // payload never sees it. Storing the payload would pair sourceTags with
      // a nostrEventId those tags cannot hash to.
      await _writeOwnedCacheIfCurrent(
        ownerPubkey: ownerPubkey,
        generation: generation,
        operation: () => _cache.putList(
          ownerPubkey: ownerPubkey,
          list: persisted,
          receivedAt: DateTime.now().toUtc(),
          sourceTags: event.tags,
          sourceContent: event.content,
        ),
      );
      return PeopleListPublishResult.submitted(eventId: event.id);
    } on Object catch (error, stackTrace) {
      Log.error(
        'Failed to publish people-list replacement for list ${list.id}',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      return PeopleListPublishResult.failed(error: error);
    }
  }

  Future<CachedPeopleListRecord?> _findList({
    required String ownerPubkey,
    required String listId,
  }) => _cache.readRecord(ownerPubkey: ownerPubkey, listId: listId);

  /// Whether relay revision [incoming] should replace cached record [current].
  ///
  /// [UserList.updatedAt] is derived from the relay event's `created_at` by
  /// [Nip51PeopleListCodec], so comparing the two normally detects a stale
  /// relay echo. If the codec ever stops sourcing `updatedAt` from
  /// `created_at`, revisit this guard.
  ///
  /// A row written before this repository preserved publish sources is the
  /// exception. Its `updatedAt` is the millisecond `DateTime.now()` the
  /// publish stamped, so it always reads as newer than the second-resolution
  /// `created_at` of the very event it came from — and with no source tags it
  /// can never drive another membership edit. A matching `nostrEventId` proves
  /// the relay holds that same event, so adopting it loses nothing and is what
  /// keeps the list editable.
  static bool _shouldReplaceCached(
    CachedPeopleListRecord current,
    UserList incoming,
  ) {
    final cached = current.list;
    if (cached.updatedAt.isAfter(incoming.updatedAt)) {
      return !current.hasPublishSource &&
          cached.nostrEventId != null &&
          cached.nostrEventId == incoming.nostrEventId;
    }
    // NIP-01 breaks a created_at tie on the lowest event id. If either id is
    // absent, this guard does not apply and the incoming revision is adopted,
    // preserving the existing behavior for incomplete identifiers.
    final cachedId = cached.nostrEventId;
    final incomingId = incoming.nostrEventId;
    if (cached.updatedAt == incoming.updatedAt &&
        cachedId != null &&
        incomingId != null &&
        cachedId != incomingId &&
        cachedId.compareTo(incomingId) < 0) {
      return false;
    }
    return true;
  }

  static bool _isNewerRevision(
    ({Event event, UserList list}) candidate,
    ({Event event, UserList list}) selected,
  ) {
    final createdAtComparison = candidate.event.createdAt.compareTo(
      selected.event.createdAt,
    );
    if (createdAtComparison != 0) return createdAtComparison > 0;
    return candidate.event.id.compareTo(selected.event.id) < 0;
  }

  /// Generates a NIP-33 `d`-tag list identifier from [instant].
  ///
  /// NIP-33 parameterised replaceable events are identified by
  /// `kind:pubkey:d-tag`; callers pick any string. We combine the instant's
  /// microsecond epoch with a short entropy tail derived from a fresh
  /// `Object` identity hash so two `createList` calls that land in the same
  /// microsecond still produce distinct ids and do not clobber each other
  /// via NIP-33 replacement.
  String _generateListId(DateTime instant) {
    final entropy = Object().hashCode.toRadixString(36);
    return 'list-${instant.microsecondsSinceEpoch}-$entropy';
  }
}
