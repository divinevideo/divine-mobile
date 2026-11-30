// MPL-2.0
import 'dart:async';
import 'dart:convert';

import 'package:bip340/bip340.dart' as schnorr;
import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:fake_async/fake_async.dart';
import 'package:test/test.dart';

final String _own = schnorr.getPublicKey('01'.padLeft(64, '0'));
final String _other = schnorr.getPublicKey('02'.padLeft(64, '0'));
final String _third = schnorr.getPublicKey('03'.padLeft(64, '0'));
const _now = 200000;
const _maxWait = Duration(days: 7);

class _Relay implements RelayGateway {
  final events = StreamController<Map<String, dynamic>>.broadcast();
  int subscriptions = 0;

  @override
  Stream<Map<String, dynamic>> subscribe(Map<String, dynamic> filter) {
    subscriptions++;
    return events.stream;
  }

  @override
  Future<void> publish(Map<String, dynamic> event) async {}
}

class _PendingPublishRelay extends _Relay {
  final publication = Completer<void>();
  @override
  Future<void> publish(Map<String, dynamic> event) => publication.future;
}

class _HistoryRelay extends _Relay implements RelayHistoryStatus {
  final history = Completer<void>();

  @override
  Future<void> get historyReady => history.future;

  @override
  bool get historyLimited => false;
}

class _Cipher implements StreamCipher {
  @override
  String open(String ciphertext, String streamId) =>
      throw UnsupportedError('No legacy envelopes');

  @override
  String seal(String plaintext, String streamId) =>
      throw UnsupportedError('No legacy envelopes');
}

class _LegacyCipher implements StreamCipher {
  @override
  String open(String ciphertext, String streamId) => ciphertext;
  @override
  String seal(String plaintext, String streamId) => plaintext;
}

class _Store extends InMemoryConcordStore {
  _Store() : super(_own);
  int reads = 0;
  bool failRead = false;
  String? failReadKey;
  bool failWrite = false;
  int failedWrites = 0;
  Completer<void>? reading;
  Completer<void>? resumeRead;
  Completer<void>? writing;
  Completer<void>? resumeWrite;

  @override
  Future<String?> get(String key) async {
    reads++;
    if (failRead || key == failReadKey) {
      throw StateError('storage unavailable');
    }
    if (resumeRead != null) {
      if (!reading!.isCompleted) reading!.complete();
      await resumeRead!.future;
    }
    return super.get(key);
  }

  @override
  Future<void> put(String key, String value) async {
    if (failWrite) {
      failedWrites++;
      throw StateError('write unavailable');
    }
    if (resumeWrite != null) {
      if (!writing!.isCompleted) writing!.complete();
      await resumeWrite!.future;
    }
    return super.put(key, value);
  }
}

class _Room {
  _Room(
    this.channelId, {
    int historyLimit = 200,
    _Store? store,
    _Relay? relay,
  }) : store = store ?? _Store(),
       relay = relay ?? _Relay() {
    transport = SealedChatTransport(
      relay: this.relay,
      signer: (event) async {
        final id = computeEventId(
          pubkey: _own,
          createdAt: event['created_at'] as int,
          kind: event['kind'] as int,
          tags: (event['tags'] as List).cast<List<String>>(),
          content: event['content'] as String,
        );
        return {
          ...event,
          'pubkey': _own,
          'id': id,
          'sig': schnorr.sign('01'.padLeft(64, '0'), id, '00' * 32),
        };
      },
    );
    repository = ConcordRepository(
      relay: this.relay,
      store: this.store,
      cipher: _Cipher(),
      sealedTransport: transport,
      historyLimit: historyLimit,
    );
    key = publicChannelKey('34' * 32, channelId, 0);
    addTearDown(this.relay.events.close);
  }

  final String channelId;
  final _Store store;
  final _Relay relay;
  late final ConcordRepository repository;
  late final SealedChatTransport transport;
  late final GroupKey key;

  RoomActivityChannel get source => RoomActivityChannel(
    channelId: channelId,
    repository: repository,
    store: store,
    streamSeedHex: key.seedHex,
    streamPubkey: key.pubkey,
  );

  Future<void> seed(
    List<ChatMessage> messages, {
    Set<String> pending = const {},
  }) => store.writeBatch({
    'index': messages.map((m) => m.id).join(','),
    for (final message in messages) ...{
      'msg:${message.id}': message.body,
      'meta:${message.id}':
          '$channelId|${message.author}|${message.createdAt}|'
          '${message.expiresAt ?? ''}',
      if (!pending.contains(message.id)) 'sent:${message.id}': '1',
    },
  });

  ChatMessage message(
    String id, {
    String? author,
    int createdAt = _now,
    int? expiresAt,
  }) => ChatMessage(
    id: id * 64,
    channelId: channelId,
    author: author ?? _other,
    body: 'Message $id',
    createdAt: createdAt,
    expiresAt: expiresAt,
  );

  Future<void> ingest({
    required int kind,
    String body = 'Delivered',
    String? target,
    int createdAt = _now,
    int? expiresAt,
  }) async {
    await repository.ingestSealedWrap(
      await prepare(
        kind: kind,
        body: body,
        target: target,
        createdAt: createdAt,
        expiresAt: expiresAt,
      ),
    );
    await pumpEventQueue();
  }

