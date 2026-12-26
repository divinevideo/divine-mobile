// ABOUTME: Unit tests for WebSocketConnectionManager.
// ABOUTME: Tests connection lifecycle and on-demand reconnection logic.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:fake_async/fake_async.dart';
import 'package:nostr_sdk/relay/platform_websocket_factory.dart';
import 'package:nostr_sdk/relay/relay_base.dart';
import 'package:nostr_sdk/relay/relay_diagnostics.dart';
import 'package:nostr_sdk/relay/web_socket_connection_manager.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../support/test_relay_server.dart';

/// Mock WebSocket sink for testing
class MockWebSocketSink implements WebSocketSink {
  final List<dynamic> messages = [];
  bool closed = false;
  int? closeCode;
  String? closeReason;
  final Completer<void> _doneCompleter = Completer<void>();

  /// When set, [close] does not finish until this completer completes.
  Completer<void>? closeGate;

  @override
  void add(dynamic data) {
    if (closed) throw StateError('Sink is closed');
    messages.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future addStream(Stream stream) async {
    await for (final data in stream) {
      add(data);
    }
  }

  @override
  Future close([int? closeCode, String? closeReason]) async {
    this.closeCode = closeCode;
    this.closeReason = closeReason;
    final gate = closeGate;
    if (gate != null) await gate.future;
    closed = true;
    if (!_doneCompleter.isCompleted) {
      _doneCompleter.complete();
    }
  }

  @override
  Future get done => _doneCompleter.future;
}

/// Mock WebSocket channel for testing
class MockWebSocketChannel implements WebSocketChannel {
  MockWebSocketChannel({Future<void>? readyFuture})
    : _readyFuture = readyFuture ?? Future.value();

  final MockWebSocketSink _sink = MockWebSocketSink();
  final StreamController<dynamic> _streamController =
      StreamController<dynamic>.broadcast();
  final Future<void> _readyFuture;
  int? _closeCode;

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream get stream => _streamController.stream;

  @override
  int? get closeCode => _closeCode;

  String? _closeReason;

  @override
  String? get closeReason => _closeReason;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => _readyFuture;

  // StreamChannel interface methods - use noSuchMethod for unneeded methods
  @override
  dynamic noSuchMethod(Invocation invocation) {
    // These methods are not used in tests
    throw UnimplementedError(
      '${invocation.memberName} not implemented in mock',
    );
  }

  /// Simulate receiving a message from the server
  void simulateMessage(dynamic message) {
    _streamController.add(message);
  }

  /// Simulate an error from the server
  void simulateError(Object error) {
    _streamController.addError(error);
  }

  /// Simulate the connection being closed by the server
  void simulateClose({int code = 1000, String? reason}) {
    _closeCode = code;
    _closeReason = reason;
    _streamController.close();
  }

  /// Holds [sink]'s close in flight until the returned completer completes.
  ///
  /// A real close is a network round trip that can outlive a reconnect; the
  /// mock otherwise finishes it synchronously, which hides ordering bugs.
  Completer<void> blockClose() {
    final gate = Completer<void>();
    _sink.closeGate = gate;
    return gate;
  }

  List<dynamic> get sentMessages => _sink.messages;
  bool get isClosed => _sink.closed;
}

/// Mock factory that returns controllable mock channels
class MockWebSocketChannelFactory implements WebSocketChannelFactory {
  final List<MockWebSocketChannel> createdChannels = [];
  bool shouldFail = false;
  String? failureMessage;
  Completer<void>? createdSignal;

  /// When set, the channel's `ready` future completes with this error
  /// instead of succeeding. Simulates DNS/TLS handshake failures.
  Object? readyError;

  /// When set, the channel's `ready` stays pending until this completes.
  /// A real handshake is a network round trip that other work can run inside.
  Completer<void>? readyGate;

  /// When true, every created channel closes right away, modelling a relay
  /// that accepts the handshake and then drops the socket.
  bool closeOnCreate = false;

  /// Optional frame delivered just before the automatic close, modelling a
  /// relay that says why it is refusing (NOTICE, CLOSED, AUTH) and then drops.
  /// Runs after the manager has subscribed, so the frame is delivered.
  String? messageBeforeClose;

  @override
  WebSocketChannel create(Uri uri) {
    if (shouldFail) {
      throw Exception(failureMessage ?? 'Connection failed');
    }
    final channel = MockWebSocketChannel(
      readyFuture: readyError != null
          ? Future.error(readyError!)
          : (readyGate?.future ?? Future.value()),
    );
    createdChannels.add(channel);
    if (closeOnCreate) {
      final frame = messageBeforeClose;
      Timer.run(() {
        if (frame != null) channel.simulateMessage(frame);
        channel.simulateClose();
      });
    }
    final signal = createdSignal;
    if (signal != null && !signal.isCompleted) signal.complete();
    return channel;
  }

  MockWebSocketChannel? get lastChannel =>
      createdChannels.isNotEmpty ? createdChannels.last : null;

  void reset() {
    createdChannels.clear();
    shouldFail = false;
    failureMessage = null;
    readyError = null;
    readyGate = null;
    createdSignal = null;
    closeOnCreate = false;
    messageBeforeClose = null;
  }
}

/// Runs [body] in a zone that counts the periodic timers currently armed.
///
/// The heartbeat is a `Timer.periodic` with no accessor, and it does nothing
/// observable while the connection is down, so counting the timers the zone
/// hands out is the only way to see one survive a failed reconnect.
Future<void> countingPeriodicTimers(
  Future<void> Function(int Function() armed) body,
) {
  var armed = 0;
  return runZoned(
    () => body(() => armed),
    zoneSpecification: ZoneSpecification(
      createPeriodicTimer: (self, parent, zone, period, callback) {
        armed++;
        late final _CountingTimer wrapper;
        final inner = parent.createPeriodicTimer(
          zone,
          period,
          (_) => callback(wrapper),
        );
        wrapper = _CountingTimer(inner, () => armed--);
        return wrapper;
      },
    ),
  );
}

class _CountingTimer implements Timer {
  _CountingTimer(this._inner, this._onCancel);

  final Timer _inner;
  final void Function() _onCancel;
  bool _cancelled = false;

  @override
  void cancel() {
    if (!_cancelled) {
      _cancelled = true;
      _onCancel();
    }
    _inner.cancel();
  }

  @override
  bool get isActive => _inner.isActive;

