// ABOUTME: Regression tests for #10810: local reposts follow what the relays
// ABOUTME: hold. Drives RepostsRepository through a real NostrClient and relay
// ABOUTME: pool over a scripted relay that ends each read with EOSE, CLOSED or
// ABOUTME: a late answer, and drops a deleted repost as Divine's relay does.

import 'dart:async';

import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:reposts_repository/reposts_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test/test.dart';

class _MockRelayManager extends Mock implements RelayManager {}

/// How a [_ScriptedRelay] answers a read.
enum _Reply {
  /// Every matching event, then EOSE.
  answer,

  /// A CLOSED before any event.
  closed,

  /// A CLOSED that asking again would not change, as from a relay that lets
  /// nobody but its members read.
  refused,

  /// Every matching event, then CLOSED. The read has the events but does not
  /// count as finished, as when another relay stays silent.
  partial,

  /// The same as [answer], sent when the test calls [_ScriptedRelay.release].
  held,
}

/// Which read a REQ is, judged from its single filter.
enum _Read { reposts, liveSubscription, targetedReposts, deletions }

_Read _classify(Filter filter) {
  if (filter.kinds!.contains(EventKind.eventDeletion)) return _Read.deletions;
  if (filter.a?.isNotEmpty ?? false) return _Read.targetedReposts;
  return filter.limit == 1 ? _Read.liveSubscription : _Read.reposts;
}

/// A relay whose answer to each kind of read is chosen by the test.
class _ScriptedRelay extends Relay {
  _ScriptedRelay(String url) : super(url, RelayStatus(url));

  final List<Event> store = [];
  final Map<_Read, _Reply> replies = {};
  final List<_Read> reads = [];
  final List<Event> published = [];

  /// Whether a deleted repost is left out of answers. NIP-09 makes dropping it
  /// a SHOULD, and Divine's relay does; a relay the deletion never reached, or
  /// one that ignores it, keeps serving the repost.
  bool hidesDeleted = true;

  /// Whether a published event is stored and acknowledged with `OK true`.
  bool acceptsEvents = true;

  /// Whether a publish can be sent at all. A repost counts as published once
  /// it is sent, so only this makes one fail.
  bool sendsEvents = true;

  /// Runs while a publish of the given kind is being sent.
  final Map<int, FutureOr<void> Function(Event event)> onPublish = {};

  final List<Completer<void>> _held = [];
  final Map<_Read, Completer<void>> _awaited = {};
  String? _liveSubscriptionId;

  /// Completes when this relay next receives a read of [read].
  Future<void> nextRead(_Read read) =>
      (_awaited[read] ??= Completer<void>()).future;

  /// Sends every answer [_Reply.held] is holding back.
  void release() {
    for (final answer in _held) {
      answer.complete();
    }
    _held.clear();
  }

  /// Sends [event] on the live reposts subscription.
  Future<void> pushLive(Event event) =>
      _deliver(['EVENT', _liveSubscriptionId, event.toJson()]);

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    return true;
  }

  @override
  Future<void> disconnect() async {
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (message.first == 'REQ') {
      final subId = message[1] as String;
      final filter = Filter.fromJson(
        Map<String, dynamic>.from(message[2] as Map),
      );
      final read = _classify(filter);
      reads.add(read);
      if (read == _Read.liveSubscription) _liveSubscriptionId = subId;
      _awaited.remove(read)?.complete();
      unawaited(_answer(subId, filter, replies[read] ?? _Reply.answer));
    } else if (message.first == 'EVENT') {
      final event = Event.fromJson(
        Map<String, dynamic>.from(message[1] as Map),
      );
      published.add(event);
      await onPublish[event.kind]?.call(event);
      if (!sendsEvents) return false;
      if (acceptsEvents) store.add(event);
      unawaited(_ack(event));
    }
    return true;
  }

  bool isDeleted(Event event) => store.any(
    (d) =>
        d.kind == EventKind.eventDeletion &&
        d.pubkey == event.pubkey &&
        d.tags.any((t) => t.length > 1 && t[0] == 'e' && t[1] == event.id),
  );

  Future<void> _ack(Event event) async {
    await pumpEventQueue();
    await _deliver([
      'OK',
      event.id,
      acceptsEvents,
      if (acceptsEvents) '' else 'error: this relay refuses events',
    ]);
  }

  Future<void> _answer(String subId, Filter filter, _Reply reply) async {
    final release = Completer<void>();
    // Registered before the first await, so that a test which has seen the
    // read arrive can release it at any time.
    reply == _Reply.held ? _held.add(release) : release.complete();
    // The pool records a query only after send() returns, so let it.
    await pumpEventQueue();
    await release.future;
    if (reply == _Reply.closed) {
      return _deliver(['CLOSED', subId, 'error: shutting down']);
    }
    if (reply == _Reply.refused) {
      return _deliver(['CLOSED', subId, 'restricted: members only']);
    }
    final matches =
        store
            .where(filter.checkEvent)
            .where((e) => !hidesDeleted || !isDeleted(e))
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final event in matches.take(filter.limit ?? matches.length)) {
      await _deliver(['EVENT', subId, event.toJson()]);
    }
    if (reply == _Reply.partial) {
      return _deliver(['CLOSED', subId, 'error: shutting down']);
    }
    await _deliver(['EOSE', subId]);
  }

  Future<void> _deliver(List<dynamic> json) async {
    final dynamic result = onMessage?.call(this, json);
    if (result is Future) await result;
  }
}

class _MemoryRepostsStorage implements RepostsLocalStorage {
  final Map<String, RepostRecord> records = {};

  /// Whether deleting a row fails, as it does on a full or damaged disk.
  bool failsDeletes = false;

  /// Whether saving a row fails, for the same reason.
  bool failsSaves = false;

  /// Holds back the answer to the next read of all rows. The answer is what
  /// was stored when the read began.
  Completer<void>? holdsNextRead;

  @override
  Future<void> saveRepostRecord(RepostRecord record) async {
    if (failsSaves) throw Exception('disk full');
    records[record.addressableId] = record;
  }

  @override
  Future<void> saveRepostRecordsBatch(List<RepostRecord> batch) async {
    for (final record in batch) {
      records[record.addressableId] = record;
    }
  }

  @override
  Future<bool> deleteRepostRecord(String addressableId) async {
    if (failsDeletes) throw Exception('disk full');
    return records.remove(addressableId) != null;
  }

  @override
  Future<RepostRecord?> getRepostRecord(String addressableId) async =>
      records[addressableId];

  @override
  Future<String?> getRepostEventId(String addressableId) async =>
      records[addressableId]?.repostEventId;

  @override
  Future<List<RepostRecord>> getAllRepostRecords() async {
    final stored = records.values.toList();
    final held = holdsNextRead;
    holdsNextRead = null;
    await held?.future;
    return stored;
  }

  @override
  Future<Set<String>> getRepostedAddressableIds() async => records.keys.toSet();

  @override
  Future<bool> isReposted(String addressableId) async =>
      records.containsKey(addressableId);

  @override
  Stream<Set<String>> watchRepostedAddressableIds() =>
      Stream.value(records.keys.toSet());

  @override
  Future<void> clearAll() async => records.clear();
}

// Synthetic keys and ids only.
const _userSecret =
    '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _author =
    '4f2c1b7e9a3d5c8f0e6b2a1d7c9e3f5a8b0d2c4e6f8a1b3c5d7e9f0a2b4c6d8e';
const _coord = '34236:$_author:relay-sync-10810';
const _otherCoord = '34236:$_author:relay-sync-10810-other';

int get _now => DateTime.now().millisecondsSinceEpoch ~/ 1000;

class _Harness {
  _Harness({
    required this.repo,
    required this.nostr,
    required this.relay,
    required this.storage,
    required this.signer,
    required this.user,
    required this.queued,
  });

  final RepostsRepository repo;
  final Nostr nostr;
  final _ScriptedRelay relay;
  final _MemoryRepostsStorage storage;
  final LocalNostrSigner signer;
  final String user;

  /// Every action handed to the offline queue, as `repost:<coordinate>` or
  /// `unrepost:<coordinate>`.
  final List<String> queued;
  bool online = true;

  /// Whether handing an action to the offline queue fails.
  bool queueFails = false;

  /// The reposts the offline queue still has to delete.
  Future<Set<String>> Function() queuedDeletions = () async => {};

  /// Runs while the first action is being handed to the offline queue.
  Future<void> Function()? onNextQueued;

  Future<Event> _sign(int kind, List<List<String>> tags, int createdAt) async =>
      (await signer.signEvent(
        Event(user, kind, tags, '', createdAt: createdAt),
      ))!;

