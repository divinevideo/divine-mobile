// ABOUTME: Covers how RelayManager redials a relay that stays down.
// ABOUTME: Uses the real RelayPool with relays whose reachability is scripted.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:test/test.dart';

const _divine = 'wss://divine.example.com';
const _other = 'wss://other.example.com';

/// The relay servers behind the sockets: which ones accept a connection, and
/// when each was dialled.
class _Servers {
  final unreachable = <String>{};
  final dropsAfterAccepting = <String>{};
  final _dials = <String, List<DateTime>>{};
  final _requests = <String, List<String>>{};

  List<DateTime> dialsTo(String url) => _dials.putIfAbsent(url, () => []);

  /// Ids of the subscriptions [url] was sent.
  List<String> requestsTo(String url) => _requests.putIfAbsent(url, () => []);
}

class _Relay extends RelayBase {
  _Relay(String url, this._servers) : super(url, RelayStatus(url));

  final _Servers _servers;

  void _report(int connected) {
    relayStatus.connected = connected;
    (relayStatusCallback as void Function()?)?.call();
  }

  void drop() => _report(ClientConnected.disconnect);

  void startHandshake() => _report(ClientConnected.connecting);

  @override
  Future<bool> doConnect() async {
    _servers.dialsTo(url).add(clock.now());
    if (_servers.unreachable.contains(url)) {
      _report(ClientConnected.disconnect);
      return false;
    }
    _report(ClientConnected.connected);
    if (_servers.dropsAfterAccepting.contains(url)) {
      Timer(const Duration(seconds: 1), drop);
    }
    return true;
  }

  @override
  Future<void> disconnect() async => drop();

  @override
  Future<bool> send(
    List<dynamic> message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (relayStatus.connected != ClientConnected.connected) return false;
    if (message case ['REQ', final String id, ...]) {
      _servers.requestsTo(url).add(id);
    }
    return true;
  }
}