  @override
  int get tick => _inner.tick;
}

void main() {
  group('WebSocketConnectionManager', () {
    late MockWebSocketChannelFactory mockFactory;
    late WebSocketConnectionManager manager;
    late List<String> logMessages;

    setUp(() {
      mockFactory = MockWebSocketChannelFactory();
      logMessages = [];
      manager = WebSocketConnectionManager(
        url: 'wss://test.relay.com',
        channelFactory: mockFactory,
        logger: (msg) => logMessages.add(msg),
        config: const WebSocketConfig(
          maxReconnectAttempts: 3,
          baseReconnectDelay: Duration(milliseconds: 10),
          maxReconnectDelay: Duration(milliseconds: 100),
          connectionTimeout: Duration(milliseconds: 500),
        ),
      );
    });

    tearDown(() async {
      await manager.dispose();
    });

    group('quiet relay connections', () {
      test(
        'detects a black-holed native connection using a control ping',
        () async {
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => server.close(force: true));
          final upgraded = Completer<Socket>();
          final requests = server.listen((request) async {
            final key = request.headers.value('sec-websocket-key');
            final accept = sha1.convert(
              ascii.encode('${key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11'),
            );
            request.response
              ..statusCode = HttpStatus.switchingProtocols
              ..headers.set('connection', 'Upgrade')
              ..headers.set('upgrade', 'websocket')
              ..headers.set(
                'sec-websocket-accept',
                base64.encode(accept.bytes),
              );
            // Keep the raw socket so the peer cannot automatically reply PONG.
            upgraded.complete(await request.response.detachSocket());
          });
          addTearDown(requests.cancel);

          final channel = const PlatformWebSocketChannelFactory(
            pingInterval: Duration(milliseconds: 50),
          ).create(Uri.parse('ws://127.0.0.1:${server.port}'));
          addTearDown(channel.sink.close);
          await channel.ready;

          final socket = await upgraded.future;
          addTearDown(socket.destroy);
          final closed = channel.stream.drain<void>();

          final ping = await socket.first.timeout(const Duration(seconds: 2));
          // FIN + opcode 0x9 is WebSocket PING.
          expect(ping.first, 0x89);
          await closed.timeout(const Duration(seconds: 2));
          expect(channel.closeCode, WebSocketStatus.goingAway);
        },
      );

      test(
        'keeps a healthy native socket with no application frames',
        () async {
          final server = await TestRelayServer.start();
          addTearDown(server.close);
          var now = DateTime.now();

          await withClock(Clock(() => now), () async {
            await countingPeriodicTimers((armed) async {
              final liveManager = WebSocketConnectionManager(
                url: server.url,
                channelFactory: const PlatformWebSocketChannelFactory(),
              );
              addTearDown(liveManager.dispose);

              expect(await liveManager.connect(), isTrue);
              now = now.add(const Duration(minutes: 4));
              expect(liveManager.checkHealth(), isTrue);
              expect(server.connectionCount, 1);
              expect(server.openConnectionCount, 1);
              expect(server.receivedMessages, isEmpty);
              expect(armed(), isZero);
            });
          });
        },
      );
    });

    group('connection', () {
      test('connects successfully', () async {
        final result = await manager.connect();

        expect(result, isTrue);
        expect(manager.state, equals(ConnectionState.connected));
        expect(manager.isConnected, isTrue);
        expect(mockFactory.createdChannels.length, equals(1));
      });

      test('emits state changes on connect', () async {
        final states = <ConnectionState>[];
        manager.stateStream.listen(states.add);

        await manager.connect();
        await Future.delayed(Duration.zero);

        expect(states, contains(ConnectionState.connecting));
        expect(states, contains(ConnectionState.connected));
      });

      test('rejects invalid URL scheme', () async {
        final badManager = WebSocketConnectionManager(
          url: 'http://invalid.com',
          channelFactory: mockFactory,
          logger: (msg) => logMessages.add(msg),
        );

        final result = await badManager.connect();

        expect(result, isFalse);
        expect(badManager.state, equals(ConnectionState.disconnected));

        await badManager.dispose();
      });

      test('returns true if already connected', () async {
        await manager.connect();

        final result = await manager.connect();

        expect(result, isTrue);
        expect(mockFactory.createdChannels.length, equals(1));
      });

      test('handles connection failure', () async {
        mockFactory.shouldFail = true;
        mockFactory.failureMessage = 'Network error';

        final errors = <String>[];
        manager.errorStream.listen(errors.add);

        final result = await manager.connect();

        expect(result, isFalse);
        expect(manager.state, equals(ConnectionState.disconnected));
        expect(errors, isNotEmpty);
      });

      test('handles DNS lookup failure via ready', () async {
        mockFactory.readyError = WebSocketChannelException(
          'SocketException: Failed host lookup: '
          "'relay.divine.video'",
        );

        final errors = <String>[];
        manager.errorStream.listen(errors.add);

        final result = await manager.connect();
        // Allow broadcast stream event to propagate
        await Future<void>.delayed(Duration.zero);

        expect(result, isFalse);
        expect(manager.state, equals(ConnectionState.disconnected));
        expect(errors, isNotEmpty);
        expect(errors.first, contains('Connection failed'));
      });

      test('handles connection timeout via ready', () async {
        // Create a ready future that never completes
        final neverCompleter = Completer<void>();
        mockFactory.readyError = null;

        // Override the factory to use a channel with a never-completing ready
        final slowFactory = _SlowReadyFactory(neverCompleter.future);
        final slowManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: slowFactory,
          logger: (msg) => logMessages.add(msg),
          config: const WebSocketConfig(
            connectionTimeout: Duration(milliseconds: 100),
          ),
        );

        final errors = <String>[];
        slowManager.errorStream.listen(errors.add);

        final result = await slowManager.connect();

        expect(result, isFalse);
        expect(slowManager.state, equals(ConnectionState.disconnected));
        expect(errors, isNotEmpty);
        expect(errors.first, contains('timed out'));
        // Without the duration, a stalled host and a caller out of budget
        // log the same line.
        expect(
          logMessages,
          contains(
            'Connection timed out after '
            '${const Duration(milliseconds: 100)}',
          ),
        );

        await slowManager.dispose();
      });

      test('connection timeout is not held open by channel cleanup', () async {
        final factory = MockWebSocketChannelFactory();
        factory.readyGate = Completer<void>();
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            connectionTimeout: Duration(milliseconds: 20),
            closeTimeout: Duration(milliseconds: 20),
          ),
        );

        final connecting = boundedManager.connect();
        await Future<void>.delayed(Duration.zero);
        factory.lastChannel!.blockClose();

        expect(
          await connecting.timeout(const Duration(milliseconds: 100)),
          isFalse,
        );
        expect(boundedManager.state, ConnectionState.disconnected);

        await boundedManager.dispose();
      });
    });

    group('disconnection', () {
      test('logs the close code and reason of a remote close', () async {
        await manager.connect();

        mockFactory.lastChannel!.simulateClose(reason: 'restarting');
        await pumpEventQueue();

        expect(
          logMessages,
          contains(
            'Stream closed by remote (code: 1000, reason: "restarting")',
          ),
        );
      });

      test(
        'names a 1001 close with no reason as a possible missed pong',
        () async {
          await manager.connect();

          mockFactory.lastChannel!.simulateClose(code: 1001);
          await pumpEventQueue();

          final line = logMessages.singleWhere(
            (m) => m.startsWith('Stream closed with code 1001'),
          );
          expect(line, contains('liveness ping timed out'));
          expect(
            RelayBase.connectionDiagnosticLevelFor(line),
            equals(RelayDiagnosticLevel.warning),
          );
        },
      );

      test('disconnects cleanly', () async {
        await manager.connect();

        await manager.disconnect();

        expect(manager.state, equals(ConnectionState.disconnected));
        expect(manager.isConnected, isFalse);
        expect(mockFactory.lastChannel!.isClosed, isTrue);
      });

      test(
        'disconnect is bounded when channel close never completes',
        () async {
          final boundedManager = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: mockFactory,
            logger: logMessages.add,
            config: const WebSocketConfig(
              closeTimeout: Duration(milliseconds: 20),
            ),
          );
          await boundedManager.connect();
          mockFactory.lastChannel!.blockClose();

          await boundedManager.disconnect().timeout(
            const Duration(milliseconds: 100),
          );
          expect(boundedManager.state, ConnectionState.disconnected);

          await boundedManager.dispose();
        },
      );

      test('emits disconnected state', () async {
        await manager.connect();

        final states = <ConnectionState>[];
        manager.stateStream.listen(states.add);

        await manager.disconnect();
        await Future.delayed(Duration.zero);

        expect(states, contains(ConnectionState.disconnected));
      });

      test('reconnects on its own when relay closes connection', () async {
        await manager.connect();

        final reconnected = manager.stateStream.firstWhere(
          (state) =>
              state == ConnectionState.connected &&
              mockFactory.createdChannels.length > 1,
        );
        mockFactory.lastChannel!.simulateClose();
        await reconnected;

        // A connection with no further outbound sends (a live REQ with
        // nothing else pending) never reaches the on-demand send() path,
        // so the manager must repair itself here or it would stay dead
        // forever (#8992). Await the replacement connection itself, since
        // a timer turn does not prove its asynchronous handshake finished.
        expect(manager.state, equals(ConnectionState.connected));
        expect(mockFactory.createdChannels.length, greaterThan(1));
      });

      test('stops self-healing after repeated immediate closes', () async {
        final factory = MockWebSocketChannelFactory()..closeOnCreate = true;
        final flappingManager = WebSocketConnectionManager(
          url: 'wss://flapping.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            maxReconnectAttempts: 3,
            baseReconnectDelay: Duration(milliseconds: 10),
            maxReconnectDelay: Duration(milliseconds: 10),
            heartbeatInterval: Duration.zero,
            idleTimeout: Duration.zero,
          ),
        );
        addTearDown(flappingManager.dispose);

        await flappingManager.connect();

        // One initial dial plus maxReconnectAttempts self-heals, then the
        // budget is exhausted: the manager waits for an on-demand path
        // instead of dialling a relay that keeps dropping the socket
        // forever (#8992).
        await Future<void>.delayed(const Duration(milliseconds: 300));

        expect(factory.createdChannels, hasLength(4));
        expect(flappingManager.state, equals(ConnectionState.disconnected));
      });

      test('a refusal frame before the close still counts against the '
          'self-heal budget', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory()
            ..closeOnCreate = true
            ..messageBeforeClose = '["NOTICE","rate-limited"]';
          final refusingManager = WebSocketConnectionManager(
            url: 'wss://refusing.relay.com',
            channelFactory: factory,
            logger: logMessages.add,
            config: const WebSocketConfig(
              maxReconnectAttempts: 3,
              baseReconnectDelay: Duration(milliseconds: 10),
              maxReconnectDelay: Duration(milliseconds: 10),
              heartbeatInterval: Duration.zero,
              idleTimeout: Duration.zero,
            ),
          );

          // Timer.run means the next event turn, not a wall-clock guarantee
          // that refusal preceded the stability interval on a busy test host.
          try {
            bool? connected;
            unawaited(
              refusingManager.connect().then((value) => connected = value),
            );
            async.flushMicrotasks();
            expect(connected, isTrue);
            async.elapse(Duration.zero);
            for (var reconnect = 0; reconnect < 3; reconnect++) {
              async.elapse(const Duration(milliseconds: 10));
            }

            // The relay's immediate refusal never proved the socket useful.
            expect(factory.createdChannels, hasLength(4));
            expect(refusingManager.state, equals(ConnectionState.disconnected));
            expect(
              logMessages.any(
                (message) =>
                    message.contains('Self-heal reconnect budget exhausted'),
              ),
              isTrue,
            );
            async.elapse(const Duration(milliseconds: 300));
            expect(factory.createdChannels, hasLength(4));
          } finally {
            var disposed = false;
            unawaited(refusingManager.dispose().then((_) => disposed = true));
            async.flushMicrotasks();
            async.elapse(Duration.zero);
            expect(disposed, isTrue);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test('a connection that carried traffic resets the self-heal '
          'budget', () async {
        final factory = MockWebSocketChannelFactory()..closeOnCreate = true;
        final flappingManager = WebSocketConnectionManager(
          url: 'wss://flapping.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            maxReconnectAttempts: 2,
            baseReconnectDelay: Duration(milliseconds: 10),
            maxReconnectDelay: Duration(milliseconds: 10),
            heartbeatInterval: Duration.zero,
            idleTimeout: Duration.zero,
          ),
        );
        addTearDown(flappingManager.dispose);

        await flappingManager.connect();

        // One initial dial plus maxReconnectAttempts self-heals exhaust the
        // budget; the relay continues to be retried on demand only.
        await Future<void>.delayed(const Duration(milliseconds: 150));
        expect(factory.createdChannels, hasLength(3));

        // An on-demand dial that receives a message and then stays up for at
        // least a backoff interval proves the link is usable, so the next
        // remote close starts a fresh self-heal budget and dials again
        // instead of staying parked at the exhausted cap.
        factory.closeOnCreate = false;
        await flappingManager.send('["REQ","sub"]');
        factory.lastChannel!.simulateMessage('["EOSE","sub"]');
        await Future<void>.delayed(const Duration(milliseconds: 20));
        factory.lastChannel!.simulateClose();
        await Future<void>.delayed(const Duration(milliseconds: 50));

        expect(factory.createdChannels, hasLength(5));
        expect(flappingManager.state, equals(ConnectionState.connected));
      });
    });

    // The idle heartbeat and checkHealth() tear down a *live* socket, unlike
    // the stream-error/stream-done paths where the transport is already gone.
    // Dropping the channel reference without closing the sink strands an open
    // connection the manager no longer has a handle to.
    group('idle disconnect', () {
      test('closes the channel sink when the heartbeat forces a '
          'disconnect', () async {
        final factory = MockWebSocketChannelFactory();
        final idleManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            heartbeatInterval: Duration(milliseconds: 20),
            idleTimeout: Duration(milliseconds: 10),
          ),
        );
        addTearDown(idleManager.dispose);

        await idleManager.connect();
        final idleChannel = factory.lastChannel!;
        expect(idleChannel.isClosed, isFalse);

        await Future<void>.delayed(const Duration(milliseconds: 120));

        expect(idleManager.state, equals(ConnectionState.disconnected));
        expect(idleChannel.isClosed, isTrue);
      });

      test('reconnects on its own after the heartbeat forces a disconnect, '
          'with nothing else calling send()', () async {
        final factory = MockWebSocketChannelFactory();
        final idleManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(milliseconds: 10),
            heartbeatInterval: Duration(milliseconds: 20),
            idleTimeout: Duration(milliseconds: 200),
          ),
        );
        addTearDown(idleManager.dispose);

        await idleManager.connect();
        final idleChannel = factory.lastChannel!;

        // Idle-disconnects at ~220ms (first heartbeat tick past 200ms idle)
        // and reconnects ~10ms later on its own; the check below lands well
        // inside that reconnected window, long before the next idle cycle
        // (~450ms) could disconnect it again.
        await Future<void>.delayed(const Duration(milliseconds: 260));

        expect(idleChannel.isClosed, isTrue);
        expect(idleManager.state, equals(ConnectionState.connected));
        expect(factory.createdChannels, hasLength(greaterThan(1)));
      });

      test('closes the channel sink when checkHealth finds a stale '
          'connection', () async {
        final factory = MockWebSocketChannelFactory();
        final staleManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            // No heartbeat timer: checkHealth is the only disconnect trigger.
            heartbeatInterval: Duration.zero,
            idleTimeout: Duration(milliseconds: 10),
          ),
        );
        addTearDown(staleManager.dispose);

        await staleManager.connect();
        final staleChannel = factory.lastChannel!;
        await Future<void>.delayed(const Duration(milliseconds: 30));

        expect(staleManager.checkHealth(), isFalse);
        await Future<void>.delayed(Duration.zero);

        expect(staleManager.state, equals(ConnectionState.disconnected));
        expect(staleChannel.isClosed, isTrue);
      });

      test('reconnects onto a usable fresh channel after an idle '
          'disconnect', () async {
        final factory = MockWebSocketChannelFactory();
        final staleManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(milliseconds: 10),
            heartbeatInterval: Duration.zero,
            idleTimeout: Duration(milliseconds: 10),
          ),
        );
        addTearDown(staleManager.dispose);

        await staleManager.connect();
        final staleChannel = factory.lastChannel!;
        await Future<void>.delayed(const Duration(milliseconds: 30));
        staleManager.checkHealth();

        final sent = await staleManager.send('["REQ","sub1",{}]');

        // Exactly one live socket per cycle: the idle one is closed and the
        // fresh one still works.
        expect(sent, isTrue);
        expect(staleChannel.isClosed, isTrue);
        expect(factory.createdChannels, hasLength(2));
        final freshChannel = factory.lastChannel!;
        expect(freshChannel, isNot(same(staleChannel)));
        expect(freshChannel.isClosed, isFalse);
        expect(freshChannel.sentMessages, contains('["REQ","sub1",{}]'));
      });

      test('keeps the reconnected channel when a slow close lands '
          'late', () async {
        final factory = MockWebSocketChannelFactory();
        final staleManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(milliseconds: 10),
            heartbeatInterval: Duration.zero,
            idleTimeout: Duration(milliseconds: 10),
          ),
        );
        addTearDown(staleManager.dispose);

        await staleManager.connect();
        final staleChannel = factory.lastChannel!;
        final closeGate = staleChannel.blockClose();
        await Future<void>.delayed(const Duration(milliseconds: 30));
        staleManager.checkHealth();

        expect(await staleManager.send('["REQ","sub1",{}]'), isTrue);
        final freshChannel = factory.lastChannel!;

        closeGate.complete();
        await Future<void>.delayed(Duration.zero);

        // The late close must not detach the channel it never owned, or the
        // manager reports connected while every send drops on the floor.
        expect(staleChannel.isClosed, isTrue);
        expect(staleManager.isConnected, isTrue);
        expect(await staleManager.send('["REQ","sub2",{}]'), isTrue);
        expect(freshChannel.sentMessages, contains('["REQ","sub2",{}]'));
      });
    });

    group('reconnect guards', () {
      WebSocketConnectionManager guardedManager(
        MockWebSocketChannelFactory factory,
        WebSocketConfig config,
      ) => WebSocketConnectionManager(
        url: 'wss://guarded.relay.com',
        channelFactory: factory,
        logger: logMessages.add,
        config: config,
      );

      void disposeInFake(FakeAsync async, WebSocketConnectionManager m) {
        var disposed = false;
        unawaited(m.dispose().then((_) => disposed = true));
        async
          ..flushMicrotasks()
          ..elapse(Duration.zero);
        expect(disposed, isTrue);
      }

      test('a disconnect cancels a self-heal waiting in backoff, even after a '
          'later connect fails', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              baseReconnectDelay: Duration(milliseconds: 100),
              maxReconnectDelay: Duration(milliseconds: 100),
            ),
          );
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            expect(m.state, equals(ConnectionState.connected));

            // The remote close parks a self-heal in its 100 ms backoff.
            factory.lastChannel!.simulateClose();
            async.elapse(Duration.zero);
            unawaited(m.disconnect());
            async.flushMicrotasks();

            // A failed connect turns reconnects back on while the old
            // backoff is still waiting.
            factory.shouldFail = true;
            unawaited(m.connect());
            async.flushMicrotasks();
            factory.shouldFail = false;

            async.elapse(const Duration(milliseconds: 300));

            expect(factory.createdChannels, hasLength(1));
            expect(m.state, equals(ConnectionState.disconnected));
          } finally {
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test(
        'connect() while the initial-connect retry is running dials nothing',
        () {
          fakeAsync((async) {
            final factory = MockWebSocketChannelFactory()..shouldFail = true;
            final m = guardedManager(
              factory,
              const WebSocketConfig(
                baseReconnectDelay: Duration(milliseconds: 100),
                maxReconnectDelay: Duration(milliseconds: 100),
                retryInitialConnection: true,
              ),
            );
            try {
              bool? first;
              unawaited(m.connect().then((value) => first = value));
              async.flushMicrotasks();
              expect(first, isFalse);
              factory.shouldFail = false;

              bool? second;
              unawaited(m.connect().then((value) => second = value));
              async.flushMicrotasks();
              expect(second, isFalse);
              expect(factory.createdChannels, isEmpty);

              async.elapse(const Duration(milliseconds: 150));

              expect(factory.createdChannels, hasLength(1));
              expect(m.state, equals(ConnectionState.connected));
            } finally {
              disposeInFake(async, m);
            }
          }, initialTime: DateTime.utc(2000));
        },
      );

      test('connect() while self-heal is waiting in backoff supersedes it '
          'instead of running two retry loops', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              maxReconnectAttempts: 2,
              baseReconnectDelay: Duration(milliseconds: 100),
              maxReconnectDelay: Duration(milliseconds: 100),
              retryInitialConnection: true,
            ),
          );
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            expect(m.state, equals(ConnectionState.connected));
            expect(factory.createdChannels, hasLength(1));

            // Remote drop at t=0 parks self-heal Loop 1 until t=100 ms.
            factory.shouldFail = true;
            factory.lastChannel!.simulateClose();
            async.elapse(const Duration(milliseconds: 50));

            // Explicit connect() at t=50 ms supersedes Loop 1, fails its own
            // immediate dial, and starts retryInitialConnection Loop 2
            // (waking at t=150 ms).
            bool? second;
            unawaited(m.connect().then((value) => second = value));
            async.flushMicrotasks();
            expect(second, isFalse);

            // A further connect() while Loop 2 is running defers.
            factory.shouldFail = false;
            bool? third;
            unawaited(m.connect().then((value) => third = value));
            async.flushMicrotasks();
            expect(third, isFalse);

            // Advance to t=120 ms (past superseded Loop 1's wake at t=100 ms,
            // before Loop 2's wake at t=150 ms): Loop 1 must exit without
            // dialing.
            async.elapse(const Duration(milliseconds: 70));
            expect(factory.createdChannels, hasLength(1));
            expect(m.state, equals(ConnectionState.disconnected));

            // At t=150 ms, Loop 2 wakes and connects Socket 2.
            async.elapse(const Duration(milliseconds: 50));
            expect(m.state, equals(ConnectionState.connected));
            expect(factory.createdChannels, hasLength(2));
            expect(
              logMessages.where((l) => l.contains('attempt 2/2')),
              isEmpty,
            );
          } finally {
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test('connect() while self-heal is waiting in backoff supersedes it '
          'with default retryInitialConnection=false', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              maxReconnectAttempts: 2,
              baseReconnectDelay: Duration(milliseconds: 100),
              maxReconnectDelay: Duration(milliseconds: 100),
            ),
          );
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            expect(factory.createdChannels, hasLength(1));

            // Remote drop at t=0 parks self-heal Loop 1 until t=100 ms.
            factory.shouldFail = true;
            factory.lastChannel!.simulateClose();
            async.elapse(const Duration(milliseconds: 50));

            // Explicit connect() at t=50 ms supersedes Loop 1, fails its own
            // dial, and restarts a single self-heal Loop 2 (waking at t=150).
            bool? second;
            unawaited(m.connect().then((value) => second = value));
            async.flushMicrotasks();
            expect(second, isFalse);

            // Advance to t=120 ms (past superseded Loop 1's wake at t=100 ms,
            // before Loop 2's wake at t=150 ms): Loop 1 must exit without
            // dialing.
            factory.shouldFail = false;
            async.elapse(const Duration(milliseconds: 70));
            expect(factory.createdChannels, hasLength(1));
            expect(m.state, equals(ConnectionState.disconnected));

            // At t=150 ms, Loop 2 wakes and connects Socket 2.
            async.elapse(const Duration(milliseconds: 50));
            expect(m.state, equals(ConnectionState.connected));
            expect(factory.createdChannels, hasLength(2));
          } finally {
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test('an immediate drop after self-heal reconnect does not lose its '
          'retry loop to the prior loop', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              maxReconnectAttempts: 2,
              baseReconnectDelay: Duration(milliseconds: 100),
              maxReconnectDelay: Duration(milliseconds: 100),
              retryInitialConnection: true,
            ),
          );
          var connects = 0;
          final stateSub = m.stateStream.listen((state) {
            if (state == ConnectionState.connected) {
              connects++;
              if (connects == 2) {
                // Drop Socket 2 immediately on connect, before Loop 1's
                // whenComplete runs.
                factory.lastChannel!.simulateClose();
              }
            }
          });
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            expect(connects, 1);

            factory.lastChannel!.simulateClose();
            async.elapse(const Duration(milliseconds: 120));
            expect(connects, 2);
            expect(m.state, equals(ConnectionState.disconnected));

            // Loop 1's whenComplete must not have invalidated Loop 2, so
            // Loop 2 connects Socket 3 once after its 100 ms backoff.
            async.elapse(const Duration(milliseconds: 120));
            expect(connects, 3);
            expect(m.state, equals(ConnectionState.connected));
            expect(factory.createdChannels, hasLength(3));
          } finally {
            unawaited(stateSub.cancel());
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test('a sleeping self-heal loop exits after send() reconnects and drops '
          'again', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              maxReconnectAttempts: 3,
              baseReconnectDelay: Duration(milliseconds: 100),
              maxReconnectDelay: Duration(milliseconds: 400),
              retryInitialConnection: true,
            ),
          );
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            expect(factory.createdChannels, hasLength(1));

            // Socket 1 drops at t=0; attempt 1 fails at t=100 ms, then Loop 1
            // sleeps 200 ms until t=300 ms.
            factory.shouldFail = true;
            factory.lastChannel!.simulateClose();
            async.elapse(const Duration(milliseconds: 120));
            expect(factory.createdChannels, hasLength(1));

            // At t=120 ms, send() runs an on-demand reconnect (100 ms delay)
            // and connects Socket 2 at t=220 ms.
            factory.shouldFail = false;
            bool? sent;
            unawaited(m.send('wake').then((value) => sent = value));
            async.elapse(const Duration(milliseconds: 110));
            expect(sent, isTrue);
            expect(factory.createdChannels, hasLength(2));

            // At t=230 ms, Socket 2 drops so Loop 2 sleeps 100 ms until t=330.
            factory.lastChannel!.simulateClose();
            async.flushMicrotasks();

            // Advance to t=310 ms (past Loop 1's wake at t=300 ms, before
            // Loop 2's wake at t=330 ms): superseded Loop 1 must exit without
            // dialing or invalidating Loop 2.
            async.elapse(const Duration(milliseconds: 80));
            expect(factory.createdChannels, hasLength(2));
            expect(m.state, equals(ConnectionState.disconnected));

            // At t=330 ms, Loop 2 wakes and connects Socket 3.
            async.elapse(const Duration(milliseconds: 40));
            expect(m.state, equals(ConnectionState.connected));
            expect(factory.createdChannels, hasLength(3));
          } finally {
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      test('idle drops spend the self-heal budget even after inbound '
          'traffic', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory();
          final m = guardedManager(
            factory,
            const WebSocketConfig(
              maxReconnectAttempts: 2,
              baseReconnectDelay: Duration(milliseconds: 10),
              maxReconnectDelay: Duration(milliseconds: 10),
              heartbeatInterval: Duration(milliseconds: 20),
              idleTimeout: Duration(milliseconds: 50),
            ),
          );
          try {
            unawaited(m.connect());
            async.flushMicrotasks();
            for (var cycle = 0; cycle < 6; cycle++) {
              if (m.state == ConnectionState.connected) {
                factory.lastChannel!.simulateMessage('["EOSE","feed"]');
                async.flushMicrotasks();
              }
              async.elapse(const Duration(milliseconds: 100));
            }

            // The initial socket plus two self-heals, then the budget is
            // spent: an idle drop is never proof the link was healthy.
            expect(factory.createdChannels, hasLength(3));
            expect(
              logMessages,
              contains(
                'Self-heal reconnect budget exhausted for '
                'wss://guarded.relay.com',
              ),
            );
          } finally {
            disposeInFake(async, m);
          }
        }, initialTime: DateTime.utc(2000));
      });

      for (final (quietFor, channels) in [
        (const Duration(seconds: 91), 3),
        (const Duration(seconds: 89), 2),
      ]) {
        test('a transport close after ${quietFor.inSeconds}s of silence '
            '${channels == 3 ? 'resets' : 'does not reset'} the self-heal '
            'budget', () {
          fakeAsync((async) {
            final factory = MockWebSocketChannelFactory();
            final m = guardedManager(
              factory,
              const WebSocketConfig(
                maxReconnectAttempts: 1,
                baseReconnectDelay: Duration(milliseconds: 10),
                maxReconnectDelay: Duration(milliseconds: 10),
              ),
            );
            try {
              unawaited(m.connect());
              async
                ..flushMicrotasks()
                ..elapse(quietFor);

              // Each self-healed socket is dropped as soon as it opens.
              for (var drop = 0; drop < 3; drop++) {
                if (m.state != ConnectionState.connected) break;
                factory.lastChannel!.simulateClose();
                async.elapse(const Duration(milliseconds: 50));
              }

              expect(factory.createdChannels, hasLength(channels));
            } finally {
              disposeInFake(async, m);
            }
          }, initialTime: DateTime.utc(2000));
        });
      }

      test('keeps a pong-answering native socket open across pings', () async {
        final server = await TestRelayServer.start();
        addTearDown(server.close);
        final live = WebSocketConnectionManager(
          url: server.url,
          channelFactory: const PlatformWebSocketChannelFactory(
            pingInterval: Duration(milliseconds: 50),
          ),
          logger: logMessages.add,
        );
        addTearDown(live.dispose);

        expect(await live.connect(), isTrue);
        // Six ping intervals: a lost pong closes the socket within two.
        await Future<void>.delayed(const Duration(milliseconds: 300));

        expect(live.state, equals(ConnectionState.connected));
        expect(server.connectionCount, equals(1));
        expect(server.openConnectionCount, equals(1));
      });
    });

    group('messaging', () {
      test('receives messages', () async {
        await manager.connect();

        final messages = <String>[];
        manager.messageStream.listen(messages.add);

        mockFactory.lastChannel!.simulateMessage('["EVENT", "sub1", {}]');
        await Future.delayed(Duration.zero);

        expect(messages, equals(['["EVENT", "sub1", {}]']));
      });

      test('sends messages when connected', () async {
        await manager.connect();

        final result = await manager.send('["REQ", "sub1", {}]');

        expect(result, isTrue);
        expect(
          mockFactory.lastChannel!.sentMessages,
          contains('["REQ", "sub1", {}]'),
        );
      });

      test('sendJson encodes and sends', () async {
        await manager.connect();

        final result = await manager.sendJson(['REQ', 'sub1', {}]);

        expect(result, isTrue);
        expect(
          mockFactory.lastChannel!.sentMessages.last,
          equals('["REQ","sub1",{}]'),
        );
      });

      test('sendJson reports unencodable payloads without sending', () async {
        await manager.connect();
        final errors = <String>[];
        manager.errorStream.listen(errors.add);

        final result = await manager.sendJson(Object());
        await Future.delayed(Duration.zero);

        expect(result, isFalse);
        expect(mockFactory.lastChannel!.sentMessages, isEmpty);
        expect(errors, hasLength(1));
        expect(errors.single, startsWith('JSON encode error:'));
        expect(
          logMessages.any((m) => m.startsWith('JSON encode error:')),
          isTrue,
        );
      });
    });

    group('on-demand reconnection', () {
      test('send without a deadline stops at the reconnect budget', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory()
            ..readyError = Exception('Connection failed');
          Stopwatch? budgetStopwatch;
          final boundedManager = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: factory,
            stopwatchFactory: () => budgetStopwatch = clock.stopwatch(),
            logger: logMessages.add,
            config: const WebSocketConfig(
              maxReconnectAttempts: 10,
              baseReconnectDelay: Duration(milliseconds: 10),
              maxReconnectDelay: Duration(milliseconds: 100),
              connectionTimeout: Duration(milliseconds: 500),
              reconnectBudget: Duration(milliseconds: 25),
            ),
          );

          try {
            bool? result;
            unawaited(
              boundedManager.send('test').then((value) => result = value),
            );
            async.elapse(const Duration(milliseconds: 10));

            // The failed first attempt leaves 15ms, too little for the next
            // 20ms backoff. The injected stopwatch must advance with timers.
            expect(budgetStopwatch, isNotNull);
            expect(budgetStopwatch!.isRunning, isTrue);
            expect(budgetStopwatch!.elapsed, const Duration(milliseconds: 10));
            expect(result, isFalse);
            expect(boundedManager.reconnectAttempts, lessThan(10));
            expect(factory.createdChannels, hasLength(1));
            expect(async.elapsed, lessThan(const Duration(milliseconds: 25)));
          } finally {
            var disposed = false;
            unawaited(boundedManager.dispose().then((_) => disposed = true));
            async.flushMicrotasks();
            async.elapse(Duration.zero);
            expect(disposed, isTrue);
          }
        });
      });

      test('each send gets a fresh reconnect schedule', () {
        fakeAsync((async) {
          final factory = MockWebSocketChannelFactory()
            ..readyError = Exception('Connection failed');
          final boundedManager = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: factory,
            stopwatchFactory: clock.stopwatch,
            logger: logMessages.add,
            config: const WebSocketConfig(
              maxReconnectAttempts: 4,
              baseReconnectDelay: Duration(milliseconds: 1),
              maxReconnectDelay: Duration(milliseconds: 4),
              reconnectBudget: Duration(milliseconds: 50),
            ),
          );

          try {
            bool? firstResult;
            unawaited(
              boundedManager.send('first').then((value) => firstResult = value),
            );
            async.elapse(const Duration(milliseconds: 11));
            expect(firstResult, isFalse);
            final firstSendAttempts = boundedManager.reconnectAttempts;
            expect(firstSendAttempts, 4);
            expect(factory.createdChannels, hasLength(4));

            async.elapse(const Duration(milliseconds: 51));
            bool? secondResult;
            unawaited(
              boundedManager
                  .send('second')
                  .then((value) => secondResult = value),
            );
            async.elapse(const Duration(milliseconds: 11));
            expect(secondResult, isFalse);
            expect(boundedManager.reconnectAttempts, firstSendAttempts);
            expect(factory.createdChannels, hasLength(8));
          } finally {
            var disposed = false;
            unawaited(boundedManager.dispose().then((_) => disposed = true));
            async.flushMicrotasks();
            async.elapse(Duration.zero);
            expect(disposed, isTrue);
          }
        });
      });

      test('manager budget expiry reaches the error stream', () async {
        final errors = <String>[];
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(seconds: 1),
            reconnectBudget: Duration(milliseconds: 20),
          ),
        );
        addTearDown(boundedManager.dispose);
        final subscription = boundedManager.errorStream.listen(errors.add);
        addTearDown(subscription.cancel);

        expect(await boundedManager.send('test'), isFalse);
        await pumpEventQueue();

        expect(errors, ['Reconnect budget exhausted']);
      });

      test('caller deadline expiry does not report a relay error', () async {
        final errors = <String>[];
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(seconds: 1),
          ),
        );
        addTearDown(boundedManager.dispose);
        final subscription = boundedManager.errorStream.listen(errors.add);
        addTearDown(subscription.cancel);

        expect(
          await boundedManager.send(
            'test',
            deadline: clock.now().add(const Duration(milliseconds: 20)),
          ),
          isFalse,
        );
        await pumpEventQueue();

        expect(errors, isEmpty);
      });

      test('synthesized reconnect budget ignores wall-clock jumps', () async {
        mockFactory.readyError = Exception('Connection failed');
        var wallClock = DateTime(2026);
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: (message) {
            logMessages.add(message);
            if (message.startsWith('Connection failed:')) {
              wallClock = wallClock.subtract(const Duration(days: 1));
            }
          },
          config: const WebSocketConfig(
            maxReconnectAttempts: 10,
            baseReconnectDelay: Duration(milliseconds: 10),
            maxReconnectDelay: Duration(milliseconds: 100),
            reconnectBudget: Duration(milliseconds: 25),
          ),
        );
        addTearDown(boundedManager.dispose);

        await withClock(Clock(() => wallClock), () async {
          expect(await boundedManager.send('test'), isFalse);
        });

        expect(mockFactory.createdChannels, hasLength(1));
      });

      test(
        'an unaffordable backoff neither waits nor consumes an attempt',
        () async {
          final boundedManager = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: mockFactory,
            logger: logMessages.add,
            config: const WebSocketConfig(
              maxReconnectAttempts: 10,
              baseReconnectDelay: Duration(seconds: 1),
              reconnectBudget: Duration(milliseconds: 20),
            ),
          );
          addTearDown(boundedManager.dispose);

          expect(await boundedManager.send('test'), isFalse);

          expect(boundedManager.reconnectAttempts, isZero);
          expect(mockFactory.createdChannels, isEmpty);
          expect(
            logMessages,
            contains(
              'Reconnect budget cannot fit the next backoff for '
              'wss://test.relay.com; stopping before attempt 1',
            ),
          );
        },
      );

      test('an explicit deadline overrides the reconnect budget', () async {
        mockFactory.shouldFail = true;
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            maxReconnectAttempts: 10,
            baseReconnectDelay: Duration(milliseconds: 10),
            maxReconnectDelay: Duration(milliseconds: 100),
            connectionTimeout: Duration(milliseconds: 500),
            reconnectBudget: Duration(seconds: 1),
          ),
        );
        addTearDown(boundedManager.dispose);

        expect(
          await boundedManager.send(
            'test',
            deadline: DateTime.now().add(const Duration(milliseconds: 25)),
          ),
          isFalse,
        );
        expect(boundedManager.reconnectAttempts, lessThan(10));
      });

      test('reconnect budget bounds a pending handshake', () async {
        final readyGate = Completer<void>();
        mockFactory.readyGate = readyGate;
        final boundedManager = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            maxReconnectAttempts: 10,
            baseReconnectDelay: Duration(milliseconds: 1),
            maxReconnectDelay: Duration(milliseconds: 1),
            connectionTimeout: Duration(seconds: 1),
            closeTimeout: Duration(milliseconds: 5),
            // Must outlast the 1ms backoff before the only dial: an overshoot
            // there exits the loop without dialling at all.
            reconnectBudget: Duration(milliseconds: 200),
          ),
        );
        addTearDown(boundedManager.dispose);

        expect(await boundedManager.send('test'), isFalse);
        expect(boundedManager.state, ConnectionState.disconnected);
        expect(mockFactory.createdChannels, hasLength(1));

        readyGate.complete();
        await Future<void>.delayed(Duration.zero);
        expect(boundedManager.state, ConnectionState.disconnected);
        expect(mockFactory.lastChannel!.isClosed, isTrue);
      });

      test('send reconnects when disconnected', () async {
        // Start disconnected
        expect(manager.state, equals(ConnectionState.disconnected));

        final result = await manager.send('["REQ", "sub1", {}]');

        expect(result, isTrue);
        expect(manager.state, equals(ConnectionState.connected));
        expect(mockFactory.createdChannels.length, equals(1));
        expect(
          mockFactory.lastChannel!.sentMessages,
          contains('["REQ", "sub1", {}]'),
        );
      });

      test('send waits when connecting', () async {
        // Start a connection
        final connectFuture = manager.connect();

        // Immediately try to send
        final sendFuture = manager.send('["REQ", "sub1", {}]');

        // Both should complete successfully
        await connectFuture;
        final result = await sendFuture;

        expect(result, isTrue);
        expect(mockFactory.createdChannels.length, equals(1));
      });

      test('send fails after max reconnect attempts', () async {
        mockFactory.shouldFail = true;

        final result = await manager.send('test');

        expect(result, isFalse);
        expect(manager.reconnectAttempts, equals(3));
        expect(
          logMessages.any((m) => m.contains('Max reconnect attempts')),
          isTrue,
        );
      });

      test('send with skipReconnect returns false when disconnected', () async {
        // Manager starts disconnected — skipReconnect should return
        // false immediately without attempting to create a connection.
        final result = await manager.send('test', skipReconnect: true);

        expect(result, isFalse);
        expect(mockFactory.createdChannels, isEmpty);
        expect(logMessages.any((m) => m.contains('skipReconnect')), isTrue);
      });

      test(
        'sendJson with skipReconnect returns false when disconnected',
        () async {
          final result = await manager.sendJson([
            'REQ',
            'sub1',
            {},
          ], skipReconnect: true);

          expect(result, isFalse);
          expect(mockFactory.createdChannels, isEmpty);
        },
      );

      test('sendJson reconnects when disconnected', () async {
        final result = await manager.sendJson(['REQ', 'sub1', {}]);

        expect(result, isTrue);
        expect(manager.state, equals(ConnectionState.connected));
      });

      test('concurrent sends do not start competing handshakes', () async {
        final readyGate = Completer<void>();
        final createdSignal = Completer<void>();
        mockFactory.readyGate = readyGate;
        mockFactory.createdSignal = createdSignal;
        final reconnecting = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: mockFactory,
          logger: logMessages.add,
          config: const WebSocketConfig(
            baseReconnectDelay: Duration(milliseconds: 1),
            connectionTimeout: Duration(milliseconds: 100),
            reconnectBudget: Duration(milliseconds: 200),
          ),
        );
        addTearDown(reconnecting.dispose);

        final first = reconnecting.send('first');
        final second = reconnecting.send('second');
        await createdSignal.future;
        await Future<void>.delayed(Duration.zero);

        expect(mockFactory.createdChannels, hasLength(1));
        readyGate.complete();
        expect(await first, isTrue);
        expect(await second, isTrue);
      });

      test('resetReconnection clears attempt counter', () async {
        mockFactory.shouldFail = true;
        await manager.send('test');

        manager.resetReconnection();

        expect(manager.reconnectAttempts, equals(0));
      });

      test('reconnect forces immediate reconnection', () async {
        await manager.connect();
        final firstChannel = mockFactory.lastChannel;

        await manager.reconnect();

        expect(mockFactory.createdChannels.length, equals(2));
        expect(mockFactory.lastChannel, isNot(equals(firstChannel)));
        expect(manager.isConnected, isTrue);
      });

      test('a failed reconnect does not leave the heartbeat armed', () async {
        await countingPeriodicTimers((armed) async {
          final factory = MockWebSocketChannelFactory();
          final reconnecting = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: factory,
            logger: logMessages.add,
            config: const WebSocketConfig(idleTimeout: Duration(seconds: 90)),
          );

          expect(await reconnecting.connect(), isTrue);
          expect(armed(), equals(1), reason: 'the connect arms the heartbeat');

          // A relay that has gone quiet gets force-reconnected, and on a bad
          // network that reconnect is the one most likely to fail.
          factory.shouldFail = true;
          expect(await reconnecting.reconnect(), isFalse);

          expect(
            armed(),
            isZero,
            reason: 'the old heartbeat has no connection left to beat on',
          );

          await reconnecting.dispose();
        });
      });

      test('does not reconnect after explicit disconnect', () async {
        await manager.connect();
        await manager.disconnect();

        // send should fail without reconnecting after explicit disconnect
        final result = await manager.send('test');

        expect(result, isFalse);
        expect(mockFactory.createdChannels.length, equals(1));
      });
    });

    group('error handling', () {
      test('emits errors on stream error', () async {
        await manager.connect();

        final errors = <String>[];
        manager.errorStream.listen(errors.add);

        mockFactory.lastChannel!.simulateError('Test error');
        await Future.delayed(Duration.zero);

        expect(errors, isNotEmpty);
      });

      test('disconnects on stream error', () async {
        await manager.connect();

        mockFactory.lastChannel!.simulateError('Test error');
        await Future.delayed(const Duration(milliseconds: 10));

        // Should be disconnected (no automatic reconnect)
        expect(manager.state, equals(ConnectionState.disconnected));
      });
    });

    group('dispose', () {
      test('cleans up resources', () async {
        await manager.connect();

        await manager.dispose();

        expect(manager.state, equals(ConnectionState.disconnected));
        expect(mockFactory.lastChannel!.isClosed, isTrue);
      });

      test('closes streams', () async {
        await manager.connect();

        var stateStreamClosed = false;
        manager.stateStream.listen(
          (_) {},
          onDone: () => stateStreamClosed = true,
        );

        await manager.dispose();
        await Future.delayed(Duration.zero);

        expect(stateStreamClosed, isTrue);
      });

      // A connect that is already in flight when dispose runs would otherwise
      // finish onto a manager nobody holds a reference to any more, arming a
      // heartbeat `Timer.periodic` on a socket nothing can ever close (#7367).
      // The reconnect here is only how the connect gets parked; what refuses
      // on resume is _doConnect's own guard, not reconnect's entry guard.
      test('a connect in flight when dispose runs opens no socket', () async {
        await manager.connect();
        final closeGate = mockFactory.lastChannel!.blockClose();

        // Parks inside reconnect's own close of the old channel.
        final reconnecting = manager.reconnect();
        await Future<void>.delayed(Duration.zero);

        // The owner tears the manager down while the reconnect is parked.
        await manager.dispose();
        closeGate.complete();

        expect(await reconnecting, isFalse);
        expect(
          mockFactory.createdChannels,
          hasLength(1),
          reason: 'a disposed manager must not open another socket',
        );
        expect(manager.state, equals(ConnectionState.disconnected));
      });

      test('reconnect() cancelled by disconnect() while close is pending opens '
          'no socket', () async {
        await manager.connect();
        final closeGate = mockFactory.lastChannel!.blockClose();

        // Parks inside reconnect()'s close of the old channel.
        final reconnecting = manager.reconnect();
        await Future<void>.delayed(Duration.zero);

        await manager.disconnect();
        closeGate.complete();

        expect(await reconnecting, isFalse);
        expect(
          mockFactory.createdChannels,
          hasLength(1),
          reason: 'a reconnect cancelled by disconnect() must not dial again',
        );
        expect(manager.state, equals(ConnectionState.disconnected));
      });

      test('reconnect() superseded by connect() while close is pending does '
          'not overwrite the replacement socket', () async {
        await manager.connect();
        final closeGate = mockFactory.lastChannel!.blockClose();

        // Parks inside reconnect()'s close of Socket 1 with state disconnected.
        final reconnecting = manager.reconnect();
        await Future<void>.delayed(Duration.zero);

        // Concurrent connect() opens Socket 2 while Socket 1 is still closing.
        expect(await manager.connect(), isTrue);
        expect(mockFactory.createdChannels, hasLength(2));
        final replacement = mockFactory.lastChannel!;

        closeGate.complete();

        expect(await reconnecting, isFalse);
        expect(
          mockFactory.createdChannels,
          hasLength(2),
          reason: 'a superseded reconnect() must not dial a third socket',
        );
        expect(replacement.isClosed, isFalse);
        expect(manager.state, equals(ConnectionState.connected));

        final received = <dynamic>[];
        manager.messageStream.listen(received.add);
        replacement.simulateMessage('replacement alive');
        await Future<void>.delayed(Duration.zero);
        expect(received, equals(['replacement alive']));
      });

      test(
        'a handshake superseded by a newer connect is not adopted',
        () async {
          final gate = Completer<void>();
          mockFactory.readyGate = gate;

          final superseded = manager.connect();
          await Future<void>.delayed(Duration.zero);
          final supersededChannel = mockFactory.lastChannel!;

          // A newer connect lands while the first handshake is still parked,
          // and takes ownership of the manager.
          mockFactory.readyGate = null;
          expect(await manager.reconnect(), isTrue);
          expect(mockFactory.createdChannels, hasLength(2));
          final owner = mockFactory.lastChannel!;

          gate.complete();

          expect(
            await superseded,
            isFalse,
            reason: 'the newer connect owns the manager now',
          );

          // Adopting the stale channel would repoint the message subscription
          // at a socket nobody is writing to.
          final received = <dynamic>[];
          manager.messageStream.listen(received.add);
          owner.simulateMessage('still listening to the live socket');
          await Future<void>.delayed(Duration.zero);

          expect(received, equals(['still listening to the live socket']));
          expect(supersededChannel.isClosed, isTrue);
        },
      );

      test(
        'a superseded handshake timeout does not disconnect its replacement',
        () async {
          final gate = Completer<void>();
          mockFactory.readyGate = gate;
          final racing = WebSocketConnectionManager(
            url: 'wss://test.relay.com',
            channelFactory: mockFactory,
            logger: logMessages.add,
            config: const WebSocketConfig(
              connectionTimeout: Duration(milliseconds: 30),
            ),
          );
          addTearDown(racing.dispose);
          final errors = <String>[];
          racing.errorStream.listen(errors.add);

          final superseded = racing.connect();
          await Future<void>.delayed(Duration.zero);
          final oldChannel = mockFactory.lastChannel!;

          mockFactory.readyGate = null;
          expect(await racing.reconnect(), isTrue);
          final replacement = mockFactory.lastChannel!;
          expect(replacement, isNot(same(oldChannel)));

          expect(await superseded, isFalse);
          expect(racing.state, ConnectionState.connected);
          expect(racing.isConnected, isTrue);
          expect(replacement.isClosed, isFalse);
          expect(errors, isEmpty);
        },
      );

      test('a handshake that completes after dispose closes its own '
          'socket', () async {
        final factory = MockWebSocketChannelFactory();
        final gate = Completer<void>();
        factory.readyGate = gate;
        final racing = WebSocketConnectionManager(
          url: 'wss://test.relay.com',
          channelFactory: factory,
          logger: logMessages.add,
        );

        final connecting = racing.connect();
        await Future<void>.delayed(Duration.zero);
        final orphan = factory.lastChannel!;

        await racing.dispose();
        gate.complete();

        expect(
          await connecting,
          isFalse,
          reason: 'the handshake has no owner left to hand the socket to',
        );
        expect(orphan.isClosed, isTrue);
        expect(
          racing.state,
          isNot(equals(ConnectionState.connected)),
          reason: 'reaching connected is what arms the heartbeat timer',
        );
      });
    });
  });
}

/// Factory that creates channels with a custom ready future (e.g. one that
/// never completes, for testing connection timeout).
class _SlowReadyFactory implements WebSocketChannelFactory {
  _SlowReadyFactory(this._readyFuture);

  final Future<void> _readyFuture;

  @override
  WebSocketChannel create(Uri uri) {
    return MockWebSocketChannel(readyFuture: _readyFuture);
  }
}
