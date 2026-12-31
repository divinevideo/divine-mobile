// ABOUTME: NostrClient-backed d=notify subscription list repository.
// ABOUTME: Serializes mutations so concurrent bell toggles cannot clobber.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:people_lists_repository/src/nip51_people_list_codec.dart';
import 'package:people_lists_repository/src/notify_subscriptions_repository.dart';
import 'package:people_lists_repository/src/people_list_publish_result.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';

const String _logName = 'people_lists_repository.notify';

/// Title tag written on the notify list.
///
/// Only shown if another client renders the list; Divine hides it from the
/// user-facing list UI via `Nip51PeopleListCodec.reservedDTags`.
const String _notifyListTitle = 'Notify';

/// Concrete [NotifySubscriptionsRepository] backed by a [NostrClient].
///
/// Submission semantics match `PeopleListsRepositoryImpl`: a
/// [PublishSuccess] means the event reached at least one relay socket, not
/// that any relay persisted it.
///
/// ### Mutation serialization
///
/// Every bell toggle is a read-modify-write on one NIP-33 replaceable event.
/// Two concurrent toggles would each read the same base set and the second
/// publish would drop the first's change. Mutations and [refresh] are
/// therefore chained per owner: each waits for the previous one to finish,
/// then reads the relays, keeping the previous mutation's result while a
/// relay still returns an older revision, so a rapid on/off/on sequence
/// converges instead of racing.
///
/// The chain is per owner rather than per creator on purpose — all bells live
/// in a *single* event, so serializing per creator would still race.
///
/// ### Unreadable lists are never a base for a publish
///
/// The event is replaceable, so a publish deletes every member it omits.
/// An unreachable relay pool therefore cannot be treated as an empty list:
/// a read that did not hear from every relay produces no snapshot at all.
/// Every mutation makes that read itself and, when it yields none, fails
/// without publishing even if an earlier read left one for display, and
/// [watchSubscriptions] stays silent so the UI never shows an unread list.
class NotifySubscriptionsRepositoryImpl
    implements NotifySubscriptionsRepository {
  /// Creates a repository bound to [nostrClient].
  NotifySubscriptionsRepositoryImpl({required NostrClient nostrClient})
    : _nostrClient = nostrClient;

  final NostrClient _nostrClient;

  final Map<String, _NotifyListSnapshot> _snapshots = {};
  final Map<String, BehaviorSubject<Set<String>>> _subjects = {};
  final Map<String, BehaviorSubject<Set<String>>> _seriesSubjects = {};

  /// Tail of each owner's refresh and mutation queue. The complete relay
  /// read, delta, and publish run before the next operation can read.
  final Map<String, Future<void>> _mutationTails = {};

  /// In-flight relay reads, so concurrent mounts share one query instead of
  /// stampeding the pool with identical filters.
  final Map<String, Future<_NotifyListSnapshot>> _inFlightReads = {};

  /// Failed removals whose caller asked for a later retry, per owner.
  ///
  /// The bell is follow-gated, so a failed unfollow teardown would otherwise
  /// leave the creator in the public list with no UI left to remove them.
  /// Pending removals are folded into the next publish for that owner and
  /// drained by [reconcile].
  final Map<String, Set<String>> _pendingRemovals = {};

  bool _disposed = false;

  @override
  Future<Set<String>> readSubscriptions({required String ownerPubkey}) async {
    final snapshot = await _ensureSnapshot(ownerPubkey);
    return snapshot.creators;
  }

  @override
  Stream<Set<String>> watchSubscriptions({required String ownerPubkey}) {
    _expireCachedSnapshot(ownerPubkey);
    final subject = _subjectFor(ownerPubkey);
    // Seed asynchronously so a listener that subscribes before the first
    // relay read still receives the loaded set rather than only future
    // mutations. A failed read stores nothing, so the next mount retries.
    if (!_snapshots.containsKey(ownerPubkey)) {
      _ensureSnapshot(ownerPubkey).ignore();
    }
    return subject.stream;
  }

  @override
  Stream<Set<String>> watchSeriesSubscriptions({required String ownerPubkey}) {
    _expireCachedSnapshot(ownerPubkey);
    final subject = _seriesSubjectFor(ownerPubkey);
    if (!_snapshots.containsKey(ownerPubkey)) {
      _ensureSnapshot(ownerPubkey).ignore();
    }
    return subject.stream;
  }

  @override
  Future<void> refresh({required String ownerPubkey}) async {
    try {
      await _serializeOwner(ownerPubkey, () => _loadFreshSnapshot(ownerPubkey));
    } on NotifySubscriptionsUnavailableException {
      // Already logged; the previous snapshot stays.
    }
  }

  @override
  Future<PeopleListPublishResult> subscribe({
    required String ownerPubkey,
    required String creatorPubkey,
  }) {
    return _mutate(
      ownerPubkey: ownerPubkey,
      creatorPubkey: creatorPubkey,
      add: true,
    );
  }

  @override
  Future<PeopleListPublishResult> unsubscribe({
    required String ownerPubkey,
    required String creatorPubkey,
    bool retryLater = false,
  }) {
    return _mutate(
      ownerPubkey: ownerPubkey,
      creatorPubkey: creatorPubkey,
      add: false,
      retryLater: retryLater,
    );
  }

  @override
  Future<PeopleListPublishResult> subscribeToSeries({
    required String ownerPubkey,
    required String seriesCoordinate,
  }) {
    return _mutate(
      ownerPubkey: ownerPubkey,
      seriesCoordinate: seriesCoordinate,
      add: true,
    );
  }

  @override
  Future<PeopleListPublishResult> unsubscribeFromSeries({
    required String ownerPubkey,
    required String seriesCoordinate,
  }) {
    return _mutate(
      ownerPubkey: ownerPubkey,
      seriesCoordinate: seriesCoordinate,
      add: false,
    );
  }

  @override
  Future<PeopleListPublishResult> reconcile({required String ownerPubkey}) {
    if (_pendingRemovals[ownerPubkey]?.isNotEmpty != true) {
      return Future.value(const PeopleListPublishResult.noop());
    }
    return _mutate(ownerPubkey: ownerPubkey, add: false);
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final subject in [..._subjects.values, ..._seriesSubjects.values]) {
      await subject.close();
    }
    _subjects.clear();
    _seriesSubjects.clear();
    _snapshots.clear();
    _mutationTails.clear();
    _inFlightReads.clear();
    _pendingRemovals.clear();
  }

  /// Queues a mutation behind every operation already queued for
  /// [ownerPubkey].
  ///
  /// Given neither [creatorPubkey] nor [seriesCoordinate], it mutates
  /// nothing by itself and only republishes outstanding removals — see
  /// [reconcile].
  Future<PeopleListPublishResult> _mutate({
    required String ownerPubkey,
    required bool add,
    String? creatorPubkey,
    String? seriesCoordinate,
    bool retryLater = false,
  }) {
    return _serializeOwner(
      ownerPubkey,
      () => _applyMutation(
        ownerPubkey: ownerPubkey,
        creatorPubkey: creatorPubkey,
        seriesCoordinate: seriesCoordinate,
        add: add,
        retryLater: retryLater,
      ),
    );
  }

  Future<T> _serializeOwner<T>(
    String ownerPubkey,
    Future<T> Function() operation,
  ) {
    final previous = _mutationTails[ownerPubkey] ?? Future<void>.value();
    final result = previous.then((_) => operation());
    // An error must not strand the next read or mutation in this owner's queue.
    _mutationTails[ownerPubkey] = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  Future<PeopleListPublishResult> _applyMutation({
    required String ownerPubkey,
    required String? creatorPubkey,
    required String? seriesCoordinate,
    required bool add,
    required bool retryLater,
  }) async {
    if (_disposed) return const PeopleListPublishResult.failed();
    if (creatorPubkey != null &&
        (creatorPubkey.isEmpty || creatorPubkey == ownerPubkey)) {
      // Subscribing to your own posts is meaningless; the push service drops
      // self-references anyway, so never write one.
      return const PeopleListPublishResult.noop();
    }
    if (seriesCoordinate != null &&
        (seriesCoordinate.isEmpty ||
            _authorOf(seriesCoordinate) == ownerPubkey)) {
      // Nobody is told about their own episodes.
      return const PeopleListPublishResult.noop();
    }

    final _NotifyListSnapshot snapshot;
    try {
      snapshot = await _loadFreshSnapshot(ownerPubkey);
    } on NotifySubscriptionsUnavailableException catch (error) {
      // Publishing against a base set we could not read would delete every
      // subscription the read failed to load.
      if (creatorPubkey != null && retryLater) {
        _recordPendingRemoval(ownerPubkey, creatorPubkey);
      }
      return PeopleListPublishResult.failed(error: error);
    }

    final desired = <String>{...snapshot.creators}
      ..removeAll(_pendingRemovals[ownerPubkey] ?? const <String>{});
    if (creatorPubkey != null) {
      if (add) {
        desired.add(creatorPubkey);
      } else {
        desired.remove(creatorPubkey);
      }
    }
    final desiredSeries = <String>{...snapshot.series};
    if (seriesCoordinate != null) {
      if (add) {
        desiredSeries.add(seriesCoordinate);
      } else {
        desiredSeries.remove(seriesCoordinate);
      }
    }

    if (_sameMembers(desired, snapshot.creators) &&
        _sameMembers(desiredSeries, snapshot.series)) {
      // The published list already matches what we want, so every pending
      // removal is satisfied without a write.
      _pendingRemovals.remove(ownerPubkey);
      return const PeopleListPublishResult.noop();
    }

    final result = await _publishReplacement(
      ownerPubkey: ownerPubkey,
      creators: desired,
      series: desiredSeries,
      previousCreatedAt: snapshot.createdAt,
      sourceTags: snapshot.sourceTags,
      sourceContent: snapshot.sourceContent,
    );

    if (result.submitted) {
      // `desired` excluded every pending removal, so a submitted publish
      // clears all of them at once.
      _pendingRemovals.remove(ownerPubkey);
    } else if (creatorPubkey != null && retryLater) {
      _recordPendingRemoval(ownerPubkey, creatorPubkey);
    }
    return result;
  }

  /// Publishes the full list. A partial list would be a destructive write:
  /// the event is replaceable, so omitted members are removed.
  Future<PeopleListPublishResult> _publishReplacement({
    required String ownerPubkey,
    required Set<String> creators,
    required Set<String> series,
    required int previousCreatedAt,
    required List<List<String>>? sourceTags,
    required String? sourceContent,
  }) async {
    final payload = Nip51PeopleListCodec.encodeReserved(
      dTag: Nip51PeopleListCodec.notifyDTag,
      title: _notifyListTitle,
      pubkeys: creators,
      addresses: series,
      sourceTags: sourceTags,
      sourceContent: sourceContent,
    );

    // NIP-33 replacement resolves by created_at, and relay behaviour for a
    // tie is unspecified. Two toggles inside the same second would otherwise
    // be a coin flip over which survives, so step past the previous event.
    final nowSeconds = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final createdAt = nowSeconds > previousCreatedAt
        ? nowSeconds
        : previousCreatedAt + 1;

    final event = Event(
      ownerPubkey,
      payload.kind,
      payload.tags,
      payload.content,
      createdAt: createdAt,
    );

    try {
      final sent = await _nostrClient.publishEvent(event);
      if (sent is! PublishSuccess) {
        Log.warning(
          'Notify list publish returned no event for owner '
          '${pubkeyForLogs(ownerPubkey)}',
          name: _logName,
          category: LogCategory.relay,
        );
        return const PeopleListPublishResult.failed();
      }
      _publishSnapshot(
        ownerPubkey,
        _NotifyListSnapshot(
          creators: creators,
          series: series,
          createdAt: createdAt,
          sourceTags: sent.event.tags,
          sourceContent: sent.event.content,
          eventId: sent.event.id,
        ),
      );
      return PeopleListPublishResult.submitted(eventId: sent.event.id);
    } on Object catch (error, stackTrace) {
      Log.error(
        'Failed to publish notify list for owner ${pubkeyForLogs(ownerPubkey)}',
        name: _logName,
        category: LogCategory.relay,
        error: error,
        stackTrace: stackTrace,
      );
      // Snapshot intentionally untouched so the caller can revert optimistic
      // UI and a retry re-reads the unchanged base set.
      return PeopleListPublishResult.failed(error: error);
    }
  }

  /// Returns the cached snapshot, reading from relays once when absent.
  ///
  /// Throws [NotifySubscriptionsUnavailableException] when the list has never
  /// been read successfully. The failure is deliberately not cached, so the
  /// next call retries.
  Future<_NotifyListSnapshot> _ensureSnapshot(String ownerPubkey) async {
    _expireCachedSnapshot(ownerPubkey);
    final cached = _snapshots[ownerPubkey];
    if (cached != null) return cached;

    final inFlight = _inFlightReads[ownerPubkey];
    if (inFlight != null) return inFlight;

    final read = _loadFreshSnapshot(ownerPubkey);
    _inFlightReads[ownerPubkey] = read;
    try {
      return await read;
    } finally {
      _inFlightReads.remove(ownerPubkey)?.ignore();
    }
  }

  /// Fetches the complete relay source even when a display snapshot exists.
  /// A failed read never lends that cached snapshot to a replacing write.
  ///
  /// Throws [NotifySubscriptionsUnavailableException] when the read fails.
  Future<_NotifyListSnapshot> _loadFreshSnapshot(String ownerPubkey) async {
    if (_disposed) throw NotifySubscriptionsUnavailableException(ownerPubkey);
    final loaded = await _readFromRelays(ownerPubkey);
    if (_disposed) throw NotifySubscriptionsUnavailableException(ownerPubkey);

    // This device's own last publish can outlive its NIP-40 expiration. The
    // relays stopped serving it, so it is no base to build on, but the next
    // publish must still supersede its revision.
    final previous = _snapshots[ownerPubkey];
    final current = previous != null && previous.hasExpiredAt(clock.now())
        ? previous.emptied()
        : previous;

    // A relay may still echo a revision replaced by this device. Keep the
    // complete newer source so rapid mutations do not undo one another.
    final winner = current != null && current.supersedes(loaded)
        ? current
        : loaded;
    // Emit only the winner, so an expired snapshot that loses never shows
    // listeners an empty list on its way out.
    if (!identical(winner, previous)) _publishSnapshot(ownerPubkey, winner);
    return winner;
  }

  /// Replaces a cached snapshot whose NIP-40 expiration has passed with its
  /// emptied form, so reads and new watchers stop showing a list the relays
  /// no longer serve.
  void _expireCachedSnapshot(String ownerPubkey) {
    final cached = _snapshots[ownerPubkey];
    if (cached != null && cached.hasExpiredAt(clock.now())) {
      _publishSnapshot(ownerPubkey, cached.emptied());
    }
  }

  /// Reads the current `d=notify` event for [ownerPubkey].
  ///
  /// The read goes through [NostrClient.readCurrentVersion], which needs an
  /// answer from every configured relay. A read that heard only some of them
  /// cannot tell "this user has no subscriptions" from "the newest list sits
  /// on a relay that did not answer", and the difference is destructive: the
  /// caller would publish a replacement that deletes what only that relay
  /// held. A failed read therefore throws
  /// [NotifySubscriptionsUnavailableException], with the relays that were
  /// missing when that is why.
  Future<_NotifyListSnapshot> _readFromRelays(String ownerPubkey) async {
    try {
      final read = await _nostrClient.readCurrentVersion(
        kind: Nip51PeopleListCodec.kind,
        pubkey: ownerPubkey,
        dTag: Nip51PeopleListCodec.notifyDTag,
      );
      switch (read) {
        case CurrentVersionFailed(:final noRelay):
          Log.warning(
            'Notify list unreadable for owner ${pubkeyForLogs(ownerPubkey)} '
            '(noRelay: $noRelay)',
            name: _logName,
            category: LogCategory.relay,
          );
          throw NotifySubscriptionsUnavailableException(
            ownerPubkey,
            gap: RelayGap.of(
              read,
              defaultRelayUrl: _nostrClient.defaultRelayUrl,
            ),
          );
        case CurrentVersionAbsent():
          return _NotifyListSnapshot(
            creators: const {},
            series: const {},
            createdAt: 0,
          );
        case CurrentVersionFound(:final event):
          final members = Nip51PeopleListCodec.decodeReservedMembers(
            event,
            dTag: Nip51PeopleListCodec.notifyDTag,
          );
          final series = Nip51PeopleListCodec.decodeReservedAddresses(
            event,
            dTag: Nip51PeopleListCodec.notifyDTag,
          );
          if (members == null || series == null) {
            // Not the address that was asked for, so not a base to build on.
            Log.warning(
              'Notify list read for owner ${pubkeyForLogs(ownerPubkey)} '
              'returned event ${event.id} at another address',
              name: _logName,
              category: LogCategory.relay,
            );
            throw NotifySubscriptionsUnavailableException(ownerPubkey);
          }
          final snapshot = _NotifyListSnapshot(
            creators: members.toSet(),
            series: series.toSet(),
            createdAt: event.createdAt,
            sourceTags: event.tags,
            sourceContent: event.content,
            eventId: event.id,
          );
          // A relay that ignores NIP-40 can still return a list past its
          // expiration; the others no longer serve it, so it counts as none.
          return snapshot.hasExpiredAt(clock.now())
              ? snapshot.emptied()
              : snapshot;
      }
    } on NotifySubscriptionsUnavailableException {
      rethrow;
    } on Object catch (error) {
      Log.warning(
        'Failed to read notify list for owner ${pubkeyForLogs(ownerPubkey)}: '
        '$error',
        name: _logName,
        category: LogCategory.relay,
      );
      throw NotifySubscriptionsUnavailableException(ownerPubkey);
    }
  }

  void _recordPendingRemoval(String ownerPubkey, String creatorPubkey) {
    (_pendingRemovals[ownerPubkey] ??= <String>{}).add(creatorPubkey);
  }

  void _publishSnapshot(String ownerPubkey, _NotifyListSnapshot snapshot) {
    if (_disposed) return;
    _snapshots[ownerPubkey] = snapshot;
    final subject = _subjects[ownerPubkey];
    if (subject != null && !subject.isClosed) {
      subject.add(snapshot.creators);
    }
    final seriesSubject = _seriesSubjects[ownerPubkey];
    if (seriesSubject != null && !seriesSubject.isClosed) {
      seriesSubject.add(snapshot.series);
    }
  }

  BehaviorSubject<Set<String>> _seriesSubjectFor(String ownerPubkey) {
    return _seriesSubjects.putIfAbsent(ownerPubkey, () {
      final seed = _snapshots[ownerPubkey]?.series;
      // Unseeded until read, for the reason given in [_subjectFor].
      return seed == null
          ? BehaviorSubject<Set<String>>()
          : BehaviorSubject<Set<String>>.seeded(seed);
    });
  }

  /// The author of an `<kind>:<pubkey>:<d>` coordinate, or null when it has
  /// none.
  static String? _authorOf(String coordinate) {
    final parts = coordinate.split(':');
    return parts.length >= 3 ? parts[1] : null;
  }

  BehaviorSubject<Set<String>> _subjectFor(String ownerPubkey) {
    return _subjects.putIfAbsent(ownerPubkey, () {
      final seed = _snapshots[ownerPubkey]?.creators;
      // Unseeded until something has actually been read or published: an
      // unverified empty set would let a listener enable a control whose
      // first tap replaces the real list with just that one member.
      return seed == null
          ? BehaviorSubject<Set<String>>()
          : BehaviorSubject<Set<String>>.seeded(seed);
    });
  }

  static bool _sameMembers(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}

/// Immutable view of the notify list and its complete replacement source.
///
/// The timestamp is kept so the next publish can step past it — see
/// `_publishReplacement`. Null source fields mean no relay event exists yet,
/// which is distinct from an existing event with no members or empty content.
class _NotifyListSnapshot {
  _NotifyListSnapshot({
    required Set<String> creators,
    required Set<String> series,
    required this.createdAt,
    List<List<String>>? sourceTags,
    this.sourceContent,
    this.eventId,
  }) : assert(
         (sourceTags == null) == (sourceContent == null),
         'sourceTags and sourceContent must both be present or both be absent',
       ),
       creators = Set<String>.unmodifiable(creators),
       series = Set<String>.unmodifiable(series),
       sourceTags = sourceTags == null
           ? null
           : List<List<String>>.unmodifiable(
               sourceTags.map(List<String>.unmodifiable),
             );

  final Set<String> creators;

  /// Coordinates of the series subscribed to, from the list's `a` tags.
  final Set<String> series;
  final int createdAt;
  final List<List<String>>? sourceTags;
  final String? sourceContent;
  final String? eventId;

  /// Whether the NIP-40 expiration of the source event has been reached at
  /// [now].
  bool hasExpiredAt(DateTime now) {
    final tags = sourceTags;
    return tags != null && Nip51PeopleListCodec.hasExpired(tags, now: now);
  }

  /// Whether this revision replaces [other]: a newer `created_at`, or the
  /// same one with the lower event ID, which NIP-01 keeps.
  bool supersedes(_NotifyListSnapshot other) =>
      createdAt > other.createdAt ||
      (createdAt == other.createdAt &&
          eventId != null &&
          other.eventId != null &&
          eventId!.compareTo(other.eventId!) < 0);

  /// No members and no source, at this snapshot's revision, so the next
  /// publish starts a fresh list that still replaces this one.
  _NotifyListSnapshot emptied() => _NotifyListSnapshot(
    creators: const {},
    series: const {},
    createdAt: createdAt,
    // Expiration clears the payload, but the ID still breaks timestamp ties.
    eventId: eventId,
  );
}
