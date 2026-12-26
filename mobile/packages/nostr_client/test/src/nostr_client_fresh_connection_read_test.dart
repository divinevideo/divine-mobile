// ABOUTME: NostrClient.queryEventsOnFreshConnections reads over connections
// ABOUTME: opened for that read alone, and queryEventsHedged falls back to it.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

class _MockRelayManager extends Mock implements RelayManager {}

class _MockEventVerifyWorker extends Mock implements EventVerifyWorker {}

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _homeUrl = 'wss://home.example';
const _otherUrl = 'wss://other.example';

/// A relay connection that answers every REQ with [events] and EOSE after
/// [answerAfter], or never when it is null. One that does not [takeReqs] fails
/// to send them, as a connection whose handshake never completes does.
class _Connection extends Relay {
  _Connection(
    String url, {
    required this.events,
    this.answerAfter,
    this.takeReqs = true,
  }) : super(url, RelayStatus(url));

  final List<Event> events;
  final Duration? answerAfter;
  final bool takeReqs;
  final List<String> reqs = [];
  final List<String> closed = [];
  bool disconnected = false;

  @override
  Future<bool> doConnect() async {
    relayStatus.connected = ClientConnected.connected;
    return true;
  }

  @override
  Future<void> disconnect() async {
    disconnected = true;
    relayStatus.connected = ClientConnected.disconnect;
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (message.length == 2 && message[0] == 'CLOSE') {
      closed.add(message[1] as String);
    }
    if (message.length > 2 && message[0] == 'REQ') {
      if (!takeReqs) return false;
      final subId = message[1] as String;
      reqs.add(subId);
      final after = answerAfter;
      if (after != null) {
        for (final event in events) {
          Timer(after, () => _deliver(['EVENT', subId, event.toJson()]));
        }
        Timer(
          after + const Duration(milliseconds: 1),
          () => _deliver(['EOSE', subId]),
        );
      }
    }
    return true;
  }

  void _deliver(List<dynamic> frame) {
    final dynamic result = onMessage!(this, frame);
    if (result is Future) unawaited(result);
  }
}

/// A signer that counts [close] calls.
class _SpySigner extends LocalNostrSigner {
  _SpySigner() : super(_key);

  int closes = 0;

  @override
  void close() => closes++;
}

/// A client whose pooled connections are [pooled], and whose relay factory
/// opens a new connection answering after [freshAnswerAfter] (never when
/// null), recorded in the returned `opened` list. A new connection to a url in
/// [silentFresh] never answers, and one to a url in [refusingFresh] cannot
/// send its REQ. The relays are [configured], [connected] when not given.
({NostrClient client, List<_Connection> opened}) _client(
  FakeAsync async, {
  required List<_Connection> pooled,
  required List<Event> events,
  Duration? freshAnswerAfter,
  Set<String> silentFresh = const {},
  Set<String> refusingFresh = const {},
  List<String>? connected,
  List<String>? configured,
  NostrSigner? signer,
  EventVerifyWorkerSpawner? eventVerifyWorkerSpawner,
}) {
  final opened = <_Connection>[];
  final nostr = Nostr(signer ?? LocalNostrSigner(_key), [], (url) {
    final bare = url.replaceFirst(RegExp(r'/$'), '');
    final connection = _Connection(
      url,
      events: events,
      answerAfter: silentFresh.contains(bare) ? null : freshAnswerAfter,
      takeReqs: !refusingFresh.contains(bare),
    );
    opened.add(connection);
    return connection;
  });
  for (final relay in pooled) {
    unawaited(nostr.relayPool.add(relay));
  }
  async.flushMicrotasks();
  final urls = connected ?? [for (final relay in pooled) relay.url];
  final relayManager = _MockRelayManager();
  when(() => relayManager.connectedRelays).thenReturn(urls);
  when(() => relayManager.configuredRelays).thenReturn(configured ?? urls);
  when(() => relayManager.isRelayAllowed(any())).thenReturn(true);
  when(() => relayManager.diagnosticsSink).thenReturn(null);
  when(relayManager.initialize).thenAnswer((_) async {});
  when(relayManager.retryDisconnectedRelays).thenAnswer((_) async {});
  when(relayManager.dispose).thenAnswer((_) async {});
  return (
    client: NostrClient.forTesting(
      nostr: nostr,
      relayManager: relayManager,
      eventVerifyWorkerSpawner: eventVerifyWorkerSpawner,
    ),
    opened: opened,
  );
}

// The pool names a temp relay with a trailing slash (handleAddrList).
String _bare(_Connection connection) =>
    connection.url.replaceFirst(RegExp(r'/$'), '');

final _list = Filter(kinds: const [10003], authors: [getPublicKey(_key)]);