  Future<Map<String, dynamic>> prepare({
    required int kind,
    String body = 'Delivered',
    String? target,
    int createdAt = _now,
    int? expiresAt,
  }) async {
    final tags = [
      ['channel', channelId],
      ['epoch', '0'],
      if (target != null) ['e', target],
      if (expiresAt != null) ['expiration', '$expiresAt'],
    ];
    final rumor = <String, dynamic>{
      'pubkey': _own,
      'created_at': createdAt,
      'kind': kind,
      'tags': tags,
      'content': body,
      'id': computeEventId(
        pubkey: _own,
        createdAt: createdAt,
        kind: kind,
        tags: tags,
        content: body,
      ),
    };
    return transport.prepareRumor(
      rumor: rumor,
      streamSeedHex: key.seedHex,
      streamPubkey: key.pubkey,
    );
  }
}

RoomActivityRepository _activity(List<_Room> rooms, {int Function()? now}) {
  final activity = RoomActivityRepository(
    ownPubkey: _own,
    channels: rooms.map((room) => room.source).toList(),
    now: now ?? () => _now,
  );
  addTearDown(activity.close);
  return activity;
}

/// Reads [key] from [store] inside a fakeAsync zone.
String? _readNow(FakeAsync async, AccountScopedStore store, String key) {
  String? value;
  unawaited(store.get(key).then((stored) => value = stored));
  async.flushMicrotasks();
  return value;
}

