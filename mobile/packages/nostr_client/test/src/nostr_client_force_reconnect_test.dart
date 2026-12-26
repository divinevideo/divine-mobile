// ABOUTME: A read, COUNT or awaited publish still waiting for its answer when
// ABOUTME: the relays are force-reconnected is sent again on the new
// ABOUTME: connection (#11343, #11446).

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test/test.dart';

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _poolUrl = 'wss://pool.example';
const _otherPoolUrl = 'wss://other-pool.example';
const _readOnlyUrl = 'wss://read-only.example';
const _tempUrl = 'wss://temp.example';
const _readId = 'held-read';

/// How long every relay here holds its answer.
const _answerDelay = Duration(seconds: 4);

/// When the reconnect lands, measured from the start of the read.
const _reconnectAt = Duration(milliseconds: 1600);

/// The caller's own timeout.
const _timeout = Duration(seconds: 12);

/// The gap between two frames of one answer.
const _frameGap = Duration(milliseconds: 1);

/// When a relay's EOSE lands after it was asked.
final Duration _answered = _answerDelay + _frameGap;

final _filter = Filter(kinds: const [EventKind.textNote], limit: 10);

/// A note named after the relay that holds it.
Event _note(String url) => Event(
  getPublicKey(_key),
  EventKind.textNote,
  const [],
  Uri.parse(url).host,
  createdAt: 1700000000,
)..sign(_key);

/// The relay's side of one relay object: it answers every REQ with [stored]
/// and EOSE, every COUNT with 7, and every EVENT with `OK true`, [_answerDelay]
/// later, on the socket the request arrived on. A socket the client closed
/// meanwhile never delivers that answer.
class _Socket extends Relay {
  _Socket(
    String url, {
    required this.stored,
    this.connects = true,
    this.dialGate,
  }) : super(url, RelayStatus(url));

  final Event stored;
  final bool connects;
  final Future<void>? dialGate;

  /// Every REQ id this object wrote to a socket, in order.
  final List<String> reqs = [];

  /// Every EVENT id this object wrote to a socket, in order.
  final List<String> events = [];

  bool _open = false;
  bool _disposed = false;
  int _socket = 0;

  @override
  Future<bool> doConnect() async {
    if (dialGate != null) await dialGate;
    if (!connects) {
      relayStatus.connected = ClientConnected.disconnect;
      return false;
    }
    _socket++;
    _open = true;
    relayStatus.connected = ClientConnected.connected;
    _reportStatus();
    return true;
  }

  /// The client closing the socket, as `RelayPool.remove` does.
  @override
  Future<void> disconnect() async {
    _open = false;
    relayStatus.connected = ClientConnected.disconnect;
    _reportStatus();
  }

  @override
  void dispose() {
    _disposed = true;
  }

  /// `RelayBase` reports connection changes from an asynchronous stream that
  /// `dispose` cancels, so a disposed object reports nothing.
  void _reportStatus() {
    scheduleMicrotask(() {
      final callback = relayStatusCallback;
      if (!_disposed && callback is void Function()) callback();
    });
  }

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (!_open) return false;
    final socket = _socket;
    bool stillOpen() => _open && !_disposed && socket == _socket;
    if (message.first == 'EVENT') {
      final id = (message[1] as Map<String, dynamic>)['id'] as String;
      events.add(id);
      Timer(_answerDelay, () {
        if (stillOpen()) _deliver(['OK', id, true, '']);
      });
      return true;
    }
    final subId = message.length > 1 ? message[1] : null;
    if (subId is! String) return true;
    if (message.first == 'COUNT') {
      Timer(_answerDelay, () {
        if (stillOpen()) {
          _deliver([
            'COUNT',
            subId,
            {'count': 7},
          ]);
        }
      });
    } else if (message.first == 'REQ') {
      reqs.add(subId);
      // One frame per timer, as a socket delivers them: the pool verifies an
      // EVENT asynchronously before the EOSE that follows it.
      Timer(_answerDelay, () {
        if (stillOpen()) _deliver(['EVENT', subId, stored.toJson()]);
      });
      Timer(_answered, () {
        if (stillOpen()) _deliver(['EOSE', subId]);
      });
    }
    return true;
  }

  void _deliver(List<dynamic> frame) {
    final dynamic result = onMessage!(this, frame);
    if (result is Future) unawaited(result);
  }
}

class _Harness {
  _Harness._(this.client, this.dialled, this.temps);

  /// Starts a client on [relays], each relay holding the note named after it.
  ///
  /// A relay in [failRedial] connects once and refuses every later dial.
  factory _Harness.start(
    FakeAsync async, {
    List<String> relays = const [_poolUrl],
    Set<String> failRedial = const {},
    Map<String, Future<void>> redialGates = const {},
    Set<String> readOnly = const {},
  }) {
    final dialled = <String, List<_Socket>>{};
    final temps = <_Socket>[];
    final nostr = Nostr(LocalNostrSigner(_key), [], (url) {
      final temp = _Socket(url, stored: _note(url));
      temps.add(temp);
      return temp;
    });
    unawaited(nostr.refreshPublicKey());
    async.flushMicrotasks();
    final manager = RelayManager(
      config: RelayManagerConfig(
        defaultRelayUrl: relays.first,
        storage: InMemoryRelayStorage(relays),
      ),
      relayPool: nostr.relayPool,
      relayFactory: (url) {
        final redial = dialled[url]?.isNotEmpty ?? false;
        final socket = _Socket(
          url,
          stored: _note(url),
          connects: !(redial && failRedial.contains(url)),
          dialGate: redial ? redialGates[url] : null,
        )..relayStatus.writeAccess = !readOnly.contains(url);
        (dialled[url] ??= []).add(socket);
        return socket;
      },
    );
    final client = NostrClient.forTesting(nostr: nostr, relayManager: manager);
    unawaited(manager.initialize());
    async.flushMicrotasks();
    return _Harness._(client, dialled, temps);
  }