void main() {
  group('RelayManager redial', () {
    late _Servers servers;
    late bool offline;
    late Future<bool> Function() canRedial;

    setUp(() {
      servers = _Servers();
      offline = false;
      canRedial = () async => !offline;
    });

    /// Runs [body] on fake time against a manager connected to [_divine] and
    /// [_other].
    void withConnectedManager(
      void Function(FakeAsync async, RelayManager manager, RelayPool pool) body,
    ) {
      fakeAsync((async) {
        final nostr = Nostr(
          LocalNostrSigner('01'.padLeft(64, '0')),
          [],
          (url) => _Relay(url, servers),
        );
        final manager = RelayManager(
          config: RelayManagerConfig(
            defaultRelayUrl: _divine,
            canRedial: () => canRedial(),
          ),
          relayPool: nostr.relayPool,
          relayFactory: (url) => _Relay(url, servers),
        );
        unawaited(manager.initialize());
        async.flushMicrotasks();
        unawaited(manager.addRelay(_other));
        async.flushMicrotasks();
        expect(manager.connectedRelays, [_divine, _other]);

        body(async, manager, nostr.relayPool);

        unawaited(manager.dispose());
        nostr.close();
        async.flushMicrotasks();
      });
    }

    void goDown(RelayPool pool, String url) {
      servers.unreachable.add(url);
      servers.dialsTo(url).clear();
      (pool.getRelay(url)! as _Relay).drop();
    }

    /// The waits before each dial to [url], counted from [start].
    List<Duration> waits(String url, DateTime start) {
      var previous = start;
      return [
        for (final dial in servers.dialsTo(url))
          () {
            final wait = dial.difference(previous);
            previous = dial;
            return wait;
          }(),
      ];
    }

    Matcher about(Duration delay) => allOf(
      greaterThanOrEqualTo(delay * 0.8),
      lessThanOrEqualTo(delay * 1.2),
    );

    test('reconnects a relay that comes back while another one stays '
        'connected', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        async.elapse(const Duration(seconds: 23));
        expect(manager.connectedRelays, [_other]);

        servers.unreachable.remove(_divine);
        async.elapse(const Duration(minutes: 1));

        expect(manager.connectedRelays, [_divine, _other]);
      });
    });

    test('retries a relay that was unreachable from the start', () {
      withConnectedManager((async, manager, pool) {
        const late = 'wss://late.example.com';
        servers.unreachable.add(late);
        unawaited(manager.addRelay(late));
        async.flushMicrotasks();
        expect(manager.isRelayConnected(late), isFalse);

        servers.unreachable.remove(late);
        async.elapse(const Duration(minutes: 1));

        expect(manager.isRelayConnected(late), isTrue);
      });
    });

    test('a relay that something else reconnects between two redials gets its '
        'live subscriptions again', () {
      withConnectedManager((async, manager, pool) {
        List<Map<String, dynamic>> kind(int kind) => [
          {
            'kinds': [kind],
          },
        ];
        pool.subscribe(kind(1059), (_) {}, id: 'messages');
        async.elapse(const Duration(seconds: 10));
        goDown(pool, _divine);
        async.elapse(const Duration(seconds: 40));
        expect(servers.dialsTo(_divine), hasLength(1));

        servers.unreachable.remove(_divine);
        servers.requestsTo(_divine).clear();
        // The pool reconnects a relay that a new subscription hears nothing
        // from, long before the next redial.
        pool.subscribe(kind(34236), (_) {}, id: 'feed');
        async.elapse(const Duration(seconds: 10));

        expect(manager.isRelayConnected(_divine), isTrue);
        expect(
          servers.requestsTo(_divine),
          unorderedEquals(['messages', 'feed']),
        );
      });
    });

    test('waits longer after each failure, up to five minutes', () {
      withConnectedManager((async, manager, pool) {
        final start = clock.now();
        goDown(pool, _divine);
        async.elapse(const Duration(minutes: 30));

        expect(waits(_divine, start).take(7), [
          about(const Duration(seconds: 30)),
          about(const Duration(minutes: 1)),
          about(const Duration(minutes: 2)),
          about(const Duration(minutes: 4)),
          about(const Duration(minutes: 5)),
          about(const Duration(minutes: 5)),
          about(const Duration(minutes: 5)),
        ]);
      });
    });

    test('spreads the retries so clients do not redial in step', () {
      final firstWaits = <Duration>{};
      for (var client = 0; client < 5; client++) {
        servers = _Servers();
        withConnectedManager((async, manager, pool) {
          final start = clock.now();
          goDown(pool, _divine);
          async.elapse(const Duration(seconds: 40));
          firstWaits.add(waits(_divine, start).first);
        });
      }

      expect(firstWaits.length, greaterThan(1));
    });

    test('a relay that has been dead for long does not slow down another '
        'one', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _other);
        async.elapse(const Duration(hours: 1));

        goDown(pool, _divine);
        servers.unreachable.remove(_divine);
        async.elapse(const Duration(seconds: 36));

        expect(manager.connectedRelays, [_divine]);
      });
    });

    test('a relay that drops every connection at once keeps its longer '
        'waits', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        servers.unreachable.remove(_divine);
        servers.dropsAfterAccepting.add(_divine);
        async.elapse(const Duration(hours: 1));

        // 4 dials while the waits grow, then one every 4 to 6 minutes. This
        // relay has no quick attempts of its own, unlike the SDK's.
        expect(servers.dialsTo(_divine).length, inInclusiveRange(12, 18));
      });
    });

    test('a connection that lasted starts the waits over', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        async.elapse(const Duration(hours: 1));
        servers.unreachable.remove(_divine);
        async.elapse(const Duration(minutes: 10));
        expect(manager.isRelayConnected(_divine), isTrue);

        final start = clock.now();
        goDown(pool, _divine);
        async.elapse(const Duration(minutes: 1));

        expect(
          waits(_divine, start).first,
          about(const Duration(seconds: 30)),
        );
      });
    });

    final requestedReconnects =
        <String, Future<Object> Function(RelayManager manager)>{
          'a reconnect of every relay': (manager) =>
              manager.forceReconnectAll(),
          'a reconnect of that relay': (manager) =>
              manager.reconnectRelay(_divine),
        };
    for (final MapEntry(key: name, value: reconnect)
        in requestedReconnects.entries) {
      test('$name starts the waits over', () {
        withConnectedManager((async, manager, pool) {
          goDown(pool, _divine);
          async.elapse(const Duration(hours: 1));

          unawaited(reconnect(manager));
          async.flushMicrotasks();
          servers.dialsTo(_divine).clear();
          final start = clock.now();
          async.elapse(const Duration(minutes: 1));

          expect(
            waits(_divine, start).first,
            about(const Duration(seconds: 30)),
          );
        });
      });
    }

    test('stops in the background and starts again in the foreground', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        manager.suspendIdleRelayConnections();
        async.elapse(const Duration(hours: 1));
        expect(servers.dialsTo(_divine), isEmpty);

        manager.resumeIdleRelayConnections();
        async.elapse(const Duration(seconds: 36));

        expect(servers.dialsTo(_divine), hasLength(1));
      });
    });

    test('a relay that drops in the background is not redialled there', () {
      withConnectedManager((async, manager, pool) {
        manager.suspendIdleRelayConnections();
        goDown(pool, _divine);
        async.elapse(const Duration(hours: 1));

        expect(servers.dialsTo(_divine), isEmpty);
      });
    });

    test('does not dial while the device is offline, nor count the time '
        'against the relay', () {
      withConnectedManager((async, manager, pool) {
        offline = true;
        goDown(pool, _divine);
        async.elapse(const Duration(hours: 1));
        expect(servers.dialsTo(_divine), isEmpty);

        offline = false;
        async.elapse(const Duration(seconds: 36));

        expect(servers.dialsTo(_divine), hasLength(1));
      });
    });

    test('leaves a relay alone that reconnected while the app was asked', () {
      withConnectedManager((async, manager, pool) {
        final answer = Completer<bool>();
        canRedial = () => answer.future;
        goDown(pool, _divine);
        async.elapse(const Duration(seconds: 36));

        servers.unreachable.clear();
        unawaited(manager.reconnectRelay(_divine));
        async.flushMicrotasks();
        final socket = pool.getRelay(_divine);
        answer.complete(true);
        async.flushMicrotasks();

        expect(pool.getRelay(_divine), same(socket));
        expect(manager.isRelayConnected(_divine), isTrue);
      });
    });

    test('leaves a handshake that is already running alone', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        async.flushMicrotasks();
        final socket = pool.getRelay(_divine)! as _Relay..startHandshake();
        async.elapse(const Duration(seconds: 36));

        expect(servers.dialsTo(_divine), isEmpty);
        expect(pool.getRelay(_divine), same(socket));

        socket.drop();
        async.elapse(const Duration(minutes: 2));
        expect(servers.dialsTo(_divine), isNotEmpty);
      });
    });

    test('stops when the relay is removed', () {
      withConnectedManager((async, manager, pool) {
        goDown(pool, _divine);
        unawaited(manager.removeRelay(_divine, source: RelayRemoveSource.user));
        async.elapse(const Duration(hours: 1));

        expect(servers.dialsTo(_divine), isEmpty);
      });
    });

    test('leaves no timer behind after dispose', () {
      withConnectedManager((async, manager, pool) {
        final before = async.nonPeriodicTimerCount;
        goDown(pool, _divine);
        async.flushMicrotasks();
        expect(async.nonPeriodicTimerCount, before + 1);

        unawaited(manager.dispose());
        async.flushMicrotasks();

        expect(async.nonPeriodicTimerCount, before);
      });
    });
  });
}