void main() {
  group('idle room scheduling', () {
    test('resume isolates a failed expiry and refreshes other rooms', () async {
      var now = _now;
      final bad = _Room('12' * 32);
      final good = _Room('34' * 32, historyLimit: 1);
      await bad.seed([bad.message('a', expiresAt: _now + 3)]);
      final activity = _activity([bad, good], now: () => now);
      await activity.start();
      await activity.setForeground(foreground: false);
      await good.ingest(kind: 9);
      bad.store.failWrite = true;
      now += 4;
      await expectLater(activity.setForeground(foreground: true), completes);
      expect(activity.summaries[bad.channelId]!.loadFailed, isTrue);
      expect(activity.summaries[good.channelId]!.historyLimited, isTrue);
    });

    test('resume refreshes other rooms while one purge is held', () async {
      var now = _now;
      final stalled = _Room('12' * 32);
      final good = _Room('34' * 32, historyLimit: 1);
      await stalled.seed([stalled.message('a', expiresAt: _now + 3)]);
      final activity = _activity([stalled, good], now: () => now);
      await activity.start();
      await activity.setForeground(foreground: false);
      await good.ingest(kind: 9);
      expect(activity.summaries[good.channelId]!.historyLimited, isFalse);
      final release = Completer<void>();
      stalled.store
        ..writing = Completer<void>()
        ..resumeWrite = release;
      addTearDown(() {
        if (!release.isCompleted) release.complete();
      });
      now += 4;
      final resuming = activity.setForeground(foreground: true);
      await stalled.store.writing!.future;
      await pumpEventQueue();
      expect(activity.summaries[good.channelId]!.historyLimited, isTrue);
      release.complete();
      await resuming;
      expect(activity.summaries[stalled.channelId]!.loadFailed, isFalse);
    });

    test('a failed resume purge reaches the room listeners', () async {
      var now = _now;
      final room = _Room('12' * 32);
      await room.seed([room.message('a', expiresAt: _now + 3)]);
      final activity = _activity([room], now: () => now);
      await activity.start();
      final errors = <Object>[];
      final listening = room.repository.changes.listen(
        (_) {},
        onError: errors.add,
      );
      addTearDown(listening.cancel);
      await activity.setForeground(foreground: false);
      room.store.failWrite = true;
      now += 4;
      await activity.setForeground(foreground: true);
      // Broadcast listeners receive the error after the resume completes.
      await pumpEventQueue();
      expect(errors, [isA<StateError>()]);
    });

    test(
      'resume exposes a failed history refresh as a retryable room',
      () async {
        final room = _Room('12' * 32);
        final activity = _activity([room]);
        await activity.start();
        expect(activity.summaries[room.channelId]!.loadFailed, isFalse);
        await activity.setForeground(foreground: false);
        room.store.failReadKey = 'sealed:index';
        await expectLater(activity.setForeground(foreground: true), completes);
        expect(activity.summaries[room.channelId]!.loadFailed, isTrue);
        room.store.failReadKey = null;
        await activity.ensureStarted(room.channelId);
        expect(activity.summaries[room.channelId]!.loadFailed, isFalse);
      },
    );

    test(
      'background delivery reconciles retained-history limits on resume',
      () async {
        final room = _Room('12' * 32, historyLimit: 1);
        final activity = _activity([room]);
        await activity.start();
        expect(activity.summaries[room.channelId]!.historyLimited, isFalse);
        await activity.setForeground(foreground: false);
        await room.ingest(kind: 9);
        expect(await room.store.get('sealed:index'), isNotEmpty);
        expect(activity.summaries[room.channelId]!.historyLimited, isFalse);
        await activity.setForeground(foreground: true);
        expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
        expect(activity.summaries[room.channelId]!.historyLimited, isTrue);
      },
    );

    test(
      'legacy expiry does not wait for publish or recreate a late receipt',
      () {
        fakeAsync((async) {
          final relay = _PendingPublishRelay();
          final room = _Room('12' * 32, relay: relay);
          final repository = ConcordRepository(
            relay: relay,
            store: room.store,
            cipher: _LegacyCipher(),
            sealedTransport: room.transport,
          );
          unawaited(
            repository.startChannel(
              channelId: room.channelId,
              epoch: 0,
              streamSeedHex: room.key.seedHex,
              streamPubkey: room.key.pubkey,
              now: () => _now + async.elapsed.inSeconds,
            ),
          );
          async.flushMicrotasks();
          var published = false;
          unawaited(
            repository
                .send(
                  communityId: 'community',
                  channelId: room.channelId,
                  author: _own,
                  body: 'expires',
                  createdAt: _now,
                  expiresAt: _now + 5,
                )
                .then((_) => published = true),
          );
          async.flushMicrotasks();
          final id = repository.timeline(now: _now).messages.single.id;
          expect(repository.pendingIds, [id]);
          expect(published, isFalse);
          async.elapse(const Duration(seconds: 6));
          expect(repository.pendingIds, isEmpty);
          final rows = <String, String?>{};
          for (final key in ['msg', 'meta', 'outgoing', 'sent']) {
            unawaited(
              room.store.get('$key:$id').then((value) => rows[key] = value),
            );
          }
          async.flushMicrotasks();
          expect(rows, hasLength(4));
          expect(rows.values, everyElement(isNull));
          relay.publication.complete();
          async.flushMicrotasks();
          expect(published, isTrue);
          String? sent;
          unawaited(room.store.get('sent:$id').then((value) => sent = value));
          async.flushMicrotasks();
          expect(sent, isNull);
          unawaited(repository.close());
          async.flushMicrotasks();
        });
      },
    );

    test('legacy sends in a running channel arm an expiry deadline', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final repository = ConcordRepository(
          relay: room.relay,
          store: room.store,
          cipher: _LegacyCipher(),
          sealedTransport: room.transport,
        );
        unawaited(
          repository.startChannel(
            channelId: room.channelId,
            epoch: 0,
            streamSeedHex: room.key.seedHex,
            streamPubkey: room.key.pubkey,
            now: () => _now + async.elapsed.inSeconds,
          ),
        );
        async.flushMicrotasks();
        unawaited(
          repository.send(
            communityId: 'community',
            channelId: room.channelId,
            author: _own,
            body: 'expires',
            createdAt: _now,
            expiresAt: _now + 5,
          ),
        );
        async.flushMicrotasks();
        final id = repository.timeline(now: _now).messages.single.id;
        String? body;
        unawaited(room.store.get('msg:$id').then((value) => body = value));
        async.flushMicrotasks();
        expect(body, 'expires');
        async.elapse(const Duration(seconds: 6));
        unawaited(room.store.get('msg:$id').then((value) => body = value));
        async.flushMicrotasks();
        expect(body, isNull);
        expect(async.pendingTimers, isEmpty);
        unawaited(repository.close());
        async.flushMicrotasks();
      });
    });

    test('retries a failed expiry when storage recovers in an idle room', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(
          room.seed([
            room.message('a', expiresAt: _now + 5),
            room.message('b', expiresAt: _now + 8),
          ]),
        );
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.unreadCount, 2);
        final errors = <Object>[];
        final listening = room.repository.changes.listen(
          (_) {},
          onError: errors.add,
        );

        room.store.failWrite = true;
        async.elapse(const Duration(seconds: 5));
        expect(activity.summaries[room.channelId]!.loadFailed, isTrue);
        expect(errors, hasLength(1));
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNotNull);

        room.store.failWrite = false;
        async.elapse(const Duration(minutes: 30));
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
        expect(_readNow(async, room.store, 'msg:${'b' * 64}'), isNull);
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
        expect(async.pendingTimers, isEmpty);
        unawaited(listening.cancel());
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    test(
      'backs off storage failures without delaying later display expiry',
      () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = RoomActivityRepository(
            ownPubkey: _own,
            channels: [room.source],
            now: () => _now + async.elapsed.inSeconds,
          );
          unawaited(
            room.seed([
              room.message('a', expiresAt: _now + 5),
              room.message('b', expiresAt: _now + 7),
            ]),
          );
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 2);
          final errors = <Object>[];
          final listening = room.repository.changes.listen(
            (_) {},
            onError: errors.add,
          );

          room.store.failWrite = true;
          async.elapse(const Duration(seconds: 5));
          expect(errors, hasLength(1));
          expect(activity.summaries[room.channelId]!.unreadCount, 1);

          // The second record disappears at its own deadline even though
          // durable cleanup already failed and is waiting to retry.
          async.elapse(const Duration(seconds: 2));
          expect(activity.summaries[room.channelId]!.unreadCount, 0);
          // Failed at 5 and at the 1 s retry; 7 falls inside the next wait.
          expect(room.store.failedWrites, 2);
          expect(_readNow(async, room.store, 'msg:${'b' * 64}'), isNotNull);
          async.elapse(const Duration(minutes: 5));
          expect(room.store.failedWrites, inInclusiveRange(4, 15));
          expect(errors, hasLength(1));
          expect(async.pendingTimers, hasLength(1));

          final failedWrites = room.store.failedWrites;
          unawaited(activity.setForeground(foreground: false));
          async.flushMicrotasks();
          expect(async.pendingTimers, isEmpty);
          async.elapse(const Duration(minutes: 5));
          expect(room.store.failedWrites, failedWrites);

          // A fresh foreground transition reconciles the due work at once.
          room.store.failWrite = false;
          unawaited(activity.setForeground(foreground: true));
          async.flushMicrotasks();
          expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
          expect(_readNow(async, room.store, 'msg:${'b' * 64}'), isNull);
          expect(async.pendingTimers, isEmpty);
          unawaited(listening.cancel());
          unawaited(activity.close());
          async.flushMicrotasks();
        });
      },
    );

    test('cleanup lands within a minute of storage recovering', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(room.seed([room.message('a', expiresAt: _now + 5)]));
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();

        room.store.failWrite = true;
        async.elapse(const Duration(minutes: 30));
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNotNull);
        room.store.failWrite = false;
        async.elapse(const Duration(minutes: 1));
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    test('closing a room cancels its pending expiry retry', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(room.seed([room.message('a', expiresAt: _now + 5)]));
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();

        room.store.failWrite = true;
        async.elapse(const Duration(seconds: 5));
        expect(room.store.failedWrites, 1);
        expect(async.pendingTimers, hasLength(1));
        unawaited(activity.close());
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
        async.elapse(const Duration(minutes: 5));
        expect(room.store.failedWrites, 1);
      });
    });

    test('background cancels deadlines and resume reconciles expiration', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(room.seed([room.message('a', expiresAt: _now + 120)]));
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.unreadCount, 1);

        unawaited(activity.setForeground(foreground: false));
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
        final reads = room.store.reads;
        expect(reads, greaterThan(0));
        async.elapse(const Duration(minutes: 5));
        expect(room.store.reads, reads);
        expect(async.pendingTimers, isEmpty);
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNotNull);

        unawaited(activity.setForeground(foreground: true));
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
        expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
        expect(async.pendingTimers, isEmpty);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    test('empty rooms perform no idle storage reads or timer wakeups', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.loading, isFalse);
        final reads = room.store.reads;
        expect(reads, greaterThan(0));

        async.elapse(const Duration(minutes: 5));

        expect(room.store.reads, reads);
        expect(async.pendingTimers, isEmpty);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    test('expiry waits for its deadline without polling storage', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(room.seed([room.message('a', expiresAt: _now + 120)]));
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.unreadCount, 1);
        final reads = room.store.reads;

        async.elapse(const Duration(seconds: 119));
        expect(room.store.reads, reads);
        expect(activity.summaries[room.channelId]!.unreadCount, 1);
        async
          ..elapse(const Duration(seconds: 1))
          ..flushMicrotasks();
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
        expect(async.pendingTimers, isEmpty);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    group('deadlines', () {
      RoomActivityRepository activityAt(FakeAsync async, _Room room) =>
          RoomActivityRepository(
            ownPubkey: _own,
            channels: [room.source],
            now: () => _now + async.elapsed.inSeconds,
          );

      void settle(FakeAsync async, RoomActivityRepository activity) {
        unawaited(activity.close());
        async.flushMicrotasks();
      }

      test('resume before a deadline re-arms it', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(room.seed([room.message('a', expiresAt: _now + 120)]));
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          unawaited(activity.setForeground(foreground: false));
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 60));
          unawaited(activity.setForeground(foreground: true));
          async
            ..flushMicrotasks()
            ..elapse(const Duration(seconds: 59));
          expect(activity.summaries[room.channelId]!.unreadCount, 1);
          async
            ..elapse(const Duration(seconds: 1))
            ..flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 0);
          expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
          settle(async, activity);
        });
      });

      test('a room started in the background waits for resume to expire', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(room.seed([room.message('a', expiresAt: _now + 120)]));
          unawaited(activity.setForeground(foreground: false));
          async.flushMicrotasks();
          expect(activity.foreground, isFalse);
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 1);
          expect(async.pendingTimers, isEmpty);
          async.elapse(const Duration(minutes: 5));
          expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNotNull);
          unawaited(activity.setForeground(foreground: true));
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 0);
          expect(_readNow(async, room.store, 'msg:${'a' * 64}'), isNull);
          settle(async, activity);
        });
      });

      test('a sealed expiry fires at its deadline', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(activity.start());
          async.flushMicrotasks();
          unawaited(
            room
                .prepare(kind: 9, expiresAt: _now + 60)
                .then(room.repository.ingestSealedWrap),
          );
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
          async.elapse(const Duration(seconds: 59));
          expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
          async
            ..elapse(const Duration(seconds: 1))
            ..flushMicrotasks();
          expect(activity.summaries[room.channelId]!.recentMessageCount, 0);
          expect(
            jsonDecode(_readNow(async, room.store, 'sealed:index')!),
            isEmpty,
          );
          settle(async, activity);
        });
      });

      test('the earliest of several expiries fires first', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(
            room.seed([
              room.message('a', expiresAt: _now + 60),
              room.message('b', expiresAt: _now + 120),
            ]),
          );
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 2);
          async
            ..elapse(const Duration(seconds: 60))
            ..flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 1);
          async
            ..elapse(const Duration(seconds: 60))
            ..flushMicrotasks();
          expect(activity.summaries[room.channelId]!.unreadCount, 0);
          settle(async, activity);
        });
      });

      test('a future-dated message turns current at the skew boundary', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(room.seed([room.message('a', createdAt: _now + 1000)]));
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.latestMessage, isNull);
          async.elapse(const Duration(seconds: 99));
          expect(activity.summaries[room.channelId]!.latestMessage, isNull);
          async.elapse(const Duration(seconds: 1));
          final summary = activity.summaries[room.channelId]!;
          expect(summary.latestMessage?.id, 'a' * 64);
          expect(summary.recentMessageCount, 1);
          settle(async, activity);
        });
      });

      test('the earliest recency boundary ages its message out first', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = activityAt(async, room);
          unawaited(
            room.seed([
              room.message('a', createdAt: _now - 60),
              room.message('b', createdAt: _now - 30),
            ]),
          );
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.recentMessageCount, 2);
          async.elapse(const Duration(hours: 24) - const Duration(seconds: 60));
          expect(activity.summaries[room.channelId]!.recentMessageCount, 2);
          async.elapse(const Duration(seconds: 1));
          expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
          async.elapse(const Duration(seconds: 30));
          expect(activity.summaries[room.channelId]!.recentMessageCount, 0);
          settle(async, activity);
        });
      });

      test('the room with the earliest boundary refreshes first', () {
        fakeAsync((async) {
          final first = _Room('12' * 32);
          final second = _Room('13' * 32);
          final activity = RoomActivityRepository(
            ownPubkey: _own,
            channels: [first.source, second.source],
            now: () => _now + async.elapsed.inSeconds,
          );
          unawaited(first.seed([first.message('a', createdAt: _now - 60)]));
          unawaited(second.seed([second.message('b', createdAt: _now - 30)]));
          async.flushMicrotasks();
          unawaited(activity.start());
          async
            ..flushMicrotasks()
            ..elapse(const Duration(hours: 24) - const Duration(seconds: 59));
          expect(activity.summaries[first.channelId]!.recentMessageCount, 0);
          expect(activity.summaries[second.channelId]!.recentMessageCount, 1);
          async.elapse(const Duration(seconds: 30));
          expect(activity.summaries[second.channelId]!.recentMessageCount, 0);
          settle(async, activity);
        });
      });
    });

    test('a stored record with a malformed expiry still loads', () async {
      final room = _Room('12' * 32);
      final wrap = await room.prepare(kind: 9);
      await room.store.writeBatch({
        'sealed:index': jsonEncode(['record']),
        'sealed:record': jsonEncode({
          'wrap': wrap,
          'pending': false,
          'expiresAt': 'soon',
        }),
      });
      final activity = _activity([room]);
      await activity.start();
      expect(activity.summaries[room.channelId]!.loadFailed, isFalse);
      expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
    });

    test('a message from another channel arms no activity wakeup', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        final id = 'a' * 64;
        unawaited(
          room.store.writeBatch({
            'index': id,
            'msg:$id': 'Elsewhere',
            'meta:$id': '${'13' * 32}|$_other|${_now - 60}|',
            'sent:$id': '1',
          }),
        );
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.recentMessageCount, 0);
        expect(async.pendingTimers, isEmpty);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    group('distant deadlines', () {
      // Checked before elapsing: a timer that refires at once would hang
      // elapse rather than fail it.
      final waitsInSteps = everyElement(
        isA<FakeTimer>().having(
          (timer) => timer.duration,
          'duration',
          allOf(greaterThan(Duration.zero), lessThanOrEqualTo(_maxWait)),
        ),
      );

      void expectSteadyWait(int expiresAt) {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = RoomActivityRepository(
            ownPubkey: _own,
            channels: [room.source],
            now: () => _now + async.elapsed.inSeconds,
          );
          unawaited(room.seed([room.message('a', expiresAt: expiresAt)]));
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(async.pendingTimers, waitsInSteps);

          async.elapse(_maxWait);
          expect(async.pendingTimers, waitsInSteps);
          expect(activity.summaries[room.channelId]!.unreadCount, 1);
          unawaited(activity.close());
          async.flushMicrotasks();
        });
      }

      test(
        'an expiry weeks away waits in capped steps',
        () => expectSteadyWait(_now + const Duration(days: 30).inSeconds),
      );

      test(
        'an out-of-range expiry still waits instead of firing at once',
        () => expectSteadyWait(10000000000000),
      );

      test('a message dated weeks ahead waits in capped steps', () {
        fakeAsync((async) {
          final room = _Room('12' * 32);
          final activity = RoomActivityRepository(
            ownPubkey: _own,
            channels: [room.source],
            now: () => _now + async.elapsed.inSeconds,
          );
          unawaited(
            room.seed([
              room.message(
                'a',
                createdAt: _now + const Duration(days: 30).inSeconds,
              ),
            ]),
          );
          async.flushMicrotasks();
          unawaited(activity.start());
          async.flushMicrotasks();
          expect(activity.summaries[room.channelId]!.latestMessage, isNull);
          expect(async.pendingTimers, waitsInSteps);

          async.elapse(_maxWait);
          expect(async.pendingTimers, waitsInSteps);
          expect(activity.summaries[room.channelId]!.latestMessage, isNull);
          unawaited(activity.close());
          async.flushMicrotasks();
        });
      });
    });
  });
  group('RoomActivityRepository', () {
    test('rooms stay loading until historical delivery reaches EOSE', () async {
      final relay = _HistoryRelay();
      final room = _Room('12' * 32, relay: relay);
      final activity = _activity([room]);
      final starting = activity.start();
      await pumpEventQueue();
      expect(activity.summaries[room.channelId]!.loading, isTrue);
      relay.history.complete();
      await starting;
      expect(activity.summaries[room.channelId]!.loading, isFalse);
    });

    test('close releases a room still awaiting its history boundary', () async {
      final room = _Room('12' * 32, relay: _HistoryRelay());
      final activity = _activity([room]);
      final starting = activity.start();
      await pumpEventQueue();
      await activity.close();
      await starting;
      expect(room.relay.events.hasListener, isFalse);
    });

    test(
      'EOSE waits for async verified ingestion before clearing loading',
      () async {
        final relay = _HistoryRelay();
        final room = _Room('12' * 32, relay: relay);
        final activity = _activity([room]);
        final starting = activity.start();
        await pumpEventQueue();
        final wrap = await room.prepare(kind: 9);
        room.store
          ..writing = Completer<void>()
          ..resumeWrite = Completer<void>();
        relay.events.add(wrap);
        await room.store.writing!.future;
        relay.history.complete();
        await pumpEventQueue();
        expect(activity.summaries[room.channelId]!.loading, isTrue);
        room.store.resumeWrite!.complete();
        await starting;
        expect(activity.summaries[room.channelId]!.loading, isFalse);
        expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
      },
    );

    test(
      'distinguishes loading from a successfully loaded empty room',
      () async {
        final room = _Room('12' * 32);
        final activity = _activity([room]);
        expect(activity.summaries[room.channelId]!.loading, isTrue);
        await activity.start();
        final summary = activity.summaries[room.channelId]!;
        expect(summary.loading, isFalse);
        expect(summary.loadFailed, isFalse);
        expect(summary.unreadCount, 0);
        expect(summary.recentMessageCount, 0);
        expect(summary.recentAuthors, isEmpty);
        expect(summary.latestMessage, isNull);
        expect(activity.repositoryFor(room.channelId), same(room.repository));
      },
    );

    test(
      'counts unique recent contributors and excludes self from unread',
      () async {
        final room = _Room('12' * 32);
        await room.seed([
          room.message('a', createdAt: _now - 86401),
          room.message('b', createdAt: _now - 86400),
          room.message('c', author: _third, createdAt: _now - 5),
          room.message('d', createdAt: _now - 2),
          room.message('d', createdAt: _now - 2),
          room.message('e', author: _own),
        ]);
        final activity = _activity([room]);
        await activity.start();
        final summary = activity.summaries[room.channelId]!;
        expect(summary.unreadCount, 4);
        expect(summary.recentMessageCount, 4);
        expect(summary.recentAuthors, [_own, _other, _third]);
        expect(summary.latestMessage!.id, 'e' * 64);
      },
    );

    test(
      'a message dated beyond clock drift is neither latest nor recent',
      () async {
        final room = _Room('12' * 32);
        final activity = _activity([room]);
        await activity.start();
        await room.ingest(kind: 9, body: 'Current', createdAt: _now - 60);
        await room.ingest(
          kind: 9,
          body: 'Slightly ahead',
          createdAt: _now + 60,
        );
        await room.ingest(kind: 9, body: 'Next week', createdAt: _now + 604800);
        final summary = activity.summaries[room.channelId]!;
        expect(summary.latestMessage!.effectiveBody, 'Slightly ahead');
        expect(summary.recentMessageCount, 2);
      },
    );

    test(
      'clock drift is tolerated up to exactly fifteen minutes ahead',
      () async {
        final room = _Room('12' * 32);
        final activity = _activity([room]);
        await activity.start();
        await room.ingest(kind: 9, body: 'Current', createdAt: _now - 60);
        await room.ingest(kind: 9, body: 'At the limit', createdAt: _now + 900);
        await room.ingest(
          kind: 9,
          body: 'Past the limit',
          createdAt: _now + 901,
        );
        final summary = activity.summaries[room.channelId]!;
        expect(summary.latestMessage!.effectiveBody, 'At the limit');
        expect(summary.recentMessageCount, 2);
      },
    );

    test(
      'a message dated beyond clock drift still counts as unread',
      () async {
        final room = _Room('12' * 32);
        await room.seed([
          room.message('a', createdAt: _now - 60),
          room.message('b', createdAt: _now + 604800),
        ]);
        final activity = _activity([room]);
        await activity.start();
        final summary = activity.summaries[room.channelId]!;
        expect(summary.latestMessage!.id, 'a' * 64);
        expect(summary.unreadCount, 2);
      },
    );

    test(
      'pending messages never inflate activity or the latest preview',
      () async {
        final room = _Room('12' * 32);
        await room.seed(
          [
            room.message('a', createdAt: _now - 1),
            room.message('b'),
          ],
          pending: {'b' * 64},
        );
        final activity = _activity([room]);
        await activity.start();
        final summary = activity.summaries[room.channelId]!;
        expect(summary.unreadCount, 1);
        expect(summary.recentMessageCount, 1);
        expect(summary.latestMessage!.id, 'a' * 64);
      },
    );

    test(
      'read snapshots persist without swallowing late same-time arrivals',
      () async {
        final room = _Room('12' * 32);
        final first = room.message('a');
        await room.seed([first]);
        final activity = _activity([room]);
        await activity.start();
        await activity.markRead(room.channelId, [first]);
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
        await activity.close();

        final reopened = _Room(room.channelId, store: room.store);
        await reopened.seed([first, reopened.message('b')]);
        final restarted = _activity([reopened]);
        await restarted.start();
        expect(restarted.summaries[room.channelId]!.unreadCount, 1);
        await restarted.markRead(room.channelId, [first]);
        expect(restarted.summaries[room.channelId]!.unreadCount, 1);
      },
    );

    test('room snapshots and writes stay isolated across channels', () async {
      final general = _Room('12' * 32);
      final introductions = _Room('13' * 32);
      final first = general.message('a');
      await general.seed([first]);
      await introductions.seed([introductions.message('b')]);
      final activity = _activity([general, introductions]);
      await activity.start();
      await activity.markRead(general.channelId, [first]);
      expect(activity.summaries[general.channelId]!.unreadCount, 0);
      expect(activity.summaries[introductions.channelId]!.unreadCount, 1);
      expect(() => activity.summaries.clear(), throwsUnsupportedError);
      expect(
        () =>
            activity.summaries[introductions.channelId]!.recentAuthors.clear(),
        throwsUnsupportedError,
      );
    });

    test('folds edits, deletion, expiry and duplicate deliveries', () async {
      var now = _now;
      final room = _Room('12' * 32);
      final activity = _activity([room], now: () => now);
      await activity.start();
      await room.ingest(kind: 9, expiresAt: _now + 5);
      final id = activity.summaries[room.channelId]!.latestMessage!.id;
      await room.ingest(kind: 9, expiresAt: _now + 5);
      expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
      await room.ingest(kind: 3302, target: id, body: 'Edited');
      expect(
        activity.summaries[room.channelId]!.latestMessage!.effectiveBody,
        'Edited',
      );
      await room.ingest(kind: 5, target: id);
      expect(activity.summaries[room.channelId]!.recentMessageCount, 0);
      await room.ingest(kind: 9, body: 'Expiring', expiresAt: _now + 5);
      expect(
        activity.summaries[room.channelId]!.latestMessage!.body,
        'Expiring',
      );
      now += 5;
      await room.repository.purgeExpired(now: now);
      await pumpEventQueue();
      expect(activity.summaries[room.channelId]!.latestMessage, isNull);
    });

    test(
      'history warning includes retained controls that consume the limit',
      () async {
        final room = _Room('12' * 32, historyLimit: 2);
        final activity = _activity([room]);
        await activity.start();
        await room.ingest(kind: 9);
        final id = activity.summaries[room.channelId]!.latestMessage!.id;
        expect(activity.summaries[room.channelId]!.historyLimited, isFalse);
        await room.ingest(kind: 3302, target: id, body: 'Updated');
        expect(activity.summaries[room.channelId]!.historyLimited, isTrue);
        expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
      },
    );

    test(
      'aggregate stays a lower bound after reading only retained messages',
      () async {
        final capped = _Room('12' * 32, historyLimit: 2);
        final other = _Room('13' * 32);
        final activity = RoomActivityRepository(
          ownPubkey: _third,
          channels: [capped.source, other.source],
          now: () => _now,
        );
        addTearDown(activity.close);
        await activity.start();
        for (var index = 0; index < 3; index++) {
          await capped.ingest(kind: 9, body: 'Capped message $index');
          await other.ingest(kind: 9, body: 'Other message $index');
        }

        final retained = capped.repository.timeline(now: _now).messages;
        expect(retained, hasLength(2));
        expect(activity.summaries[capped.channelId]!.unreadCount, 2);
        await activity.markRead(capped.channelId, retained);

        // The evicted third message was never included in a read snapshot.
        expect(activity.summaries[capped.channelId]!.unreadCount, 0);
        expect(activity.summaries[capped.channelId]!.historyLimited, isTrue);
        expect(activity.summaries[other.channelId]!.unreadCount, 3);
        expect(activity.summaries[other.channelId]!.historyLimited, isFalse);
        expect(activity.summaries.values.totalUnread, 3);
        expect(activity.summaries.values.totalUnreadLimited, isTrue);
      },
    );

    test(
      'one storage failure leaves healthy rooms usable and can retry',
      () async {
        final failed = _Room('12' * 32)..store.failRead = true;
        final healthy = _Room('13' * 32);
        await healthy.seed([healthy.message('a')]);
        final activity = _activity([failed, healthy]);
        await activity.start();
        expect(activity.summaries[failed.channelId]!.loadFailed, isTrue);
        expect(activity.summaries[failed.channelId]!.loading, isFalse);
        expect(activity.summaries[healthy.channelId]!.unreadCount, 1);
        await expectLater(
          activity.ensureStarted(failed.channelId),
          throwsStateError,
        );
        failed.store.failRead = false;
        await activity.start();
        expect(activity.summaries[failed.channelId]!.loadFailed, isFalse);
        expect(healthy.relay.subscriptions, 1);
      },
    );

    test('concurrent starts share one subscription per source', () async {
      final room = _Room('12' * 32);
      final activity = _activity([room]);
      await Future.wait([
        activity.start(),
        activity.ensureStarted(room.channelId),
        activity.start(),
      ]);
      expect(room.relay.subscriptions, 1);
    });

    test(
      'relay errors set a retryable state instead of escaping unhandled',
      () async {
        final room = _Room('12' * 32);
        final activity = _activity([room]);
        await activity.start();
        room.relay.events.addError(StateError('connection lost'));
        await pumpEventQueue();
        expect(activity.summaries[room.channelId]!.loadFailed, isTrue);
        await activity.ensureStarted(room.channelId);
        expect(activity.summaries[room.channelId]!.loadFailed, isFalse);
        expect(room.relay.subscriptions, 2);
      },
    );

    test(
      'a relay error during history leaves the room failed and retryable',
      () async {
        final relay = _HistoryRelay();
        final room = _Room('12' * 32, relay: relay);
        final activity = _activity([room]);
        final starting = activity.ensureStarted(room.channelId);
        await pumpEventQueue();
        const error = RelayConnectionException('connection lost');
        relay.events.addError(error);
        await pumpEventQueue();
        relay.history.complete();
        await expectLater(starting, throwsA(same(error)));
        expect(activity.summaries[room.channelId]!.loadFailed, isTrue);
        await activity.ensureStarted(room.channelId);
        expect(activity.summaries[room.channelId]!.loadFailed, isFalse);
      },
    );

    test('a failed background refresh leaves the room failed', () async {
      final room = _Room('12' * 32);
      final activity = _activity([room]);
      await activity.start();
      room.store.failReadKey = 'sealed:index';
      await room.ingest(kind: 9);
      expect(activity.summaries[room.channelId]!.loadFailed, isTrue);
    });

    test('the next recency deadline ages activity without storage reads', () {
      fakeAsync((async) {
        final room = _Room('12' * 32);
        // Not _activity: its tear-down would await a close made in this zone.
        final activity = RoomActivityRepository(
          ownPubkey: _own,
          channels: [room.source],
          now: () => _now + async.elapsed.inSeconds,
        );
        unawaited(room.seed([room.message('a', createdAt: _now - 60)]));
        async.flushMicrotasks();
        unawaited(activity.start());
        async.flushMicrotasks();
        expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
        final reads = room.store.reads;
        expect(reads, greaterThan(0));
        async.elapse(const Duration(hours: 24) - const Duration(seconds: 60));
        expect(activity.summaries[room.channelId]!.recentMessageCount, 1);
        async.elapse(const Duration(seconds: 1));
        expect(activity.summaries[room.channelId]!.recentMessageCount, 0);
        expect(room.store.reads, reads);
        expect(async.pendingTimers, isEmpty);
        unawaited(activity.close());
        async.flushMicrotasks();
      });
    });

    test(
      'serializes concurrent read snapshots without losing persisted IDs',
      () async {
        final room = _Room('12' * 32);
        final first = room.message('a');
        final second = room.message('b');
        await room.seed([first, second]);
        final activity = _activity([room]);
        await activity.start();
        room.store
          ..writing = Completer<void>()
          ..resumeWrite = Completer<void>();
        final markingFirst = activity.markRead(room.channelId, [first]);
        await room.store.writing!.future;
        final markingSecond = activity.markRead(room.channelId, [second]);
        room.store.resumeWrite!.complete();
        await Future.wait([markingFirst, markingSecond]);
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
        await activity.close();
        final reopened = _activity([_Room(room.channelId, store: room.store)]);
        await reopened.start();
        expect(reopened.summaries[room.channelId]!.unreadCount, 0);
      },
    );

    test(
      'failed read-state writes keep messages unread until persisted',
      () async {
        final room = _Room('12' * 32);
        final first = room.message('a');
        await room.seed([first]);
        final activity = _activity([room]);
        await activity.start();
        room.store.failWrite = true;
        await expectLater(
          activity.markRead(room.channelId, [first]),
          throwsStateError,
        );
        expect(activity.summaries[room.channelId]!.unreadCount, 1);
        room.store.failWrite = false;
        await activity.markRead(room.channelId, [first]);
        expect(activity.summaries[room.channelId]!.unreadCount, 0);
      },
    );

    test(
      'close stops live delivery before draining a blocked read-state write',
      () async {
        final room = _Room('12' * 32);
        final first = room.message('a');
        await room.seed([first]);
        final activity = _activity([room]);
        await activity.start();
        room.store
          ..writing = Completer<void>()
          ..resumeWrite = Completer<void>();
        final marking = activity.markRead(room.channelId, [first]);
        await room.store.writing!.future;
        var closed = false;
        final closing = activity.close().then((_) => closed = true);
        try {
          await pumpEventQueue();
          expect(room.relay.events.hasListener, isFalse);
          expect(closed, isFalse);
        } finally {
          room.store.resumeWrite!.complete();
          await Future.wait<void>([marking, closing]);
        }
        final reopened = _activity([_Room(room.channelId, store: room.store)]);
        await reopened.start();
        expect(reopened.summaries[room.channelId]!.unreadCount, 0);
      },
    );

    test(
      'close cancels listeners and is safe before a blocked restore finishes',
      () async {
        final room = _Room('12' * 32);
        room.store
          ..reading = Completer<void>()
          ..resumeRead = Completer<void>();
        final activity = _activity([room]);
        final starting = activity.start();
        await room.store.reading!.future;
        await activity.close();
        room.store.resumeRead!.complete();
        await starting;
        expect(room.relay.events.hasListener, isFalse);
        expect(room.relay.subscriptions, 0);
        await expectLater(
          activity.ensureStarted(room.channelId),
          throwsStateError,
        );
      },
    );
  });

  group('RoomActivityTotals', () {
    RoomActivitySummary summary(
      String channelId,
      int unreadCount, {
      bool historyLimited = false,
    }) => RoomActivitySummary(
      channelId: channelId,
      unreadCount: unreadCount,
      historyLimited: historyLimited,
      loading: false,
    );

    test('totalUnread sums unread messages across rooms', () {
      expect([summary('a', 2), summary('b', 3)].totalUnread, 5);
    });

    test('totalUnreadLimited includes rooms with no retained unread', () {
      expect(
        [
          summary('a', 0, historyLimited: true),
          summary('b', 3),
        ].totalUnreadLimited,
        isTrue,
      );
    });

    test('totalUnreadLimited follows a limited room with unread messages', () {
      expect(
        [
          summary('a', 2, historyLimited: true),
          summary('b', 3),
        ].totalUnreadLimited,
        isTrue,
      );
    });
  });
}