  final NostrClient client;
  final Map<String, List<_Socket>> dialled;
  final List<_Socket> temps;

  _Socket latest(String url) => dialled[url]!.last;

  /// Force-reconnects [_reconnectAt] in, and runs past the caller's timeout.
  void reconnectMidway(FakeAsync async) {
    async.elapse(_reconnectAt);
    unawaited(client.forceReconnectAll());
    async.elapse(_timeout);
  }
}

/// One read of [_readId], with how long it took to return.
class _Read {
  QueryResult? result;
  Duration? tookFor;

  List<String> get contents => [
    for (final event in result!.events) event.content,
  ]..sort();
}

_Read _startRead(
  FakeAsync async,
  _Harness h, {
  bool full = false,
  List<String>? tempRelays,
}) {
  final started = clock.now();
  final read = _Read();
  unawaited(
    h.client
        .readEvents(
          [_filter],
          subscriptionId: _readId,
          tempRelays: tempRelays,
          useCache: false,
          timeout: _timeout,
          requireAllRelaysSettled: full,
        )
        .then((result) {
          read
            ..result = result
            ..tookFor = clock.now().difference(started);
        }),
  );
  async.flushMicrotasks();
  return read;
}

/// One awaited publish of a note, with how long it took to settle.
class _Publish {
  PublishOutcome? outcome;
  Duration? tookFor;
}

_Publish _startPublish(FakeAsync async, _Harness h) {
  final started = clock.now();
  final publish = _Publish();
  unawaited(
    h.client.publishEventAwaitOk(_note('published.example')).then((outcome) {
      publish
        ..outcome = outcome
        ..tookFor = clock.now().difference(started);
    }),
  );
  async.flushMicrotasks();
  return publish;
}