  /// A kind 16 by this account reposting the video at [coordinate].
  Future<Event> repostEvent({
    String coordinate = _coord,
    int secondsAgo = 3600,
  }) => _sign(EventKind.genericRepost, [
    ['k', coordinate.split(':').first],
    ['a', coordinate],
    ['p', _author],
  ], _now - secondsAgo);

  /// A kind 5 by this account taking [repost] back.
  Future<Event> deletionOf(Event repost) => _sign(EventKind.eventDeletion, [
    ['e', repost.id],
    ['k', '16'],
  ], repost.createdAt + 60);

  /// Puts [repost] in local storage, as an earlier session left it.
  void hold(Event repost) {
    final coordinate = repost.tags.firstWhere((t) => t[0] == 'a')[1];
    storage.records[coordinate] = RepostRecord(
      addressableId: coordinate,
      repostEventId: repost.id,
      originalAuthorPubkey: _author,
      createdAt: DateTime.fromMillisecondsSinceEpoch(repost.createdAt * 1000),
    );
  }

  /// Puts a repost that was not published yet in local storage, as an app
  /// closed during the relay check or the publish leaves it.
  void holdUnpublished({required Duration age, String coordinate = _coord}) {
    storage.records[coordinate] = RepostRecord(
      addressableId: coordinate,
      repostEventId: 'pending_repost_$coordinate',
      originalAuthorPubkey: _author,
      createdAt: DateTime.now().subtract(age),
    );
  }

  /// Waits for work the repository does not hand back, until [isDone].
  Future<void> settled(bool Function() isDone) async {
    for (var i = 0; i < 50 && !isDone(); i++) {
      await pumpEventQueue();
    }
  }

  /// This account's reposts of [_coord] that the relay holds and has no
  /// deletion for.
  List<String> get liveReposts => [
    for (final event in relay.store)
      if (event.kind == EventKind.genericRepost &&
          event.tags.any((t) => t[0] == 'a' && t[1] == _coord) &&
          !relay.isDeleted(event))
        event.id,
  ];

  Iterable<Event> publishedOf(int kind) =>
      relay.published.where((e) => e.kind == kind);

  /// The reposts named by the deletions sent so far, in that order.
  List<String> get deletedIds => [
    for (final deletion in publishedOf(EventKind.eventDeletion))
      for (final tag in deletion.tags)
        if (tag[0] == 'e') tag[1],
  ];

  Future<String> repost({String coordinate = _coord}) => repo.repostVideo(
    addressableId: coordinate,
    originalAuthorPubkey: _author,
  );

  Future<String> replayRepost({DateTime? requestedAt}) =>
      repo.executeRepostAction(
        addressableId: _coord,
        originalAuthorPubkey: _author,
        requestedAt: requestedAt,
      );

  Future<void> replayUnrepost({DateTime? takenBackAt}) =>
      repo.executeUnrepostAction(_coord, takenBackAt: takenBackAt);
}

DateTime _ago(int seconds) =>
    DateTime.now().subtract(Duration(seconds: seconds));

/// Now, as the queue reads it back: its database keeps whole seconds.
DateTime get _queueNow => DateTime.fromMillisecondsSinceEpoch(_now * 1000);

Future<_Harness> _harness({bool withQueue = true}) async {
  final signer = LocalNostrSigner(_userSecret);
  final nostr = Nostr(signer, [], _ScriptedRelay.new);
  final user = await nostr.ensurePublicKey();
  const url = 'wss://scripted.example';
  final relay = _ScriptedRelay(url);
  expect(await nostr.relayPool.add(relay), isTrue);

  final relayManager = _MockRelayManager();
  when(() => relayManager.connectedRelays).thenReturn([url]);
  when(() => relayManager.configuredRelays).thenReturn([url]);
  when(() => relayManager.defaultRelayUrl).thenReturn(url);
  when(() => relayManager.needsBackgroundPublishRecovery).thenReturn(false);
  when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
  when(() => relayManager.diagnosticsSink).thenReturn(null);
  when(relayManager.dispose).thenAnswer((_) async {});
  when(relayManager.retryDisconnectedRelays).thenAnswer((_) async {});

  final client = NostrClient.forTesting(
    nostr: nostr,
    relayManager: relayManager,
  );
  final storage = _MemoryRepostsStorage();
  final queued = <String>[];
  late final _Harness harness;
  final repo = RepostsRepository(
    nostrClient: client,
    localStorage: storage,
    isOnline: () => harness.online,
    queuedDeletions: () => harness.queuedDeletions(),
    queueOfflineAction: withQueue
        ? ({
            required isRepost,
            required addressableId,
            required originalAuthorPubkey,
            takenBackAt,
            eventId,
          }) async {
            if (harness.queueFails) throw Exception('disk full');
            final onQueued = harness.onNextQueued;
            harness.onNextQueued = null;
            await onQueued?.call();
            queued.add('${isRepost ? 'repost' : 'unrepost'}:$addressableId');
          }
        : null,
  );
  addTearDown(() async {
    relay.release();
    repo.dispose();
    await client.dispose();
  });
  return harness = _Harness(
    repo: repo,
    nostr: nostr,
    relay: relay,
    storage: storage,
    signer: signer,
    user: user,
    queued: queued,
  );
}