/// Runs [read] to its end, and how long it took.
({List<Event> events, bool timedOut, bool noRelays, Duration took}) _timed(
  FakeAsync async,
  Future<({List<Event> events, bool timedOut, bool noRelays})> Function() read,
) {
  ({List<Event> events, bool timedOut, bool noRelays})? result;
  Duration? took;
  final start = async.elapsed;
  unawaited(
    read().then((r) {
      result = r;
      took = async.elapsed - start;
    }),
  );
  async.elapse(const Duration(seconds: 90));
  return (
    events: result!.events,
    timedOut: result!.timedOut,
    noRelays: result!.noRelays,
    took: took!,
  );
}

({List<Event> events, bool timedOut, bool noRelays, Duration took}) _read(
  FakeAsync async,
  NostrClient client, {
  Duration timeout = const Duration(seconds: 10),
  List<String> requiredRelays = const [],
}) => _timed(
  async,
  () => client.queryEventsOnFreshConnections(
    [_list],
    timeout: timeout,
    requiredRelays: requiredRelays,
  ),
);

Event _listEvent() => Event(
  getPublicKey(_key),
  10003,
  const [
    ['e', 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'],
  ],
  '',
  createdAt: 1700000000,
)..sign(_key);

void main() {
  group('queryEventsOnFreshConnections', () {
    late Event list;

    setUpAll(() => list = _listEvent());

    test('answers from a new connection while the shared one is busy', () {
      fakeAsync((async) {
        final busy = _Connection(
          _homeUrl,
          events: [list],
          answerAfter: const Duration(seconds: 60),
        );
        final h = _client(
          async,
          pooled: [busy],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        final r = _read(async, h.client);

        expect(r.timedOut, isFalse);
        expect(r.noRelays, isFalse);
        expect(r.events.map((e) => e.id), [list.id]);
        expect(r.took, lessThan(const Duration(seconds: 1)));
        expect(busy.reqs, isEmpty);
        expect(h.opened.map(_bare), [_homeUrl]);
      });
    });

    test('verifies fresh-connection events with the shared worker', () {
      fakeAsync((async) {
        final worker = _MockEventVerifyWorker();
        when(() => worker.verify(any())).thenAnswer((_) async => true);
        final h = _client(
          async,
          pooled: [_Connection(_homeUrl, events: [])],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
          eventVerifyWorkerSpawner: () async => worker,
        );
        unawaited(h.client.initialize());
        async.flushMicrotasks();

        final result = _read(async, h.client);

        expect(result.events.map((event) => event.id), [list.id]);
        verify(() => worker.verify(list.toJson())).called(1);
        verifyNever(worker.close);
      });
    });

    test('opens one new connection per connected relay and needs them '
        'all to settle', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        final r = _read(async, h.client);

        expect(r.timedOut, isFalse);
        expect(
          h.opened.map(_bare),
          unorderedEquals([_homeUrl, _otherUrl]),
        );
        expect(h.opened.every((c) => c.reqs.length == 1), isTrue);
      });
    });

    test('reports timedOut when a relay does not settle on its new '
        'connection either', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
        );

        final r = _read(async, h.client);

        expect(r.timedOut, isTrue);
        expect(r.noRelays, isFalse);
        expect(r.took, greaterThanOrEqualTo(const Duration(seconds: 10)));
      });
    });

    test('closes the new connections once the read ends', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        _read(async, h.client);

        expect(h.opened, hasLength(1));
        expect(h.opened.single.disconnected, isTrue);
      });
    });

    test('reports timedOut when one relay stays silent on its new '
        'connection while the other answers', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
          silentFresh: {_homeUrl},
        );

        final r = _read(async, h.client);

        expect(r.timedOut, isTrue);
        expect(h.opened.every((c) => c.disconnected), isTrue);
      });
    });

    test('reports timedOut when one new connection cannot send the REQ '
        'while the other answers', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
            _Connection(_otherUrl, events: const []),
          ],
          events: const [],
          freshAnswerAfter: const Duration(milliseconds: 300),
          refusingFresh: {_homeUrl},
        );

        final r = _read(async, h.client);

        expect(h.opened.map(_bare), unorderedEquals([_homeUrl, _otherUrl]));
        expect(r.timedOut, isTrue);
      });
    });

    test("leaves the client's signer open", () {
      fakeAsync((async) {
        final signer = _SpySigner();
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
          signer: signer,
        );

        _read(async, h.client);

        expect(h.opened, hasLength(1));
        expect(signer.closes, 0);
      });
    });

    test('reports noRelays and opens nothing when no relay is connected', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
          connected: const [],
        );

        final r = _read(async, h.client);

        expect(r.noRelays, isTrue);
        expect(r.events, isEmpty);
        expect(h.opened, isEmpty);
      });
    });

    test('asks a required relay even after its shared connection drops', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
          connected: const [],
        );

        final r = _read(async, h.client, requiredRelays: [_homeUrl]);

        expect(r.timedOut, isFalse);
        expect(r.noRelays, isFalse);
        expect(r.events.map((event) => event.id), [list.id]);
        expect(h.opened.map(_bare), [_homeUrl]);
      });
    });

    test(
      'opens no fresh connections if any required relay is disallowed',
      () async {
        final opened = <String>[];
        final nostr = Nostr(LocalNostrSigner(_key), [], (url) {
          opened.add(url);
          return _Connection(url, events: [list], answerAfter: Duration.zero);
        });
        final relayManager = RelayManager(
          config: const RelayManagerConfig(
            defaultRelayUrl: _homeUrl,
            allowedRelayHost: 'home.example',
          ),
          relayPool: nostr.relayPool,
          relayFactory: (url) => _Connection(url, events: []),
        );
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: relayManager,
        );
        addTearDown(client.dispose);
        expect(await client.addRelay(_homeUrl), isTrue);
        expect(client.connectedRelays, [_homeUrl]);

        final result = await client.queryEventsOnFreshConnections(
          [_list],
          requiredRelays: const [_homeUrl, _otherUrl],
        );

        expect(opened, isEmpty);
        expect(result.events, isEmpty);
        expect(result.timedOut, isTrue);
        expect(result.noRelays, isFalse);
      },
    );

    test('reports noRelays and opens nothing while the client is being '
        'disposed', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );
        // Not flushed: the read starts before dispose reaches its first await.
        unawaited(h.client.dispose());

        final r = _read(async, h.client);

        expect(r.noRelays, isTrue);
        expect(h.opened, isEmpty);
      });
    });

    test('ends a pending fresh read and closes its sockets when disposal '
        'starts', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
        );
        ({List<Event> events, bool timedOut, bool noRelays})? result;
        var disposed = false;
        unawaited(
          h.client
              .queryEventsOnFreshConnections([_list])
              .then((r) => result = r),
        );
        async.flushMicrotasks();
        expect(h.opened, hasLength(1));
        expect(h.opened.single.reqs, hasLength(1));
        expect(h.opened.single.disconnected, isFalse);

        unawaited(h.client.dispose().then((_) => disposed = true));
        async.flushMicrotasks();

        expect(disposed, isTrue);
        expect(h.opened.single.disconnected, isTrue);
        expect(result?.timedOut, isTrue);
      });
    });

    test('still ends a fresh read when its caller ends its read scope', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
        );
        final scope = ReadScope();
        ({List<Event> events, bool timedOut, bool noRelays})? result;
        scope.run(() {
          unawaited(
            h.client
                .queryEventsOnFreshConnections([_list])
                .then(
                  (r) => result = r,
                ),
          );
        });
        async.flushMicrotasks();
        expect(h.opened, hasLength(1));
        expect(h.opened.single.reqs, hasLength(1));

        scope.end();
        async.flushMicrotasks();

        expect(result?.timedOut, isTrue);
        expect(h.opened.single.disconnected, isTrue);
      });
    });

    test('reports noRelays and opens nothing once the client is disposed', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(_homeUrl, events: [list]),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );
        unawaited(h.client.dispose());
        async.flushMicrotasks();

        final r = _read(async, h.client);

        expect(r.noRelays, isTrue);
        expect(h.opened, isEmpty);
      });
    });
  });

  group('queryEventsHedged', () {
    late Event list;

    setUpAll(() => list = _listEvent());

    ({List<Event> events, bool timedOut, bool noRelays, Duration took}) hedged(
      FakeAsync async,
      NostrClient client, {
      bool Function(Event event)? isAnswer,
    }) => _timed(
      async,
      () => client.queryEventsHedged([_list], isAnswer: isAnswer),
    );

    test('takes the shared answer and opens no new connection when it comes '
        'within hedgeDelay', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 100),
        );

        final r = hedged(async, h.client);

        expect(r.timedOut, isFalse);
        expect(r.events.map((e) => e.id), [list.id]);
        expect(r.took, lessThan(NostrClient.hedgeDelay));
        expect(h.opened, isEmpty);
      });
    });

    test('takes the answer of new connections while the shared one is busy, '
        'and ends the shared read', () {
      fakeAsync((async) {
        final busy = _Connection(
          _homeUrl,
          events: [list],
          answerAfter: const Duration(seconds: 60),
        );
        final h = _client(
          async,
          pooled: [busy],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        ({List<Event> events, bool timedOut, bool noRelays})? r;
        unawaited(h.client.queryEventsHedged([_list]).then((v) => r = v));

        async.elapse(
          NostrClient.hedgeDelay + const Duration(milliseconds: 299),
        );
        expect(r, isNull);
        async.elapse(const Duration(milliseconds: 2));

        expect(r?.timedOut, isFalse);
        expect(r?.events.map((e) => e.id), [list.id]);
        expect(h.opened.map(_bare), [_homeUrl]);
        // Its request no longer holds up the shared connection, long before
        // the read's own deadline.
        expect(busy.reqs, hasLength(1));
        expect(busy.closed, equals(busy.reqs));
      });
    });

    test('takes the shared answer when it comes first after hedgeDelay, and '
        'closes the new connections', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 700),
            ),
          ],
          events: [list],
          silentFresh: {_homeUrl},
        );
        ({List<Event> events, bool timedOut, bool noRelays})? r;
        unawaited(h.client.queryEventsHedged([_list]).then((v) => r = v));

        async.elapse(const Duration(milliseconds: 702));

        expect(r?.timedOut, isFalse);
        expect(r?.events.map((e) => e.id), [list.id]);
        // Closed long before the new connection's own deadline.
        expect(h.opened.single.reqs, hasLength(1));
        expect(h.opened.single.disconnected, isTrue);
      });
    });

    test('takes a read holding an event isAnswer accepts, though a relay '
        'did not answer it', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          silentFresh: {_homeUrl, _otherUrl},
        );

        final r = hedged(
          async,
          h.client,
          isAnswer: (event) => event.id == list.id,
        );

        expect(r.timedOut, isFalse);
        expect(r.events.map((e) => e.id), contains(list.id));
      });
    });

    test('reports timedOut with what arrived when neither read is '
        'answered', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          silentFresh: {_homeUrl, _otherUrl},
        );

        final r = hedged(async, h.client);

        expect(r.timedOut, isTrue);
        expect(r.noRelays, isFalse);
        expect(r.events.map((e) => e.id), contains(list.id));
        expect(h.opened.every((c) => c.disconnected), isTrue);
      });
    });

    test('holds an event both reads returned once', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 100),
          silentFresh: {_otherUrl},
        );

        final r = hedged(async, h.client);

        expect(r.timedOut, isTrue);
        expect(r.events.map((e) => e.id), [list.id]);
      });
    });

    test('throws what isAnswer throws once both reads are running, and ends '
        'them', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 100),
          silentFresh: {_otherUrl},
        );

        Object? error;
        unawaited(
          h.client
              .queryEventsHedged(
                [_list],
                isAnswer: (_) => throw StateError('isAnswer'),
              )
              .then<void>((_) {}, onError: (Object e) => error = e),
        );
        async.elapse(const Duration(seconds: 90));

        expect(error, isA<StateError>());
        expect(h.opened, isNotEmpty);
        expect(h.opened.every((c) => c.disconnected), isTrue);
      });
    });

    test('throws a TimeoutException isAnswer throws before hedgeDelay, and '
        'opens no new connection', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: [
            _Connection(
              _homeUrl,
              events: [list],
              answerAfter: const Duration(milliseconds: 100),
            ),
            _Connection(_otherUrl, events: const []),
          ],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 100),
        );
        final thrown = TimeoutException('isAnswer');
        var calls = 0;

        Object? error;
        Duration? took;
        unawaited(
          h.client
              .queryEventsHedged(
                [_list],
                timeout: const Duration(milliseconds: 250),
                isAnswer: (_) {
                  if (calls++ == 0) throw thrown;
                  return true;
                },
              )
              .then<void>(
                (_) {},
                onError: (Object e) {
                  error = e;
                  took = async.elapsed;
                },
              ),
        );
        async.elapse(const Duration(seconds: 90));

        expect(error, same(thrown));
        expect(took, lessThan(NostrClient.hedgeDelay));
        expect(calls, equals(1));
        expect(h.opened, isEmpty);
      });
    });

    test('asks over new connections at once when no relay took the shared '
        'read', () {
      fakeAsync((async) {
        // The shared connection is down; the relay is still configured.
        final h = _client(
          async,
          pooled: const [],
          connected: const [],
          configured: const [_homeUrl],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        final r = hedged(async, h.client);

        expect(r.timedOut, isFalse);
        expect(r.events.map((e) => e.id), [list.id]);
        expect(r.took, lessThan(NostrClient.hedgeDelay));
        expect(h.opened.map(_bare), [_homeUrl]);
      });
    });

    test('reports noRelays when no relay could be asked', () {
      fakeAsync((async) {
        final h = _client(
          async,
          pooled: const [],
          connected: const [],
          events: [list],
          freshAnswerAfter: const Duration(milliseconds: 300),
        );

        final r = hedged(async, h.client);

        expect(r.timedOut, isTrue);
        expect(r.noRelays, isTrue);
        expect(h.opened, isEmpty);
      });
    });
  });
}