void main() {
  group('$NostrClient publish during SDK reconnect', () {
    for (final retainReader in [false, true]) {
      test(
        'recovers a suspended writer with a retained reader: $retainReader',
        () {
          fakeAsync((async) {
            final retainedDial = Completer<void>();
            final harness = _Harness.start(
              async,
              relays: [if (retainReader) _readOnlyUrl, _poolUrl, _otherPoolUrl],
              readOnly: {if (retainReader) _readOnlyUrl},
              failRedial: {_poolUrl},
              redialGates: {_poolUrl: retainedDial.future},
            );
            final client = harness.client;
            addTearDown(client.dispose);
            client.suspendIdleRelayConnections();
            async.flushMicrotasks();
            expect(
              harness.latest(_otherPoolUrl).relayStatus.connected,
              ClientConnected.disconnect,
            );

            unawaited(harness.latest(_poolUrl).disconnect());
            unawaited(client.retryDisconnectedRelays());
            async.flushMicrotasks();
            expect(client.connectedRelays, [if (retainReader) _readOnlyUrl]);
            expect(
              harness.dialled[_otherPoolUrl],
              hasLength(1),
              reason: 'idle retry leaves the spare dormant',
            );

            final publish = _startPublish(async, harness);
            async.elapse(_answerDelay);

            expect(publish.outcome?.acceptedBy, [_otherPoolUrl]);
            expect(harness.dialled[_otherPoolUrl], hasLength(2));
            retainedDial.complete();
            async.flushMicrotasks();
          });
        },
      );
    }

    group('configured writes after extended background', () {
      setUp(() => SharedPreferences.setMockInitialValues({}));

      for (final retainReader in [false, true]) {
        final operations = <String, Future<bool> Function(NostrClient)>{
          'frame-accepted event': (client) async =>
              await client.publishEvent(_note('published.example'))
                  is PublishSuccess,
          'deletion': (client) async =>
              await client.deleteEvent('a' * 64) != null,
          'profile': (client) async =>
              await client.sendProfileAwaitOk(
                    profileContent: {'name': 'fixture'},
                  )
                  is PublishSuccess,
        };
        for (final operation in operations.entries) {
          test(
            '${operation.key} reaches a spare (reader: $retainReader)',
            () {
              fakeAsync((async) {
                final harness = _Harness.start(
                  async,
                  relays: [
                    if (retainReader) _readOnlyUrl,
                    _poolUrl,
                    _otherPoolUrl,
                  ],
                  readOnly: {if (retainReader) _readOnlyUrl},
                  failRedial: {_poolUrl},
                );
                final client = harness.client;
                addTearDown(client.dispose);
                client.suspendIdleRelayConnections();
                unawaited(harness.latest(_poolUrl).disconnect());
                async.flushMicrotasks();
                expect(
                  harness.latest(_otherPoolUrl).relayStatus.connected,
                  ClientConnected.disconnect,
                );
                bool? published;
                unawaited(
                  operation
                      .value(client)
                      .then<void>((value) => published = value),
                );
                async.elapse(_answerDelay);
                expect(published, isTrue);
                expect(harness.latest(_otherPoolUrl).events, hasLength(1));
                if (retainReader) {
                  expect(harness.latest(_readOnlyUrl).events, isEmpty);
                }
              });
            },
          );
        }
      }

      test(
        'shares a stalled spare and tries the next within the publish budget',
        () {
          fakeAsync((async) {
            const available = 'wss://available.example';
            final stalled = Completer<void>();
            final harness = _Harness.start(
              async,
              relays: [_poolUrl, _otherPoolUrl, available],
              failRedial: {_poolUrl},
              redialGates: {_otherPoolUrl: stalled.future},
            );
            addTearDown(harness.client.dispose);
            harness.client.suspendIdleRelayConnections();
            unawaited(harness.latest(_poolUrl).disconnect());
            async.flushMicrotasks();
            final accepted = <List<String>>[];
            for (final content in [
              'wss://first.example',
              'wss://second.example',
            ]) {
              unawaited(
                harness.client
                    .publishEventAwaitOk(
                      _note(content),
                      timeout: const Duration(seconds: 12),
                    )
                    .then((outcome) => accepted.add(outcome.acceptedBy)),
              );
            }
            async.flushMicrotasks();
            expect(harness.dialled[_otherPoolUrl], hasLength(2));
            expect(harness.dialled[available], hasLength(1));

            async.elapse(const Duration(seconds: 12));
            expect(accepted, [
              [available],
              [available],
            ]);
            expect(harness.dialled[available], hasLength(2));
            expect(harness.latest(available).events, hasLength(2));
            stalled.complete();
            async.flushMicrotasks();
          });
        },
      );

      test(
        'publishes to a recovered writer while an earlier spare stalls',
        () async {
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          final root = 'ws://127.0.0.1:${server.port}';
          final retained = '$root/retained';
          final stalled = '$root/stalled';
          final available = '$root/available';
          final releaseHandshake = Completer<void>();
          final sockets = <WebSocket>[];
          final dialCounts = <String, int>{};
          final publishedIds = <String>[];

          server.listen((request) async {
            if (!WebSocketTransformer.isUpgradeRequest(request)) {
              request.response.statusCode = HttpStatus.notFound;
              await request.response.close();
              return;
            }
            final path = request.uri.path;
            final count = dialCounts.update(
              path,
              (count) => count + 1,
              ifAbsent: () => 1,
            );
            if (path == '/retained' && count > 1) {
              request.response.statusCode = HttpStatus.serviceUnavailable;
              await request.response.close();
              return;
            }
            if (path == '/stalled' && count > 1) {
              await releaseHandshake.future;
              request.response.statusCode = HttpStatus.serviceUnavailable;
              await request.response.close();
              return;
            }
            final socket = await WebSocketTransformer.upgrade(request);
            sockets.add(socket);
            socket.listen((raw) {
              final frame = jsonDecode(raw as String) as List<dynamic>;
              if (frame.first != 'EVENT') return;
              final id = (frame[1] as Map<String, dynamic>)['id'] as String;
              if (path == '/available') publishedIds.add(id);
              socket.add(jsonEncode(['OK', id, true, '']));
            });
          });

          final nostr = Nostr(
            LocalNostrSigner(_key),
            [],
            (url) => RelayBase(url, RelayStatus(url)),
          );
          final manager = RelayManager(
            config: RelayManagerConfig(
              defaultRelayUrl: retained,
              storage: InMemoryRelayStorage([retained, stalled, available]),
            ),
            relayPool: nostr.relayPool,
          );
          final client = NostrClient.forTesting(
            nostr: nostr,
            relayManager: manager,
          );
          addTearDown(() async {
            releaseHandshake.complete();
            await client.dispose();
            for (final socket in sockets) {
              await socket.close();
            }
            await server.close(force: true);
          });
          await manager.initialize();
          expect(manager.connectedRelays, [retained, stalled, available]);
          client.suspendIdleRelayConnections();
          await nostr.relayPool.getRelay(retained)!.disconnect();
          await pumpEventQueue();
          expect(manager.connectedRelays, isEmpty);

          final event = _note(available);
          final outcome = await client.publishEventAwaitOk(
            event,
            timeout: const Duration(seconds: 4),
          );
          expect(dialCounts, containsPair('/stalled', 2));
          expect(dialCounts, containsPair('/available', 2));
          expect(publishedIds, [event.id]);
          expect(outcome.acceptedBy, [available]);
        },
      );

      test('a spare promoted after a publish keeps both outbound queues', () {
        fakeAsync((async) {
          final harness = _Harness.start(
            async,
            relays: [_poolUrl, _otherPoolUrl],
            failRedial: {_poolUrl},
          );
          addTearDown(harness.client.dispose);
          harness.client.suspendIdleRelayConnections();
          async.flushMicrotasks();
          final suspended = harness.latest(_otherPoolUrl);
          expect(suspended.relayStatus.connected, ClientConnected.disconnect);
          final queued = _note('wss://queued.example');
          final gated = _note('wss://gated.example');
          suspended.pendingMessages.add(['EVENT', queued.toJson()]);
          suspended.pendingAuthedMessages.add(['EVENT', gated.toJson()]);

          unawaited(harness.latest(_poolUrl).disconnect());
          async.flushMicrotasks();
          final publish = _startPublish(async, harness);
          final replacement = harness.latest(_otherPoolUrl);
          expect(replacement.events, contains(queued.id));
          expect(replacement.events, isNot(contains(gated.id)));
          expect(replacement.pendingAuthedMessages, [
            ['EVENT', gated.toJson()],
          ]);

          // Once the unauthenticated first write settles without an AUTH
          // challenge, the carried AUTH-gated frame advances instead of
          // sitting stranded in pendingAuthedMessages.
          async.elapse(_answerDelay);
          expect(publish.outcome?.acceptedBy, [_otherPoolUrl]);
          expect(replacement.events, contains(gated.id));
          expect(replacement.pendingAuthedMessages, isEmpty);
        });
      });

      test('a spare failing after foreground can still reconnect', () {
        fakeAsync((async) {
          final stalled = Completer<void>();
          final harness = _Harness.start(
            async,
            relays: [_poolUrl, _otherPoolUrl],
            failRedial: {_poolUrl, _otherPoolUrl},
            redialGates: {_otherPoolUrl: stalled.future},
          );
          addTearDown(harness.client.dispose);
          harness.client.suspendIdleRelayConnections();
          unawaited(harness.latest(_poolUrl).disconnect());
          async.flushMicrotasks();
          final publish = _startPublish(async, harness);
          expect(harness.dialled[_otherPoolUrl], hasLength(2));

          harness.client.resumeIdleRelayConnections();
          stalled.complete();
          async.flushMicrotasks();
          expect(publish.outcome?.failed, isTrue);
          unawaited(harness.client.retryDisconnectedRelays());
          async.flushMicrotasks();
          expect(harness.dialled[_otherPoolUrl], hasLength(3));
        });
      });

      test('continues to another suspended writer after the first refuses', () {
        fakeAsync((async) {
          const available = 'wss://available.example';
          const unused = 'wss://unused.example';
          final harness = _Harness.start(
            async,
            relays: [_poolUrl, _otherPoolUrl, available, unused],
            failRedial: {_poolUrl, _otherPoolUrl},
          );
          addTearDown(harness.client.dispose);
          harness.client.suspendIdleRelayConnections();
          unawaited(harness.latest(_poolUrl).disconnect());
          async.flushMicrotasks();
          final publish = _startPublish(async, harness);
          async.elapse(_answerDelay);
          expect(publish.outcome?.acceptedBy, [available]);
          expect(harness.latest(available).events, hasLength(1));
          expect(harness.dialled[unused], hasLength(1));

          unawaited(harness.client.retryDisconnectedRelays());
          async.flushMicrotasks();
          expect(
            harness.dialled[_otherPoolUrl],
            hasLength(2),
            reason: 'A failed active promotion stays dormant on idle retries',
          );
        });
      });
    });

    test('uses the handshaking socket without opening a second dial', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final url = 'ws://127.0.0.1:${server.port}';
      final secondDial = Completer<void>();
      final finishHandshake = Completer<void>();
      final sockets = <WebSocket>[];
      final publishedIds = <String>[];
      var upgrades = 0;
      server.listen((request) async {
        if (!WebSocketTransformer.isUpgradeRequest(request)) {
          request.response.statusCode = HttpStatus.notFound;
          await request.response.close();
          return;
        }
        if (++upgrades == 2) {
          secondDial.complete();
          await finishHandshake.future;
        }
        final socket = await WebSocketTransformer.upgrade(request);
        sockets.add(socket);
        socket.listen((raw) {
          final frame = jsonDecode(raw as String) as List<dynamic>;
          if (frame.first != 'EVENT') return;
          final event = frame[1] as Map<String, dynamic>;
          final id = event['id'] as String;
          publishedIds.add(id);
          socket.add(jsonEncode(['OK', id, true, '']));
        });
      });

      final nostr = Nostr(
        LocalNostrSigner(_key),
        [],
        (url) => RelayBase(url, RelayStatus(url)),
      );
      final manager = RelayManager(
        config: RelayManagerConfig(defaultRelayUrl: url),
        relayPool: nostr.relayPool,
      );
      final client = NostrClient.forTesting(
        nostr: nostr,
        relayManager: manager,
      );
      addTearDown(() async {
        if (!finishHandshake.isCompleted) finishHandshake.complete();
        await client.dispose();
        for (final socket in sockets) {
          await socket.close();
        }
        await server.close(force: true);
      });
      await manager.initialize();
      expect(manager.connectedRelays, [url]);
      final relay = nostr.relayPool.getRelay(url)! as RelayBase;
      final reportedConnecting = manager.statusStream.firstWhere(
        (statuses) => statuses[url]?.state == RelayState.connecting,
      );
      final reconnecting = relay.forceReconnect();
      await secondDial.future;
      await reportedConnecting;
      expect(relay.isSocketConnecting, isTrue);
      expect(manager.connectedRelays, isEmpty);

      final event = _note(url);
      PublishOutcome? completed;
      final publishing = client.publishEventAwaitOk(event).then((outcome) {
        return completed = outcome;
      });
      await pumpEventQueue();
      expect(completed, isNull, reason: 'the existing handshake can succeed');
      finishHandshake.complete();

      expect(await reconnecting, isTrue);
      expect((await publishing).acceptedBy, [url]);
      expect(publishedIds, [event.id]);
      expect(nostr.relayPool.getRelay(url), same(relay));
      expect(upgrades, 2);
    });
  });

  group('$NostrClient forceReconnectAll (#11343, #11446)', () {
    for (final explicitTarget in [false, true]) {
      test(
        'delivers on a challenge-on-write relay (targeted: $explicitTarget)',
        () async {
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          final url = 'ws://127.0.0.1:${server.port}';
          final sockets = <WebSocket>[];
          final accepted = [Completer<String>(), Completer<String>()];
          server.listen((request) async {
            if (!WebSocketTransformer.isUpgradeRequest(request)) {
              request.response.statusCode = HttpStatus.notFound;
              await request.response.close();
              return;
            }
            final socket = await WebSocketTransformer.upgrade(request);
            final connectionIndex = sockets.length;
            sockets.add(socket);
            var authed = false;
            socket.listen((raw) {
              final frame = jsonDecode(raw as String) as List<dynamic>;
              if (frame.first != 'EVENT' && frame.first != 'AUTH') return;
              final event = frame[1] as Map<String, dynamic>;
              final id = event['id'] as String;
              if (frame.first == 'AUTH') {
                authed = true;
                socket.add(jsonEncode(['OK', id, true, '']));
              } else if (!authed) {
                socket
                  ..add(jsonEncode(['AUTH', 'challenge-$connectionIndex']))
                  ..add(
                    jsonEncode(['OK', id, false, 'auth-required: sign in']),
                  );
              } else {
                socket.add(jsonEncode(['OK', id, true, '']));
                if (!accepted[connectionIndex].isCompleted) {
                  accepted[connectionIndex].complete(id);
                }
              }
            });
          });

          final nostr = Nostr(
            LocalNostrSigner(_key),
            [],
            (url) => RelayBase(url, RelayStatus(url)),
          );
          final manager = RelayManager(
            config: RelayManagerConfig(defaultRelayUrl: url),
            relayPool: nostr.relayPool,
          );
          final client = NostrClient.forTesting(
            nostr: nostr,
            relayManager: manager,
          );
          addTearDown(() async {
            await client.dispose();
            for (final socket in sockets) {
              await socket.close();
            }
            await server.close(force: true);
          });

          await manager.initialize();
          final original = _note('before reconnect');
          expect(await client.publishEvent(original), isA<PublishSuccess>());
          expect(
            await accepted.first.future.timeout(_answerDelay),
            original.id,
          );
          final old = nostr.relayPool.getRelay(url)!;
          expect(old.relayStatus.alwaysAuth, isTrue);

          if (explicitTarget) {
            final pool = nostr.relayPool
              ..suspendIdleConnections(retainUrls: {});
            expect(pool.isConnectionSuspended(url), isTrue);
            await pumpEventQueue();
            expect(old.relayStatus.authed, isFalse);
          } else {
            expect(
              await client.forceReconnectAll(),
              ForceReconnectOutcome.completed,
            );
            expect(nostr.relayPool.getRelay(url), isNot(same(old)));
          }
          final next = _note('after reconnect');
          expect(
            await client.publishEvent(
              next,
              targetRelays: explicitTarget ? [url] : null,
            ),
            isA<PublishSuccess>(),
          );
          expect(await accepted.last.future.timeout(_answerDelay), next.id);
          expect(nostr.relayPool.tempRelayUrls, isEmpty);
          expect(nostr.relayPool.getRelay(url), isNot(same(old)));
          expect(sockets, hasLength(2));
        },
      );
    }

    test(
      'delivers AUTH-parked events after forceReconnectAll without another '
      'publish',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final url = 'ws://127.0.0.1:${server.port}';
        final sockets = <WebSocket>[];
        final primerAccepted = Completer<void>();
        final autoReconnected = Completer<void>();
        final reconnectedAuthReceived = Completer<void>();
        final preAuthOnReplacement = <String>[];
        final acceptedOnReplacement = <String>[];
        final replacementSettled = Completer<void>();
        server.listen((request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }
          final socket = await WebSocketTransformer.upgrade(request);
          final connectionIndex = sockets.length;
          sockets.add(socket);
          if (connectionIndex == 1 && !autoReconnected.isCompleted) {
            autoReconnected.complete();
            // The self-healed socket is challenged as it opens.
            socket.add(jsonEncode(['AUTH', 'challenge-1']));
          }
          var authed = false;
          socket.listen((raw) {
            final frame = jsonDecode(raw as String) as List<dynamic>;
            if (frame.first != 'EVENT' && frame.first != 'AUTH') return;
            final event = frame[1] as Map<String, dynamic>;
            final id = event['id'] as String;
            if (frame.first == 'AUTH') {
              if (connectionIndex == 1) {
                // Leave the self-healed socket's AUTH unanswered so
                // forceReconnectAll replaces it mid-handshake.
                if (!reconnectedAuthReceived.isCompleted) {
                  reconnectedAuthReceived.complete();
                }
                return;
              }
              authed = true;
              socket.add(jsonEncode(['OK', id, true, '']));
            } else if (!authed) {
              if (connectionIndex == 2) preAuthOnReplacement.add(id);
              socket
                ..add(jsonEncode(['AUTH', 'challenge-$connectionIndex']))
                ..add(jsonEncode(['OK', id, false, 'auth-required: sign in']));
            } else {
              socket.add(jsonEncode(['OK', id, true, '']));
              if (connectionIndex == 0 && !primerAccepted.isCompleted) {
                primerAccepted.complete();
              } else if (connectionIndex == 2) {
                acceptedOnReplacement.add(id);
                if (acceptedOnReplacement.length == 2 &&
                    !replacementSettled.isCompleted) {
                  replacementSettled.complete();
                }
              }
            }
          });
        });

        final nostr = Nostr(
          LocalNostrSigner(_key),
          [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        final manager = RelayManager(
          config: RelayManagerConfig(defaultRelayUrl: url),
          relayPool: nostr.relayPool,
        );
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: manager,
        );
        addTearDown(() async {
          await client.dispose();
          for (final socket in sockets) {
            await socket.close();
          }
          await server.close(force: true);
        });

        await manager.initialize();
        final primer = _note('wss://primer.example');
        expect(await client.publishEvent(primer), isA<PublishSuccess>());
        await primerAccepted.future.timeout(_answerDelay);
        final old = nostr.relayPool.getRelay(url)!;
        expect(old.relayStatus.alwaysAuth, isTrue);

        // Drop socket 0 so the same RelayBase auto-reconnects. Socket 1
        // challenges as it opens and never answers our AUTH, so subsequent
        // no-deadline publishes park in pendingAuthedMessages.
        await sockets.first.close();
        await autoReconnected.future.timeout(_answerDelay);
        await reconnectedAuthReceived.future.timeout(_answerDelay);
        await pumpEventQueue();
        expect(old.relayStatus.alwaysAuth, isTrue);
        expect(old.relayStatus.authed, isFalse);

        final firstReport = _note('wss://report-one.example');
        final secondReport = _note('wss://report-two.example');
        expect(await client.publishEvent(firstReport), isA<PublishSuccess>());
        expect(await client.publishEvent(secondReport), isA<PublishSuccess>());
        expect(old.pendingAuthedMessages, hasLength(2));

        expect(
          await client.forceReconnectAll(),
          ForceReconnectOutcome.completed,
        );
        expect(nostr.relayPool.getRelay(url), isNot(same(old)));

        // Without any further publish, the replacement probes with the first
        // held EVENT, completes AUTH, and delivers both in order.
        await replacementSettled.future.timeout(_answerDelay);
        expect(preAuthOnReplacement, [firstReport.id]);
        expect(acceptedOnReplacement, [firstReport.id, secondReport.id]);
      },
    );

    test(
      'delivers first-write AUTH-retry and parked events across '
      'forceReconnectAll in order',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final url = 'ws://127.0.0.1:${server.port}';
        final sockets = <WebSocket>[];
        final firstAuthReceived = Completer<void>();
        final preAuthOnReplacement = <String>[];
        final acceptedOnReplacement = <String>[];
        final replacementSettled = Completer<void>();
        server.listen((request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }
          final socket = await WebSocketTransformer.upgrade(request);
          final connectionIndex = sockets.length;
          sockets.add(socket);
          var authed = false;
          socket.listen((raw) {
            final frame = jsonDecode(raw as String) as List<dynamic>;
            if (frame.first != 'EVENT' && frame.first != 'AUTH') return;
            final event = frame[1] as Map<String, dynamic>;
            final id = event['id'] as String;
            if (frame.first == 'AUTH') {
              if (connectionIndex == 0) {
                // Leave socket 0's AUTH unanswered so forceReconnectAll
                // replaces the socket mid-handshake.
                if (!firstAuthReceived.isCompleted) {
                  firstAuthReceived.complete();
                }
                return;
              }
              authed = true;
              socket.add(jsonEncode(['OK', id, true, '']));
            } else if (!authed) {
              if (connectionIndex == 1) preAuthOnReplacement.add(id);
              socket
                ..add(jsonEncode(['AUTH', 'challenge-$connectionIndex']))
                ..add(jsonEncode(['OK', id, false, 'auth-required: sign in']));
            } else {
              socket.add(jsonEncode(['OK', id, true, '']));
              if (connectionIndex == 1) {
                acceptedOnReplacement.add(id);
                if (acceptedOnReplacement.length == 3 &&
                    !replacementSettled.isCompleted) {
                  replacementSettled.complete();
                }
              }
            }
          });
        });

        final nostr = Nostr(
          LocalNostrSigner(_key),
          [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        final manager = RelayManager(
          config: RelayManagerConfig(defaultRelayUrl: url),
          relayPool: nostr.relayPool,
        );
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: manager,
        );
        addTearDown(() async {
          await client.dispose();
          for (final socket in sockets) {
            await socket.close();
          }
          await server.close(force: true);
        });

        await manager.initialize();
        final firstWrite = _note('wss://first-write.example');
        expect(await client.publishEvent(firstWrite), isA<PublishSuccess>());
        await firstAuthReceived.future.timeout(_answerDelay);

        final old = nostr.relayPool.getRelay(url)!;
        expect(old.relayStatus.alwaysAuth, isTrue);
        expect(old.relayStatus.authed, isFalse);

        final parkedOne = _note('wss://parked-one.example');
        final parkedTwo = _note('wss://parked-two.example');
        expect(await client.publishEvent(parkedOne), isA<PublishSuccess>());
        expect(await client.publishEvent(parkedTwo), isA<PublishSuccess>());
        expect(old.pendingAuthedMessages, hasLength(2));

        expect(
          await client.forceReconnectAll(),
          ForceReconnectOutcome.completed,
        );
        expect(nostr.relayPool.getRelay(url), isNot(same(old)));

        await replacementSettled.future.timeout(_answerDelay);
        expect(preAuthOnReplacement, [firstWrite.id]);
        expect(acceptedOnReplacement, [
          firstWrite.id,
          parkedOne.id,
          parkedTwo.id,
        ]);
      },
    );

    test(
      'delivers carried AUTH-parked events when the replacement no longer '
      'requires AUTH',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final url = 'ws://127.0.0.1:${server.port}';
        final sockets = <WebSocket>[];
        final firstAuthReceived = Completer<void>();
        final acceptedOnReplacement = <String>[];
        final replacementSettled = Completer<void>();
        server.listen((request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }
          final socket = await WebSocketTransformer.upgrade(request);
          final connectionIndex = sockets.length;
          sockets.add(socket);
          socket.listen((raw) {
            final frame = jsonDecode(raw as String) as List<dynamic>;
            if (frame.first != 'EVENT' && frame.first != 'AUTH') return;
            final event = frame[1] as Map<String, dynamic>;
            final id = event['id'] as String;
            if (connectionIndex == 0) {
              if (frame.first == 'AUTH') {
                if (!firstAuthReceived.isCompleted) {
                  firstAuthReceived.complete();
                }
                return;
              }
              socket
                ..add(jsonEncode(['AUTH', 'challenge-0']))
                ..add(jsonEncode(['OK', id, false, 'auth-required: sign in']));
            } else if (frame.first == 'EVENT') {
              // Replacement socket accepts writes without requiring AUTH.
              socket.add(jsonEncode(['OK', id, true, '']));
              acceptedOnReplacement.add(id);
              if (acceptedOnReplacement.length == 3 &&
                  !replacementSettled.isCompleted) {
                replacementSettled.complete();
              }
            }
          });
        });

        final nostr = Nostr(
          LocalNostrSigner(_key),
          [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        final manager = RelayManager(
          config: RelayManagerConfig(defaultRelayUrl: url),
          relayPool: nostr.relayPool,
        );
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: manager,
        );
        addTearDown(() async {
          await client.dispose();
          for (final socket in sockets) {
            await socket.close();
          }
          await server.close(force: true);
        });

        await manager.initialize();
        final firstWrite = _note('wss://open-first.example');
        expect(await client.publishEvent(firstWrite), isA<PublishSuccess>());
        await firstAuthReceived.future.timeout(_answerDelay);

        final parkedOne = _note('wss://open-second.example');
        final parkedTwo = _note('wss://open-third.example');
        expect(await client.publishEvent(parkedOne), isA<PublishSuccess>());
        expect(await client.publishEvent(parkedTwo), isA<PublishSuccess>());

        expect(
          await client.forceReconnectAll(),
          ForceReconnectOutcome.completed,
        );

        await replacementSettled.future.timeout(_answerDelay);
        await pumpEventQueue();
        expect(acceptedOnReplacement, [
          firstWrite.id,
          parkedOne.id,
          parkedTwo.id,
        ]);
      },
    );

    test(
      'preserves write access when the default relay is recreated',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        final url = 'ws://127.0.0.1:${server.port}';
        final sockets = <WebSocket>[];
        final events = <List<String>>[];
        final firstWrite = Completer<void>();
        final replacementBarrier = Completer<void>();
        server.listen((request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }
          final socket = await WebSocketTransformer.upgrade(request);
          final socketEvents = <String>[];
          sockets.add(socket);
          events.add(socketEvents);
          socket.listen((raw) {
            final frame = jsonDecode(raw as String) as List<dynamic>;
            if (frame.first == 'EVENT') {
              final event = frame[1] as Map<String, dynamic>;
              socketEvents.add(event['id'] as String);
              if (!firstWrite.isCompleted) firstWrite.complete();
            } else if (frame.first == 'CLOSE' && frame[1] == 'test-barrier') {
              replacementBarrier.complete();
            }
          });
        });

        final nostr = Nostr(
          LocalNostrSigner(_key),
          [],
          (url) => RelayBase(url, RelayStatus(url)),
        );
        final manager = RelayManager(
          config: RelayManagerConfig(defaultRelayUrl: url),
          relayPool: nostr.relayPool,
        );
        final client = NostrClient.forTesting(
          nostr: nostr,
          relayManager: manager,
        );
        addTearDown(() async {
          await client.dispose();
          for (final socket in sockets) {
            await socket.close();
          }
          await server.close(force: true);
        });

        await manager.initialize();
        final event = _note(url);
        final publish = client.publishEventAwaitOk(event, timeout: _timeout);
        await firstWrite.future.timeout(_answerDelay);
        final old = nostr.relayPool.getRelay(url)!;
        old.relayStatus.writeAccess = false;

        expect(
          await client.forceReconnectAll(),
          ForceReconnectOutcome.completed,
        );
        final replacement = nostr.relayPool.getRelay(url)!;
        expect(replacement, isNot(same(old)));
        // This frame follows any replay on the same socket, so the server can
        // confirm absence without waiting for the publish deadline.
        expect(await replacement.send(['CLOSE', 'test-barrier']), isTrue);
        await replacementBarrier.future.timeout(_answerDelay);

        expect(events, [
          [event.id],
          isEmpty,
        ]);
        expect(replacement.relayStatus.writeAccess, isFalse);
        expect((await publish).noResponseFrom, [url]);
      },
    );

    group('a read still waiting for its answer', () {
      test('is answered when nothing reconnects, as a control', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final read = _startRead(async, h);
          async.elapse(_timeout);

          expect(read.result!.endedBy, QueryEnd.complete);
          expect(read.contents, ['pool.example']);
          expect(read.tookFor, _answered);
        });
      });

      test('is asked again on the new connection, which answers it', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final read = _startRead(async, h);
          h.reconnectMidway(async);

          expect(h.dialled[_poolUrl], hasLength(2));
          expect(h.latest(_poolUrl).reqs, [_readId]);
          expect(read.result!.endedBy, QueryEnd.complete);
          expect(read.contents, ['pool.example']);
          expect(read.tookFor, _reconnectAt + _answered);
        });
      });

      test('requiring every relay to settle, is answered on the new '
          'connection', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final read = _startRead(async, h, full: true);
          h.reconnectMidway(async);

          expect(read.result!.endedBy, QueryEnd.complete);
          expect(read.contents, ['pool.example']);
          expect(read.tookFor, _reconnectAt + _answered);
        });
      });

      test('with two pool relays, is answered on both new connections', () {
        fakeAsync((async) {
          final h = _Harness.start(async, relays: [_poolUrl, _otherPoolUrl]);
          final read = _startRead(async, h, full: true);
          h.reconnectMidway(async);

          expect(read.result!.endedBy, QueryEnd.complete);
          expect(read.contents, ['other-pool.example', 'pool.example']);
        });
      });

      test('beside a temp relay the reconnect leaves alone, keeps the '
          'redialled relay answer', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final read = _startRead(async, h, full: true, tempRelays: [_tempUrl]);
          h.reconnectMidway(async);

          expect(h.temps.single.reqs, [_readId]);
          expect(read.result!.endedBy, QueryEnd.complete);
          expect(read.contents, ['pool.example', 'temp.example']);
        });
      });

      test('ends at once, unanswered, when the redial fails', () {
        fakeAsync((async) {
          final h = _Harness.start(async, failRedial: {_poolUrl});
          final read = _startRead(async, h, full: true);
          h.reconnectMidway(async);

          expect(read.result!.endedBy, QueryEnd.socketDropped);
          expect(read.tookFor, _reconnectAt);
        });
      });
    });

    group('a COUNT still waiting for its answer', () {
      test('is answered by the new connection', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final started = clock.now();
          CountResult? result;
          Duration? tookFor;
          unawaited(
            h.client.countEvents([_filter], timeout: _timeout).then((value) {
              result = value;
              tookFor = clock.now().difference(started);
            }),
          );
          async.flushMicrotasks();
          h.reconnectMidway(async);

          expect(result?.count, 7);
          expect(tookFor, _reconnectAt + _answerDelay);
        });
      });
    });

    group('an awaited publish still waiting for its OK', () {
      test('is answered when nothing reconnects, as a control', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final publish = _startPublish(async, h);
          async.elapse(_timeout);

          expect(publish.outcome!.acceptedBy, [_poolUrl]);
          expect(publish.tookFor, _answerDelay);
        });
      });

      test('is sent again on the new connection, which answers it', () {
        fakeAsync((async) {
          final h = _Harness.start(async);
          final publish = _startPublish(async, h);
          h.reconnectMidway(async);

          expect(h.dialled[_poolUrl], hasLength(2));
          expect(h.dialled[_poolUrl]!.first.events, hasLength(1));
          expect(h.latest(_poolUrl).events, h.dialled[_poolUrl]!.first.events);
          expect(publish.outcome!.acceptedBy, [_poolUrl]);
          expect(publish.outcome!.noResponseFrom, isEmpty);
          expect(publish.tookFor, _reconnectAt + _answerDelay);
        });
      });

      test('ends at once, unanswered, when the redial fails', () {
        fakeAsync((async) {
          final h = _Harness.start(async, failRedial: {_poolUrl});
          final publish = _startPublish(async, h);
          h.reconnectMidway(async);

          expect(publish.outcome!.acceptedBy, isEmpty);
          expect(publish.outcome!.noResponseFrom, [_poolUrl]);
          expect(publish.tookFor, _reconnectAt);
        });
      });
    });
  });
}