void main() {
  setUpAll(() => registerFallbackValue(''));
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('RepostsRepository follows the relays (#10810)', () {
    group('syncUserReposts', () {
      test('drops a held repost another device took back, which the relay '
          'no longer returns', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..relay.store.addAll([repost, await h.deletionOf(repost)]);

        final result = await h.repo.syncUserReposts();

        expect(result.orderedAddressableIds, isEmpty);
        expect(h.storage.records, isEmpty);
      });

      test('does not bring back a retracted repost a relay still '
          'returns', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.relay
          ..hidesDeleted = false
          ..store.addAll([repost, await h.deletionOf(repost)]);

        final result = await h.repo.syncUserReposts();

        expect(result.orderedAddressableIds, isEmpty);
        expect(h.storage.records, isEmpty);
      });

      test('keeps a held repost the relay neither returns nor has a deletion '
          'for', () async {
        final h = await _harness();
        h.hold(await h.repostEvent());

        final result = await h.repo.syncUserReposts();

        expect(result.orderedAddressableIds, equals([_coord]));
        expect(h.storage.records.keys, equals([_coord]));
      });

      test('falls back to an older live repost when the held one was taken '
          'back', () async {
        final h = await _harness();
        final older = await h.repostEvent();
        final newer = await h.repostEvent(secondsAgo: 60);
        h
          ..hold(newer)
          ..relay.store.addAll([older, newer, await h.deletionOf(newer)]);

        await h.repo.syncUserReposts();

        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));
      });

      test('shows a repost whose deletions read was refused until a later '
          'sync finds the deletion', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.relay
          ..hidesDeleted = false
          ..store.addAll([repost, await h.deletionOf(repost)])
          ..replies[_Read.deletions] = _Reply.closed;

        final short = await h.repo.syncUserReposts();
        h.relay.replies.clear();
        final complete = await h.repo.syncUserReposts();

        expect(short.orderedAddressableIds, equals([_coord]));
        expect(complete.orderedAddressableIds, isEmpty);
      });

      test('does not bring back a repost whose unrepost still waits in the '
          'queue', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..relay.store.add(repost)
          ..online = false;
        await h.repo.unrepostVideo(_coord);

        final result = await h.repo.syncUserReposts();

        expect(result.orderedAddressableIds, isEmpty);
      });

      test('does not bring back a repost whose row could not be '
          'deleted', () async {
        final h = await _harness();
        h.hold(await h.repostEvent());
        await h.repo.syncUserReposts();
        expect(h.repo.isRepostedSync(_coord), isTrue);
        h
          ..storage.failsDeletes = true
          ..online = false;
        await h.repo.unrepostVideo(_coord);

        final result = await h.repo.syncUserReposts();

        expect(h.storage.records, isNotEmpty);
        expect(result.orderedAddressableIds, isEmpty);
      });

      test('keeps a repost it just published although its row could not be '
          'saved', () async {
        final h = await _harness();
        h.relay.onPublish[EventKind.genericRepost] = (_) =>
            h.storage.failsSaves = true;
        final id = await h.repost();
        h.relay.replies[_Read.reposts] = _Reply.closed;

        await h.repo.syncUserReposts();

        expect((await h.repo.getRepostRecord(_coord))?.repostEventId, id);
      });

      test('does not replace the held repost with a newer one this device '
          'already took back', () async {
        final h = await _harness();
        final older = await h.repostEvent();
        final newer = await h.repostEvent(secondsAgo: 60);
        h
          ..hold(newer)
          ..relay.store.addAll([older, newer])
          ..online = false;
        await h.repo.unrepostVideo(_coord);
        await h.repo.syncUserReposts();
        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));

        await h.repo.syncUserReposts();

        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));
      });

      test('replaces the placeholder of a queued repost with the one the '
          'relay holds', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        final live = await h.repostEvent();
        h.relay.store.add(live);

        await h.repo.syncUserReposts();

        expect(h.storage.records[_coord]?.repostEventId, equals(live.id));
      });

      test('writes nothing back once the cache was cleared', () async {
        final h = await _harness();
        h.relay
          ..store.add(await h.repostEvent())
          ..replies[_Read.reposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.reposts);
        final sync = h.repo.syncUserReposts();
        await read;

        await h.repo.clearCache();
        h.relay.release();

        expect((await sync).isEmpty, isTrue);
        expect(h.storage.records, isEmpty);
      });

      test('writes nothing back when the cache is cleared while the queue is '
          'asked about its deletions', () async {
        final h = await _harness();
        h
          ..queuedDeletions = (() async {
            await h.repo.clearCache();
            return {};
          })
          ..relay.store.add(await h.repostEvent());

        expect((await h.repo.syncUserReposts()).isEmpty, isTrue);
        expect(h.storage.records, isEmpty);
      });

      test('shows an older live repost instead of one the queue still has to '
          'delete', () async {
        final h = await _harness();
        final leaving = await h.repostEvent();
        final staying = await h.repostEvent(secondsAgo: 7200);
        h
          ..hold(leaving)
          ..queuedDeletions = (() async => {leaving.id})
          ..relay.store.addAll([leaving, staying]);

        await h.repo.syncUserReposts();

        expect(h.storage.records[_coord]?.repostEventId, equals(staying.id));
      });

      test('does not show a repost the queue still has to delete', () async {
        final h = await _harness();
        final leaving = await h.repostEvent();
        h
          ..queuedDeletions = (() async => {leaving.id})
          ..relay.store.add(leaving);

        await h.repo.syncUserReposts();

        expect(h.repo.isRepostedSync(_coord), isFalse);
      });

      test('still syncs when the queued deletions cannot be read', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..queuedDeletions = (() async => throw Exception('disk full'))
          ..relay.store.add(repost);

        await h.repo.syncUserReposts();

        expect(h.repo.isRepostedSync(_coord), isTrue);
      });
    });

    group('initialize', () {
      test('syncs once when it is called again while it runs', () async {
        final h = await _harness();
        h.relay.store.add(await h.repostEvent());

        await Future.wait([h.repo.initialize(), h.repo.initialize()]);

        expect(h.relay.reads.where((r) => r == _Read.reposts), hasLength(1));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('keeps the held reposts when the relay refuses the sync', () async {
        final h = await _harness();
        h
          ..hold(await h.repostEvent())
          ..relay.replies[_Read.reposts] = _Reply.closed;

        await h.repo.initialize();

        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('answers from local storage while the sync still waits for the '
          'relay', () async {
        final h = await _harness();
        h
          ..hold(await h.repostEvent())
          ..relay.replies[_Read.reposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.reposts);
        final startup = h.repo.initialize();
        await read;

        expect(await h.repo.isReposted(_coord), isTrue);

        h.relay.release();
        await startup;
      });

      test('ignores a live repost this device already took back', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.relay.store.add(repost);
        await h.repo.initialize();
        expect(h.repo.isRepostedSync(_coord), isTrue);
        await h.repo.unrepostVideo(_coord);

        await h.relay.pushLive(repost);
        await pumpEventQueue();

        expect(h.repo.isRepostedSync(_coord), isFalse);
      });
      test('reconciles with the relays on a cold start', () async {
        final h = await _harness();
        final takenBack = await h.repostEvent();
        final live = await h.repostEvent(coordinate: _otherCoord);
        final newest = await h.repostEvent(
          coordinate: '34236:$_author:newest',
          secondsAgo: 60,
        );
        h
          ..hold(takenBack)
          ..relay.store.addAll([
            takenBack,
            await h.deletionOf(takenBack),
            live,
            newest,
          ]);

        await h.repo.initialize();

        expect(h.repo.isRepostedSync(_coord), isFalse);
        expect(h.repo.isRepostedSync(_otherCoord), isTrue);
      });

      test('queues only the repost the last session left '
          'unpublished', () async {
        final h = await _harness();
        h
          ..hold(await h.repostEvent(coordinate: _otherCoord))
          ..holdUnpublished(age: const Duration(hours: 23));

        await h.repo.initialize();

        expect(h.queued, equals(['repost:$_coord']));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('does not publish a repost that was left unpublished more than a '
          'day ago', () async {
        final h = await _harness();
        h.holdUnpublished(age: const Duration(hours: 25));

        await h.repo.initialize();

        expect(h.repo.isRepostedSync(_coord), isTrue);
        expect(h.queued, isEmpty);
      });

      test('queues no unpublished repost that is taken back while an earlier '
          'one is queued', () async {
        final h = await _harness();
        h
          ..holdUnpublished(age: const Duration(hours: 1))
          ..holdUnpublished(
            age: const Duration(hours: 1),
            coordinate: _otherCoord,
          )
          ..onNextQueued = () => h.repo.unrepostVideo(_otherCoord);

        await h.repo.initialize();

        expect(h.queued, equals(['unrepost:$_otherCoord', 'repost:$_coord']));
      });

      test('syncs although an unpublished repost cannot be queued', () async {
        final h = await _harness();
        h
          ..holdUnpublished(age: const Duration(hours: 1))
          ..queueFails = true
          ..relay.store.add(await h.repostEvent(coordinate: _otherCoord));

        await h.repo.initialize();

        expect(h.repo.isRepostedSync(_otherCoord), isTrue);
      });

      test('still follows the stored reposts when an unpublished one cannot '
          'be queued', () async {
        final h = await _harness();
        h
          ..holdUnpublished(age: const Duration(hours: 1))
          ..queueFails = true;

        await h.repo.initialize();

        await expectLater(
          h.repo.watchRepostedAddressableIds(),
          emitsInOrder([
            {_coord},
            emitsDone,
          ]),
        );
      });

      group('while the stored reposts are still being read', () {
        test('leaves a repost to the tap that is publishing it', () async {
          final h = await _harness();
          final reading = h.storage.holdsNextRead = Completer<void>();
          h.relay.replies[_Read.targetedReposts] = _Reply.held;
          final startup = h.repo.initialize();
          final check = h.relay.nextRead(_Read.targetedReposts);
          final tap = h.repost();
          await check;

          reading.complete();
          await startup;
          h.relay.release();
          await tap;

          expect(h.queued, isEmpty);
          expect(h.liveReposts, hasLength(1));
        });

        test('knows that a tapped video is reposted already', () async {
          final h = await _harness();
          h.hold(await h.repostEvent());
          final reading = h.storage.holdsNextRead = Completer<void>();
          final startup = h.repo.initialize();

          await expectLater(
            h.repost(),
            throwsA(isA<AlreadyRepostedException>()),
          );

          reading.complete();
          await startup;
          expect(h.publishedOf(EventKind.genericRepost), isEmpty);
        });

        test('keeps an unpublished repost gone that is taken back', () async {
          final h = await _harness();
          h.holdUnpublished(age: const Duration(hours: 1));
          final reading = h.storage.holdsNextRead = Completer<void>();
          final startup = h.repo.initialize();
          await h.repo.unrepostVideo(_coord);

          reading.complete();
          await startup;

          expect(h.repo.isRepostedSync(_coord), isFalse);
          expect(h.queued, equals(['unrepost:$_coord']));
        });
      });
    });

    group('repostVideo', () {
      test('adopts the repost the relay already holds instead of publishing '
          'a second one', () async {
        final h = await _harness();
        final existing = await h.repostEvent();
        h.relay.store.add(existing);

        await expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );

        expect(h.liveReposts, equals([existing.id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(existing.id));
      });

      test('adopts a repost the relay holds under the legacy '
          'coordinate', () async {
        final h = await _harness();
        final existing = await h.repostEvent();
        h.relay.store.add(existing);
        final horizontal = _coord.replaceFirst('34236', '34235');

        await expectLater(
          h.repost(coordinate: horizontal),
          throwsA(isA<AlreadyRepostedException>()),
        );

        expect(h.publishedOf(EventKind.genericRepost), isEmpty);
        expect(h.storage.records.keys, equals([_coord]));
        expect(h.repo.isRepostedSync(horizontal), isTrue);
      });

      test('adopts a live repost while the startup sync still waits for the '
          'relay', () async {
        final h = await _harness();
        h.relay
          ..store.add(await h.repostEvent())
          ..replies[_Read.reposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.reposts);
        final startup = h.repo.initialize();
        await read;

        await expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );
        h.relay.release();
        await startup;

        expect(h.relay.published, isEmpty);
      });

      test('adopts a repost another device made after the startup '
          'sync', () async {
        final h = await _harness();
        await h.repo.initialize();
        final elsewhere = await h.repostEvent(secondsAgo: 5);
        h.relay.store.add(elsewhere);

        await expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );

        expect(h.relay.published, isEmpty);
        expect(h.storage.records[_coord]?.repostEventId, equals(elsewhere.id));
      });

      for (final refused in [_Read.targetedReposts, _Read.deletions]) {
        test('queues the repost when the relay refuses the '
            '${refused.name} read', () async {
          final h = await _harness();
          h.relay
            ..store.add(await h.repostEvent())
            ..replies[refused] = _Reply.closed;

          await h.repost();

          expect(h.queued, equals(['repost:$_coord']));
          expect(h.publishedOf(EventKind.genericRepost), isEmpty);
          expect(h.repo.isRepostedSync(_coord), isTrue);
        });
      }

      test('publishes when a live echo arrives during the check but the '
          'deletion read proves it was taken back', () async {
        final h = await _harness();
        await h.repo.initialize();
        final old = await h.repostEvent(secondsAgo: 0);
        h.relay
          ..hidesDeleted = false
          ..store.addAll([old, await h.deletionOf(old)])
          ..replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final tap = h.repost();
        await read;
        await h.relay.pushLive(old);
        await pumpEventQueue();
        h.relay.release();

        final id = await tap;
        expect(h.liveReposts, equals([id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
        expect(h.queued, isEmpty);
      });

      test('keeps a placeholder when a deleted echo arrives and the '
          'repost read is incomplete', () async {
        final h = await _harness();
        await h.repo.initialize();
        final old = await h.repostEvent(secondsAgo: 0);
        h.relay
          ..hidesDeleted = false
          ..store.addAll([old, await h.deletionOf(old)])
          ..replies[_Read.targetedReposts] = _Reply.partial;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final tap = h.repost();
        await read;
        await h.relay.pushLive(old);
        final pending = await tap;

        expect(h.queued, equals(['repost:$_coord']));
        expect(h.storage.records[_coord]?.repostEventId, pending);
        expect(h.repo.isRepostedSync(_coord), isTrue);
        h.relay.replies.clear();
        final id = await h.replayRepost();
        expect(h.liveReposts, equals([id]));
      });

      test('queues an echo whose deletion read did not finish', () async {
        final h = await _harness();
        await h.repo.initialize();
        final old = await h.repostEvent(secondsAgo: 0);
        h.relay
          ..hidesDeleted = false
          ..store.addAll([old, await h.deletionOf(old)])
          ..replies[_Read.targetedReposts] = _Reply.held
          ..replies[_Read.deletions] = _Reply.closed;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final tap = h.repost();
        await read;
        await h.relay.pushLive(old);
        await pumpEventQueue();
        h.relay.release();

        final pending = await tap;
        expect(h.queued, equals(['repost:$_coord']));
        expect(h.storage.records[_coord]?.repostEventId, pending);
        expect(h.relay.published, isEmpty);
        h.relay.replies.clear();
        final id = await h.replayRepost();
        expect(h.liveReposts, equals([id]));
      });

      test('publishes when a sync finds the live repost deleted while the '
          'queue is asked about its deletions', () async {
        final h = await _harness();
        await h.repo.initialize();
        final old = await h.repostEvent();
        h.relay.store.add(old);
        h.queuedDeletions = () async {
          h.queuedDeletions = () async => {};
          h.relay
            ..hidesDeleted = false
            ..store.add(await h.deletionOf(old));
          await h.repo.syncUserReposts();
          return {};
        };

        final id = await h.repost();

        expect(h.liveReposts, equals([id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
      });

      test('asks again about a repost from another device that arrives '
          'after the check', () async {
        final h = await _harness();
        await h.repo.initialize();
        final elsewhere = await h.repostEvent(secondsAgo: 0);
        h.queuedDeletions = () async {
          h.queuedDeletions = () async => {};
          h.relay.store.add(elsewhere);
          await h.relay.pushLive(elsewhere);
          await pumpEventQueue();
          return {};
        };

        await h.repost();
        expect(h.queued, equals(['repost:$_coord']));

        expect(await h.replayRepost(), equals(elsewhere.id));
        expect(h.liveReposts, equals([elsewhere.id]));
      });

      test('adopts a repost that arrives from another device while it '
          'waits', () async {
        final h = await _harness();
        await h.repo.initialize();
        h.relay.replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final adopted = expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );
        await read;
        final elsewhere = await h.repostEvent(secondsAgo: 0);

        await h.relay.pushLive(elsewhere);
        h.relay.release();
        await adopted;

        expect(h.relay.published, isEmpty);
        expect(h.storage.records[_coord]?.repostEventId, equals(elsewhere.id));
      });

      test('deletes its repost once when it is taken back after the relay '
          'echoed it', () async {
        final h = await _harness();
        await h.repo.initialize();
        h.relay.onPublish[EventKind.genericRepost] = (event) async {
          await h.relay.pushLive(event);
          await h.repo.unrepostVideo(_coord);
        };

        await h.repost();

        expect(h.liveReposts, isEmpty);
        expect(h.publishedOf(EventKind.eventDeletion), hasLength(1));
      });

      test('keeps a repost that arrived from another device when its own '
          'publish fails', () async {
        final h = await _harness(withQueue: false);
        await h.repo.initialize();
        late final Event elsewhere;
        h.relay
          ..sendsEvents = false
          ..onPublish[EventKind.genericRepost] = (_) async {
            elsewhere = await h.repostEvent(secondsAgo: -5);
            await h.relay.pushLive(elsewhere);
            await pumpEventQueue();
          };

        await expectLater(h.repost(), throwsA(isA<RepostFailedException>()));

        expect(h.storage.records[_coord]?.repostEventId, equals(elsewhere.id));
      });

      test('publishes when the relay refuses the check and there is no '
          'queue', () async {
        final h = await _harness(withQueue: false);
        h.relay.replies[_Read.targetedReposts] = _Reply.closed;

        final id = await h.repost();

        expect(h.liveReposts, equals([id]));
      });

      test('publishes a new repost although the relay still serves the one '
          'this device took back', () async {
        final h = await _harness();
        final old = await h.repostEvent();
        h
          ..hold(old)
          ..relay.store.add(old)
          ..online = false;
        await h.repo.unrepostVideo(_coord);
        h.online = true;

        final id = await h.repost();

        expect(id, isNot(equals(old.id)));
        expect(
          h.publishedOf(EventKind.genericRepost).map((e) => e.id),
          equals([id]),
        );
      });

      test(
        'publishes nothing when it is taken back during the check',
        () async {
          final h = await _harness();
          h.relay.replies[_Read.targetedReposts] = _Reply.held;
          final read = h.relay.nextRead(_Read.targetedReposts);
          final repost = h.repost();
          await read;

          await h.repo.unrepostVideo(_coord);
          h.relay.release();
          await repost;

          expect(h.relay.published, isEmpty);
          expect(h.queued, equals(['unrepost:$_coord']));
          expect(h.repo.isRepostedSync(_coord), isFalse);
        },
      );

      test('queues only the take-back when it is taken back during a check the '
          'relay refuses', () async {
        final h = await _harness();
        h.relay.replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final repost = h.repost();
        await read;
        await h.repo.unrepostVideo(_coord);
        h.relay.replies[_Read.deletions] = _Reply.closed;
        h.relay.store.add(await h.repostEvent());

        h.relay.release();
        await repost;

        expect(h.queued, equals(['unrepost:$_coord']));
        expect(h.publishedOf(EventKind.genericRepost), isEmpty);
      });

      for (final isConclusive in [true, false]) {
        test('deletes the reposts ${isConclusive ? 'a' : 'an unfinished'} '
            'check finds when it is taken back meanwhile', () async {
          final h = await _harness();
          h.relay
            ..store.addAll([
              await h.repostEvent(),
              await h.repostEvent(secondsAgo: 7200),
            ])
            ..replies[_Read.targetedReposts] = _Reply.held;
          if (!isConclusive) h.relay.replies[_Read.deletions] = _Reply.closed;
          final read = h.relay.nextRead(_Read.targetedReposts);
          final repost = h.repost();
          await read;

          await h.repo.unrepostVideo(_coord);
          h.relay.release();
          await repost;

          expect(h.liveReposts, isEmpty);
          expect(h.storage.records, isEmpty);
          expect(h.queued, equals(['unrepost:$_coord']));
        });
      }

      for (final replay in [false, true]) {
        test('keeps a later repost from another device after a take-back '
            'during a ${replay ? 'replay' : 'tap'} check', () async {
          final h = await _harness();
          if (replay) {
            h.online = false;
            await h.repost();
            h.online = true;
          }
          final old = await h.repostEvent();
          h.relay
            ..store.add(old)
            ..replies[_Read.targetedReposts] = _Reply.held;
          final read = h.relay.nextRead(_Read.targetedReposts);
          final pending = replay ? h.replayRepost() : h.repost();
          await read;
          await h.repo.unrepostVideo(_coord);
          final later = await h.repostEvent(secondsAgo: -5);
          h.relay.store.add(later);
          h.relay.release();
          await pending;

          expect(h.deletedIds, equals([old.id]));
          expect(h.liveReposts, equals([later.id]));
        });
      }

      test('keeps a later live echo when a take-back interrupts the '
          'deletion lookup', () async {
        final h = await _harness();
        await h.repo.initialize();
        final old = await h.repostEvent();
        h.relay
          ..store.add(old)
          ..replies[_Read.deletions] = _Reply.held;
        final read = h.relay.nextRead(_Read.deletions);
        final tap = h.repost();
        await read;
        await h.repo.unrepostVideo(_coord);
        final later = await h.repostEvent(secondsAgo: -5);
        h.relay.store.add(later);
        await h.relay.pushLive(later);
        await pumpEventQueue();
        h.relay.release();
        await tap;
        h.relay.replies.clear();
        await h.replayUnrepost(takenBackAt: _queueNow);

        expect(h.liveReposts, equals([later.id]));
        expect(h.repo.isRepostedSync(_coord), isTrue);
        expect(h.storage.records[_coord]?.repostEventId, equals(later.id));
      });

      test('keeps the repost it adopts when an older take-back is '
          'replayed', () async {
        final h = await _harness();
        final live = await h.repostEvent();
        h.relay.store.add(live);
        await expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );

        await h.replayUnrepost(takenBackAt: _ago(60));

        expect(h.liveReposts, equals([live.id]));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('deletes its repost when it is taken back while it is being '
          'published', () async {
        final h = await _harness();
        h.relay.onPublish[EventKind.genericRepost] = (_) =>
            h.repo.unrepostVideo(_coord);

        await h.repost();

        expect(h.publishedOf(EventKind.genericRepost), hasLength(1));
        expect(h.liveReposts, isEmpty);
        expect(h.repo.isRepostedSync(_coord), isFalse);
      });

      test('queues the unrepost again when the deletion of a repost taken back '
          'meanwhile is refused', () async {
        final h = await _harness();
        h.relay
          ..onPublish[EventKind.genericRepost] = ((_) =>
              h.repo.unrepostVideo(_coord))
          ..onPublish[EventKind.eventDeletion] = (_) {
            h.relay.acceptsEvents = false;
          };

        await h.repost();

        expect(
          h.queued,
          equals(['unrepost:$_coord', 'unrepost:$_coord']),
        );
        expect(h.repo.isRepostedSync(_coord), isFalse);
      });

      for (final withQueue in [true, false]) {
        test('neither retries nor fails when a repost taken back meanwhile '
            'cannot be sent ${withQueue ? 'with' : 'without'} a '
            'queue', () async {
          final h = await _harness(withQueue: withQueue);
          h.relay
            ..sendsEvents = false
            ..onPublish[EventKind.genericRepost] = (_) =>
                h.repo.unrepostVideo(_coord);

          await expectLater(h.repost(), completes);

          expect(h.queued, equals([if (withQueue) 'unrepost:$_coord']));
          expect(h.repo.isRepostedSync(_coord), isFalse);
        });
      }

      test('lets the first repost through when it is taken back and reposted '
          'again while it is being published', () async {
        final h = await _harness();
        h.relay.onPublish[EventKind.genericRepost] = (_) async {
          await h.repo.unrepostVideo(_coord);
          await h.repost();
        };

        final id = await h.repost();

        expect(h.relay.published.map((e) => e.id), equals([id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
      });

      test('queues the last repost when the first one was deleted while it was '
          'still being sent', () async {
        final h = await _harness();
        await h.repo.initialize();
        h.relay.onPublish[EventKind.genericRepost] = (event) async {
          // Echoed before the send returns, so the take-back can name it.
          await h.relay.pushLive(event);
          await h.repo.unrepostVideo(_coord);
          await h.repost();
        };

        await h.repost();

        expect(h.liveReposts, isEmpty);
        expect(h.queued, equals(['repost:$_coord']));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('does not count the last repost as published when it repeats the '
          'event of a deleted one', () async {
        final h = await _harness();
        await h.repost();
        await h.repo.unrepostVideo(_coord);

        // Within the same second it signs the same event id; a second later it
        // is a repost of its own.
        await h.repost();

        expect([...h.liveReposts, ...h.queued], hasLength(1));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('publishes at once although one of two relays never lets it '
          'read', () async {
        final h = await _harness();
        final members = _ScriptedRelay('wss://members-only.example');
        for (final read in _Read.values) {
          members.replies[read] = _Reply.refused;
        }
        expect(await h.nostr.relayPool.add(members), isTrue);

        final id = await h.repost();

        expect(h.liveReposts, equals([id]));
        expect(h.queued, isEmpty);
      });
    });

    group('executeRepostAction', () {
      test('checks a same-second echo received after queuing for a deletion '
          'even when the relay hides the repost', () async {
        final h = await _harness();
        await h.repo.initialize();
        h.online = false;
        await h.repost();
        final old = await h.repostEvent(secondsAgo: 0);
        h.relay.store.addAll([old, await h.deletionOf(old)]);
        await h.relay.pushLive(old);
        await pumpEventQueue();
        h.online = true;

        final id = await h.replayRepost();
        expect(h.liveReposts, equals([id]));
        expect(h.storage.records[_coord]?.repostEventId, id);
      });

      test('publishes nothing when this device already holds the '
          'repost', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.hold(repost);

        expect(await h.replayRepost(), equals(repost.id));
        expect(h.relay.published, isEmpty);
      });

      for (final isSent in [true, false]) {
        test(
          'queues a repost made again meanwhile when '
          '${isSent ? 'the relay leaves it open' : 'nothing is sent'}',
          () async {
            final h = await _harness();
            h.online = false;
            await h.repost();
            h
              ..online = true
              ..relay.sendsEvents = isSent
              ..relay.replies[_Read.targetedReposts] = _Reply.held;
            if (isSent) {
              h.relay.replies[_Read.deletions] = _Reply.closed;
              h.relay.store.add(await h.repostEvent());
            }
            final read = h.relay.nextRead(_Read.targetedReposts);
            final replay = expectLater(
              h.replayRepost(),
              throwsA(isA<RepostFailedException>()),
            );
            await read;
            await h.repo.unrepostVideo(_coord);
            await h.repost();
            h.relay.release();
            await replay;

            expect(
              h.queued,
              equals(['repost:$_coord', 'unrepost:$_coord', 'repost:$_coord']),
            );
          },
        );
      }

      test('keeps the repost this device holds when the relays do not say '
          'whether it was deleted', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.hold(repost);
        h.relay
          ..store.add(repost)
          ..replies[_Read.deletions] = _Reply.closed;

        await expectLater(
          h.replayRepost(),
          throwsA(isA<RepostUnansweredException>()),
        );
        expect(h.storage.records[_coord]?.repostEventId, equals(repost.id));
        expect(await h.replayRepost(), equals(repost.id));

        expect(h.relay.published, isEmpty);
        expect(h.storage.records[_coord]?.repostEventId, equals(repost.id));
      });

      test('publishes instead of keeping a repost the queue still has to '
          'delete', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..queuedDeletions = (() async => {repost.id})
          ..relay.store.add(repost)
          ..relay.replies[_Read.deletions] = _Reply.closed;

        final id = await h.replayRepost();

        expect(id, isNot(repost.id));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
      });

      test('publishes instead of keeping a repost the queue still has to '
          'delete when no relay answers', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..queuedDeletions = (() async => {repost.id})
          ..relay.replies[_Read.targetedReposts] = _Reply.closed;

        await expectLater(
          h.replayRepost(),
          throwsA(isA<RepostUnansweredException>()),
        );
        final id = await h.replayRepost();

        expect(id, isNot(repost.id));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
      });

      test('adopts the repost the relay already holds', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h.online = true;
        final live = await h.repostEvent();
        h.relay.store.add(live);

        expect(await h.replayRepost(), equals(live.id));

        expect(h.relay.published, isEmpty);
        expect(h.storage.records[_coord]?.repostEventId, equals(live.id));
      });

      for (final viaSync in [true, false]) {
        test('publishes although ${viaSync ? 'a sync' : 'the subscription'} '
            'brought an old repost whose deletion nobody heard', () async {
          final h = await _harness();
          h.relay.replies[_Read.deletions] = _Reply.closed;
          await h.repo.initialize();
          final old = await h.repostEvent();
          h.relay
            ..hidesDeleted = false
            ..store.addAll([old, await h.deletionOf(old)]);
          await h.repost();
          expect(h.queued, equals(['repost:$_coord']));
          viaSync
              ? await h.repo.syncUserReposts()
              : await h.relay.pushLive(old);
          h.relay.replies.clear();

          final id = await h.replayRepost();

          expect(h.liveReposts, equals([id]));
          expect(h.storage.records[_coord]?.repostEventId, equals(id));
        });

        test('publishes although ${viaSync ? 'a sync' : 'the subscription'} '
            'brought an old repost whose deletion is still unclear', () async {
          final h = await _harness();
          h.relay.replies[_Read.deletions] = _Reply.closed;
          await h.repo.initialize();
          final old = await h.repostEvent();
          h.relay
            ..hidesDeleted = false
            ..store.addAll([old, await h.deletionOf(old)]);
          await h.repost();
          viaSync
              ? await h.repo.syncUserReposts()
              : await h.relay.pushLive(old);

          await expectLater(
            h.replayRepost(),
            throwsA(isA<RepostUnansweredException>()),
          );
          final id = await h.replayRepost();

          expect(h.liveReposts, equals([id]));
          expect(h.storage.records[_coord]?.repostEventId, equals(id));
        });
      }

      test('fails once while the relay refuses the check, then '
          'publishes', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h.online = true;
        h.relay.replies[_Read.targetedReposts] = _Reply.closed;

        await expectLater(
          h.replayRepost(),
          throwsA(isA<RepostUnansweredException>()),
        );
        expect(h.relay.published, isEmpty);
        // The queue keeps the action it is replaying.
        expect(h.queued, equals(['repost:$_coord']));
        final id = await h.replayRepost();

        expect(h.liveReposts, equals([id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(id));
      });

      test('publishes nothing when the repost was taken back between two '
          'replays', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h.online = true;
        h.relay.replies[_Read.targetedReposts] = _Reply.closed;
        await expectLater(
          h.replayRepost(),
          throwsA(isA<RepostFailedException>()),
        );
        h.relay.replies.clear();

        await h.repo.unrepostVideo(_coord);
        await h.replayRepost();

        expect(h.publishedOf(EventKind.genericRepost), isEmpty);
      });

      test('publishes nothing when the repost was taken back after a replay '
          'could not send it', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h
          ..online = true
          ..relay.sendsEvents = false;
        await expectLater(
          h.replayRepost(),
          throwsA(isA<RepostFailedException>()),
        );
        h.relay
          ..published.clear()
          ..sendsEvents = true;

        await h.repo.unrepostVideo(_coord);
        await h.replayRepost();

        expect(h.relay.published, isEmpty);
      });

      test('leaves a repost another device made alone when this one was taken '
          'back', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        await h.repo.unrepostVideo(_coord);
        h.online = true;
        final elsewhere = await h.repostEvent();
        h.relay.store.add(elsewhere);

        await h.replayRepost();

        expect(h.liveReposts, equals([elsewhere.id]));
      });

      test('asks the relay as often for a repost that was taken back in '
          'between', () async {
        final h = await _harness();
        h.relay.replies[_Read.targetedReposts] = _Reply.closed;
        for (var tap = 0; tap < 2; tap++) {
          h.online = false;
          await h.repost();
          h.online = true;
          await expectLater(
            h.replayRepost(),
            throwsA(isA<RepostUnansweredException>()),
          );
          if (tap == 0) await h.repo.unrepostVideo(_coord);
        }

        expect(h.relay.published, isEmpty);
      });

      test('leaves the repost to a tap that is still publishing it', () async {
        final h = await _harness();
        h.relay.onPublish[EventKind.genericRepost] = (_) => expectLater(
          h.replayRepost(),
          throwsA(isA<RepostFailedException>()),
        );

        final id = await h.repost();

        expect(h.relay.published.map((e) => e.id), equals([id]));
      });

      test('publishes on every later replay once the relay refused the check '
          'often enough', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h
          ..online = true
          ..relay.replies[_Read.targetedReposts] = _Reply.closed
          ..relay.sendsEvents = false;
        for (var i = 0; i < 3; i++) {
          await expectLater(
            h.replayRepost(),
            throwsA(isA<RepostFailedException>()),
          );
        }
        h.relay.sendsEvents = true;

        final id = await h.replayRepost();

        expect(h.liveReposts, equals([id]));
      });

      for (final relayHoldsOne in [true, false]) {
        test('leaves no repost behind when it is taken back during the check '
            'and the relay holds ${relayHoldsOne ? 'one' : 'none'}', () async {
          final h = await _harness();
          h.online = false;
          await h.repost();
          h.online = true;
          if (relayHoldsOne) h.relay.store.add(await h.repostEvent());
          h.relay.replies[_Read.targetedReposts] = _Reply.held;
          final read = h.relay.nextRead(_Read.targetedReposts);
          final replay = h.replayRepost();
          await read;

          await h.repo.unrepostVideo(_coord);
          h.relay.release();
          await replay;

          expect(h.publishedOf(EventKind.genericRepost), isEmpty);
          expect(h.liveReposts, isEmpty);
          expect(h.repo.isRepostedSync(_coord), isFalse);
        });
      }

      for (final sends in [true, false]) {
        test('leaves no repost behind when it is taken back while the publish '
            '${sends ? 'succeeds' : 'fails'}', () async {
          final h = await _harness();
          h.online = false;
          await h.repost();
          h.online = true;
          h.relay
            ..sendsEvents = sends
            ..onPublish[EventKind.genericRepost] = (_) =>
                h.repo.unrepostVideo(_coord);

          await expectLater(h.replayRepost(), completes);

          expect(h.publishedOf(EventKind.genericRepost), hasLength(1));
          expect(h.liveReposts, isEmpty);
          expect(h.repo.isRepostedSync(_coord), isFalse);
        });
      }
    });

    group('unrepostVideo', () {
      test('hands the take-back of a queued repost to the queue', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h.online = true;

        await h.repo.unrepostVideo(_coord);

        expect(h.queued, equals(['repost:$_coord', 'unrepost:$_coord']));
      });

      test('deletes a repost only once although the relay still serves '
          'it', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        final older = await h.repostEvent(secondsAgo: 7200);
        h
          ..hold(held)
          ..relay.hidesDeleted = false
          ..relay.store.addAll([held, older])
          ..relay.replies[_Read.deletions] = _Reply.closed;

        await h.repo.unrepostVideo(_coord);
        await h.settled(() => h.liveReposts.isEmpty);
        await pumpEventQueue();

        expect(h.deletedIds, equals([held.id, older.id]));
      });

      test('deletes a repost whose first deletion failed when the video is '
          'taken back again', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.store.add(held)
          ..relay.onPublish[EventKind.eventDeletion] = (_) async {
            h.relay.onPublish.clear();
            await h.repost();
            h.relay.acceptsEvents = false;
          };
        await h.repo.unrepostVideo(_coord);
        h.relay.acceptsEvents = true;
        expect(h.liveReposts, hasLength(2));

        await h.repo.unrepostVideo(_coord);
        await h.settled(() => h.liveReposts.isEmpty);

        expect(h.liveReposts, isEmpty);
      });

      test('deletes the older reposts of the video too', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.store.addAll([held, await h.repostEvent(secondsAgo: 7200)]);

        await h.repo.unrepostVideo(_coord);
        await h.settled(() => h.liveReposts.isEmpty);

        expect(h.liveReposts, isEmpty);
        expect(h.queued, isEmpty);
      });

      test('keeps a repost another device makes while it looks for older '
          'ones', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        final older = await h.repostEvent(secondsAgo: 7200);
        final elsewhere = await h.repostEvent(secondsAgo: -5);
        h
          ..hold(held)
          ..relay.store.addAll([held, older, elsewhere]);

        await h.repo.unrepostVideo(_coord);
        await h.settled(() => h.liveReposts.length == 1);

        expect(h.liveReposts, equals([elsewhere.id]));
      });

      test('leaves the older reposts alone when the video is reposted '
          'meanwhile', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        final older = await h.repostEvent(secondsAgo: 7200);
        h
          ..hold(held)
          ..relay.store.addAll([held, older])
          ..relay.replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        await h.repo.unrepostVideo(_coord);
        await read;
        final repost = expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );
        await pumpEventQueue();

        h.relay.release();
        await repost;
        await pumpEventQueue();

        expect(h.liveReposts, equals([older.id]));
        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));
      });

      test('drops an older repost that the relay delivers while it is looked '
          'up', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        final older = await h.repostEvent(secondsAgo: 7200);
        h
          ..hold(held)
          ..relay.store.addAll([held, older]);
        await h.repo.initialize();
        h.relay.replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        await h.repo.unrepostVideo(_coord);
        await read;
        await h.relay.pushLive(older);
        await h.settled(() => h.repo.isRepostedSync(_coord));
        expect(h.repo.isRepostedSync(_coord), isTrue);

        h.relay.release();
        await h.settled(() => h.liveReposts.isEmpty);

        expect(h.liveReposts, isEmpty);
        expect(h.repo.isRepostedSync(_coord), isFalse);
        expect(h.storage.records, isEmpty);
      });

      test('queues the unrepost once when the relay refuses to delete the '
          'older reposts', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.store.addAll([
            held,
            await h.repostEvent(secondsAgo: 7200),
            await h.repostEvent(secondsAgo: 9000),
          ])
          ..relay.onPublish[EventKind.eventDeletion] = (event) {
            h.relay.acceptsEvents = event.tags.first[1] == held.id;
          };

        await h.repo.unrepostVideo(_coord);
        await h.settled(() => h.queued.length > 1);

        expect(h.queued, equals(['unrepost:$_coord']));
      });

      test('shows the older repost when the relay refuses to delete it and '
          'there is no queue', () async {
        final h = await _harness(withQueue: false);
        final held = await h.repostEvent();
        final older = await h.repostEvent(secondsAgo: 7200);
        h
          ..hold(held)
          ..relay.store.addAll([held, older])
          ..relay.onPublish[EventKind.eventDeletion] = (event) {
            h.relay.acceptsEvents = event.tags.first[1] == held.id;
          };

        await h.repo.unrepostVideo(_coord);
        expect(h.repo.isRepostedSync(_coord), isFalse);
        await h.settled(() => h.repo.isRepostedSync(_coord));

        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));
        expect(h.liveReposts, equals([older.id]));
      });

      for (final withQueue in [true, false]) {
        test('leaves the new repost alone when the video is reposted before '
            'the deletion fails ${withQueue ? 'with' : 'without'} a '
            'queue', () async {
          final h = await _harness(withQueue: withQueue);
          final held = await h.repostEvent();
          h
            ..hold(held)
            ..relay.store.add(held);
          late final String again;
          h.relay.onPublish[EventKind.eventDeletion] = (_) async {
            again = await h.repost();
            h.relay.acceptsEvents = false;
          };

          await h.repo.unrepostVideo(_coord);

          expect(h.queued, isEmpty);
          expect(h.storage.records[_coord]?.repostEventId, equals(again));
        });
      }
    });

    group('executeUnrepostAction', () {
      group('keeps a repost made again while the first tap was still '
          'publishing', () {
        // Taps, takes back and taps again while [first] publishes, by default
        // the first tap, and returns when the take-back was made.
        Future<DateTime> tapAgain(
          _Harness h, {
          Future<String> Function()? first,
          Future<void> Function(Event event)? onPublished,
        }) async {
          late final DateTime takenBackAt;
          h.relay.onPublish[EventKind.genericRepost] = (event) async {
            await h.repo.unrepostVideo(_coord);
            takenBackAt = DateTime.now();
            await pumpEventQueue();
            await h.repost();
            await onPublished?.call(event);
          };
          await (first ?? h.repost)();
          return takenBackAt;
        }

        test('and the take-back is replayed', () async {
          final h = await _harness();
          final takenBackAt = await tapAgain(h);

          await h.replayUnrepost(takenBackAt: takenBackAt);

          expect(h.liveReposts, hasLength(1));
          expect(h.repo.isRepostedSync(_coord), isTrue);
        });

        test('or its replay was', () async {
          final h = await _harness();
          h.holdUnpublished(age: const Duration(minutes: 1));
          final takenBackAt = await tapAgain(h, first: h.replayRepost);

          await h.replayUnrepost(takenBackAt: takenBackAt);

          expect(h.liveReposts, hasLength(1));
          expect(h.repo.isRepostedSync(_coord), isTrue);
        });

        test('and the live subscription delivers it first', () async {
          final h = await _harness();
          await h.repo.initialize();
          final takenBackAt = await tapAgain(
            h,
            onPublished: h.relay.pushLive,
          );

          await h.replayUnrepost(takenBackAt: takenBackAt);

          expect(h.liveReposts, hasLength(1));
          expect(h.repo.isRepostedSync(_coord), isTrue);
        });

        test('and a sync finds it first', () async {
          final h = await _harness();
          final takenBackAt = await tapAgain(
            h,
            onPublished: (event) async {
              h.relay.store.add(event);
              await h.repo.syncUserReposts();
            },
          );

          await h.replayUnrepost(takenBackAt: takenBackAt);

          expect(h.liveReposts, isNotEmpty);
          expect(h.repo.isRepostedSync(_coord), isTrue);
        });
      });

      test('deletes the old repost and leaves the new one to its replay when a '
          'sync finds the old one first', () async {
        final h = await _harness();
        final older = await h.repostEvent();
        h
          ..relay.store.add(older)
          ..holdUnpublished(age: const Duration(seconds: 10));
        await h.repo.syncUserReposts();
        expect(h.storage.records[_coord]?.repostEventId, equals(older.id));

        await h.replayUnrepost(takenBackAt: _ago(20));
        await h.replayRepost(requestedAt: _ago(10));

        expect(h.deletedIds, equals([older.id]));
        expect(h.liveReposts, hasLength(1));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('waits for a tap that is still publishing the repost', () async {
        final h = await _harness();
        h.relay.onPublish[EventKind.genericRepost] = (_) => expectLater(
          h.replayUnrepost(),
          throwsA(isA<UnrepostUnansweredException>()),
        );

        final id = await h.repost();

        expect(h.liveReposts, equals([id]));
      });

      test('deletes a repost only once although the relay still serves '
          'it', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.hidesDeleted = false
          ..relay.store.add(held)
          ..relay.replies[_Read.deletions] = _Reply.closed;

        await h.replayUnrepost(takenBackAt: _queueNow);

        expect(h.deletedIds, equals([held.id]));
      });

      test('keeps a repost made while it is deleting the old one', () async {
        final h = await _harness();
        h.relay.store.add(await h.repostEvent());
        late final String again;
        h.relay.onPublish[EventKind.eventDeletion] = (_) async {
          h.relay.onPublish.clear();
          again = await h.repost();
        };

        await h.replayUnrepost(takenBackAt: _ago(60));

        expect(h.liveReposts, equals([again]));
        expect(h.storage.records[_coord]?.repostEventId, equals(again));
      });

      test('still counts a repost as live after its deletion failed without a '
          'queue', () async {
        final h = await _harness(withQueue: false);
        final newest = await h.repostEvent();
        h
          ..hold(newest)
          ..relay.store.addAll([
            newest,
            await h.repostEvent(secondsAgo: 7200),
          ])
          ..relay.acceptsEvents = false;
        await expectLater(
          h.repo.unrepostVideo(_coord),
          throwsA(isA<UnrepostFailedException>()),
        );

        final result = await h.repo.syncUserReposts();

        expect(result.addressableIdToRepostId, equals({_coord: newest.id}));
      });

      test('lets a new tap adopt the repost it could not delete', () async {
        final h = await _harness();
        final live = await h.repostEvent();
        h.relay
          ..store.add(live)
          ..acceptsEvents = false;
        await expectLater(
          h.replayUnrepost(takenBackAt: _ago(60)),
          throwsA(isA<UnrepostFailedException>()),
        );
        h.relay.acceptsEvents = true;

        await expectLater(
          h.repost(),
          throwsA(isA<AlreadyRepostedException>()),
        );

        expect(h.liveReposts, equals([live.id]));
      });

      test('sends one deletion for the queued event even when a relay '
          'still serves it', () async {
        final h = await _harness();
        final old = await h.repostEvent();
        h.relay
          ..store.add(old)
          ..hidesDeleted = false
          ..replies[_Read.deletions] = _Reply.closed;

        await h.repo.executeUnrepostAction(
          _coord,
          takenBackAt: _queueNow,
          repostEventId: old.id,
        );

        expect(h.deletedIds, equals([old.id]));
        expect(h.liveReposts, isEmpty);
      });

      test('deletes the queued event that came back from a device whose '
          'clock runs ahead', () async {
        final h = await _harness();
        final ahead = await h.repostEvent(secondsAgo: -120);
        h.relay.store.add(ahead);
        h.hold(ahead);

        await h.repo.executeUnrepostAction(
          _coord,
          takenBackAt: _queueNow,
          repostEventId: ahead.id,
        );

        expect(h.liveReposts, isEmpty);
        expect(h.storage.records, isEmpty);
      });

      test('deletes the live repost whose record the offline unrepost already '
          'removed', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..relay.store.add(repost)
          ..online = false;
        await h.repo.unrepostVideo(_coord);
        h.online = true;

        await h.repo.executeUnrepostAction(_coord);

        expect(h.liveReposts, isEmpty);
      });

      test('deletes the repost whose row is still in storage', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h
          ..hold(repost)
          ..relay.store.add(repost);

        await h.repo.executeUnrepostAction(_coord);

        expect(h.liveReposts, isEmpty);
        expect(h.storage.records, isEmpty);
      });

      for (final isConclusive in [true, false]) {
        test('deletes every repost it finds although the read '
            '${isConclusive ? 'finished' : 'did not finish'}', () async {
          final h = await _harness();
          h.relay.store.addAll([
            await h.repostEvent(),
            await h.repostEvent(secondsAgo: 7200),
          ]);
          if (!isConclusive) {
            h.relay.replies
              ..[_Read.targetedReposts] = _Reply.partial
              ..[_Read.deletions] = _Reply.closed;
          }

          await h.replayUnrepost(takenBackAt: _queueNow);

          expect(h.liveReposts, isEmpty);
        });
      }

      test('deletes the repost this device holds although the relay refuses '
          'to say whether there are others', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.store.add(held)
          ..relay.replies[_Read.targetedReposts] = _Reply.closed;

        await h.replayUnrepost(takenBackAt: _queueNow);

        expect(h.liveReposts, isEmpty);
        expect(h.storage.records, isEmpty);
      });

      test('keeps the repost gone when the relay delivers it once '
          'more', () async {
        final h = await _harness();
        final repost = await h.repostEvent();
        h.relay.store.add(repost);
        await h.repo.initialize();
        await h.replayUnrepost(takenBackAt: _queueNow);
        expect(h.liveReposts, isEmpty);

        await h.relay.pushLive(repost);
        await pumpEventQueue();

        expect(h.repo.isRepostedSync(_coord), isFalse);
      });

      test('leaves the repost made after the take-back alone', () async {
        final h = await _harness();
        final old = await h.repostEvent();
        h
          ..hold(old)
          ..relay.store.add(old)
          ..online = false;
        await h.repo.unrepostVideo(_coord);
        final takenBackAt = _queueNow;
        h.online = true;
        final again = await h.repost();

        await h.replayUnrepost(takenBackAt: takenBackAt);

        expect(h.liveReposts, equals([again]));
        expect(h.storage.records[_coord]?.repostEventId, equals(again));
      });

      test('deletes the repost that was taken back although its event is '
          'dated later', () async {
        final h = await _harness();
        final fromFastClock = await h.repostEvent(secondsAgo: -120);
        h
          ..hold(fromFastClock)
          ..relay.store.add(fromFastClock)
          ..online = false;
        await h.repo.unrepostVideo(_coord);

        await h.replayUnrepost(takenBackAt: _queueNow);

        expect(h.liveReposts, isEmpty);
      });

      test('leaves the queued repost made after the take-back alone', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();

        await h.replayUnrepost(takenBackAt: _ago(60));

        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('leaves a repost alone that is made while it asks the '
          'relay', () async {
        final h = await _harness();
        h.relay.replies[_Read.targetedReposts] = _Reply.held;
        final read = h.relay.nextRead(_Read.targetedReposts);
        final replay = h.replayUnrepost(takenBackAt: _queueNow);
        await read;
        h.relay.replies.clear();
        final again = await h.repost();

        h.relay.release();
        await replay;

        expect(h.liveReposts, equals([again]));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('leaves a repost alone that an older queued repost '
          'published', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        h.online = true;
        final id = await h.replayRepost(requestedAt: _ago(60));

        await h.replayUnrepost(takenBackAt: _ago(30));

        expect(h.liveReposts, equals([id]));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('leaves a repost another device made after the take-back '
          'alone', () async {
        final h = await _harness();
        final elsewhere = await h.repostEvent(secondsAgo: 5);
        h.relay.store.add(elsewhere);
        await h.replayRepost(requestedAt: _ago(60));

        await h.replayUnrepost(takenBackAt: _ago(30));

        expect(h.liveReposts, equals([elsewhere.id]));
        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      for (final meanwhile in [
        'nothing else',
        'an echo during the publish',
        'an echo after it',
        'a sync',
      ]) {
        test('deletes a repost taken back before its replay published it, '
            'after a restart and $meanwhile', () async {
          final h = await _harness();
          await h.repo.initialize();
          if (meanwhile == 'an echo during the publish') {
            h.relay.onPublish[EventKind.genericRepost] = (event) async {
              await h.relay.pushLive(event);
              await pumpEventQueue();
            };
          }
          final id = await h.replayRepost(requestedAt: _ago(60));
          expect(h.liveReposts, equals([id]));
          if (meanwhile == 'an echo after it') {
            await h.relay.pushLive(h.relay.published.single);
          }
          if (meanwhile == 'a sync') await h.repo.syncUserReposts();

          await h.replayUnrepost(takenBackAt: _ago(30));

          expect(h.liveReposts, isEmpty);
          expect(h.repo.isRepostedSync(_coord), isFalse);
        });
      }

      test('publishes nothing when the relay holds no repost', () async {
        final h = await _harness();

        await h.repo.executeUnrepostAction(_coord);

        expect(h.relay.reads, contains(_Read.targetedReposts));
        expect(h.relay.published, isEmpty);
      });

      group('throws $UnrepostUnansweredException when the relay refuses to say '
          'whether a repost is live', () {
        test('and the device holds none', () async {
          final h = await _harness();
          h.relay.replies[_Read.targetedReposts] = _Reply.closed;

          await expectLater(
            h.replayUnrepost(),
            throwsA(isA<UnrepostUnansweredException>()),
          );
        });

        test('and the device holds one that was never published', () async {
          final h = await _harness();
          h.holdUnpublished(age: const Duration(minutes: 2));
          h.relay.replies[_Read.targetedReposts] = _Reply.closed;

          await expectLater(
            h.replayUnrepost(takenBackAt: _ago(60)),
            throwsA(isA<UnrepostUnansweredException>()),
          );
        });

        test('and the device holds one made after the take-back', () async {
          final h = await _harness();
          final again = await h.repostEvent(secondsAgo: 30);
          h.hold(again);
          h.relay.replies[_Read.targetedReposts] = _Reply.closed;

          await expectLater(
            h.replayUnrepost(takenBackAt: _ago(60)),
            throwsA(isA<UnrepostUnansweredException>()),
          );
          expect(h.storage.records[_coord]?.repostEventId, equals(again.id));
        });
      });
    });

    group('clearCache', () {
      test('forgets that a repost was taken back', () async {
        final h = await _harness();
        h.online = false;
        await h.repost();
        await h.repo.unrepostVideo(_coord);
        h.online = true;

        await h.repo.clearCache();
        final id = await h.replayRepost();

        expect(h.liveReposts, equals([id]));
      });

      test('forgets which reposts were deleted', () async {
        final h = await _harness();
        final held = await h.repostEvent();
        h
          ..hold(held)
          ..relay.store.add(held);
        await h.repo.unrepostVideo(_coord);
        h.relay.store.removeWhere((e) => e.kind == EventKind.eventDeletion);

        await h.repo.clearCache();
        await h.repo.syncUserReposts();

        expect(h.repo.isRepostedSync(_coord), isTrue);
      });

      test('forgets how often a queued repost was checked', () async {
        final h = await _harness();
        h.relay.replies[_Read.targetedReposts] = _Reply.closed;
        final isUnanswered = throwsA(isA<RepostUnansweredException>());
        await expectLater(h.replayRepost(), isUnanswered);

        await h.repo.clearCache();

        await expectLater(h.replayRepost(), isUnanswered);
      });
    });
  });
}
