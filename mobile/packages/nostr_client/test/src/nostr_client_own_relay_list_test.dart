import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';
import 'package:unified_logger/unified_logger.dart';

const _key = '5ee1c8000ab28edd64d74a7d951ac2dd559814887b1b9e1ac7c5f89e96125c12';
const _divine = 'wss://divine.example';

/// The relay on the user's published list that holds their newest versions.
const _own = 'wss://own.example';
const _second = 'wss://second.example';
const _t0 = 1700000000;

const int _contactList = EventKind.contactList;
const _muteList = 10000;

final String _pubkey = getPublicKey(_key);

Event _version(int kind, String content, int createdAt) =>
    Event(_pubkey, kind, const [], content, createdAt: createdAt)..sign(_key);

/// A relay that answers after [answerAfter], over every connection opened to
/// it. One that is not [reachable] refuses the connection after [connectAfter].
class _Server {
  _Server({
    this.events = const [],
    this.answerAfter = const Duration(milliseconds: 100),
    this.connectAfter = Duration.zero,
    this.reachable = true,
  });

  final List<Event> events;
  final Duration answerAfter;
  final Duration connectAfter;
  final bool reachable;
  int reqs = 0;
}

class _Connection extends Relay {
  _Connection(String url, this.server) : super(url, RelayStatus(url));

  final _Server server;
  Completer<bool>? _handshake;

  @override
  Future<bool> doConnect() {
    final handshake = _handshake = Completer<bool>();
    relayStatus.connected = ClientConnected.connecting;
    Timer(server.connectAfter, () {
      relayStatus.connected = server.reachable
          ? ClientConnected.connected
          : ClientConnected.disconnect;
      handshake.complete(server.reachable);
    });
    return handshake.future;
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
    // Like a real connection: a send waits out a running handshake, though
    // never past its deadline.
    final wait = deadline?.difference(clock.now());
    final opened = _handshake?.future ?? Future.value(false);
    final open = wait == null
        ? await opened
        : await opened.timeout(wait, onTimeout: () => false);
    if (!open || relayStatus.connected != ClientConnected.connected) {
      return false;
    }
    if (message.first != 'REQ') return true;
    server.reqs++;
    final id = message[1] as String;
    final kinds = (message[2] as Map<String, dynamic>)['kinds'] as List;
    Timer(server.answerAfter, () {
      for (final event in server.events) {
        if (kinds.contains(event.kind)) _deliver(['EVENT', id, event.toJson()]);
      }
    });
    Timer(
      server.answerAfter + const Duration(milliseconds: 1),
      () => _deliver(['EOSE', id]),
    );
    return true;
  }

  void _deliver(List<dynamic> frame) {
    final dynamic result = onMessage!(this, frame);
    if (result is Future) unawaited(result);
  }
}

/// Divine's relay holds "old" versions and [_own] the newer ones.
Map<String, _Server> _servers({
  Duration divineAnswer = const Duration(milliseconds: 100),
  Duration ownConnect = Duration.zero,
}) => {
  _divine: _Server(
    answerAfter: divineAnswer,
    events: [
      _version(_contactList, 'old', _t0),
      _version(_muteList, 'old', _t0),
    ],
  ),
  _own: _Server(
    connectAfter: ownConnect,
    events: [
      _version(_contactList, 'newer', _t0 + 100),
      _version(_muteList, 'newer', _t0 + 100),
    ],
  ),
};

NostrClient _client(
  FakeAsync async,
  Map<String, _Server> servers, {
  Future<List<String>?> Function()? lookUp,
  List<String> configured = const [_divine],
  List<String> removed = const [],
  bool initialized = true,
}) {
  Relay connection(String url) {
    // The pool names a temp relay with a trailing slash.
    final bare = url.replaceFirst(RegExp(r'/$'), '');
    return _Connection(url, servers[bare]!);
  }

  final nostr = Nostr(LocalNostrSigner(_key), [], connection);
  unawaited(nostr.refreshPublicKey());
  final storage = InMemoryRelayStorage([...configured], [...removed]);
  final manager = RelayManager(
    config: RelayManagerConfig(defaultRelayUrl: _divine, storage: storage),
    relayPool: nostr.relayPool,
    relayFactory: connection,
  );
  final client = NostrClient.forTesting(nostr: nostr, relayManager: manager);
  if (lookUp != null) client.ownRelayList = (pubkey: _pubkey, lookUp: lookUp);
  if (initialized) unawaited(manager.initialize());
  async.elapse(const Duration(milliseconds: 1));
  return client;
}

typedef _Read = ({List<Event> events, bool timedOut, bool noRelays});

/// Runs [future] to its end on the fake clock and returns its value.
T _settle<T>(
  FakeAsync async,
  Future<T> future, {
  Duration within = const Duration(seconds: 60),
}) {
  T? result;
  unawaited(future.then((value) => result = value));
  async.elapse(within);
  expect(result, isNotNull, reason: 'not finished within $within');
  return result as T;
}

String? _content(CurrentVersionRead read) =>
    read is CurrentVersionFound ? read.event.content : null;

/// The read a repository builds its next contact list on.
Future<_Read> _readContactList(NostrClient client, {bool strict = true}) =>
    client.queryEventsDetailed(
      [
        Filter(authors: [_pubkey], kinds: const [_contactList]),
      ],
      useCache: false,
      requireAllRelaysSettled: strict,
    );

void main() {
  Future<List<String>?> ownList() async => const [_own];

  group('NostrClient.ownRelayList (#12788)', () {
    group('readCurrentVersion', () {
      Future<CurrentVersionRead> read(NostrClient client) =>
          client.readCurrentVersion(kind: _muteList, pubkey: _pubkey);

      test('keeps saved relays when discovery adds one before startup', () {
        fakeAsync((async) {
          final servers = _servers()..[_second] = _Server();
          final client = _client(
            async,
            servers,
            configured: const [_own],
            lookUp: () async => const [_second],
            initialized: false,
          );
          _settle(async, client.addRelays(const [_second]));
          unawaited(client.initialize());
          async.elapse(const Duration(seconds: 1));

          expect(_content(_settle(async, read(client))), equals('newer'));
        });
      });

      test('finds the version only a relay on the list holds', () {
        fakeAsync((async) {
          final client = _client(async, _servers(), lookUp: ownList);

          expect(_content(_settle(async, read(client))), equals('newer'));
        });
      });

      test('waits for the lookup before it asks any relay', () {
        fakeAsync((async) {
          final servers = _servers();
          final lookup = Completer<List<String>?>();
          final client = _client(async, servers, lookUp: () => lookup.future);
          final result = read(client);
          async.elapse(const Duration(seconds: 3));
          expect(servers[_divine]!.reqs, isZero);

          lookup.complete(const [_own]);

          expect(_content(_settle(async, result)), equals('newer'));
        });
      });

      for (final (name, lookUp) in <(String, Future<List<String>?> Function())>[
        ('fails', () async => null),
        ('throws', () => Future.error(StateError('no lookup'))),
        ('never ends', () => Completer<List<String>?>().future),
      ]) {
        test('reports failure without asking a relay when the lookup '
            '$name', () {
          fakeAsync((async) {
            final servers = _servers();
            final client = _client(async, servers, lookUp: lookUp);

            final result = _settle(
              async,
              read(client),
              within: const Duration(seconds: 13),
            );

            expect(
              result,
              isA<CurrentVersionFailed>()
                  .having((r) => r.noRelay, 'noRelay', isTrue)
                  .having((r) => r.answeredRelays, 'answeredRelays', isEmpty),
            );
            expect(servers[_divine]!.reqs, isZero);
          });
        });
      }

      test('reports failure and adds no relay before the saved relays are '
          'loaded', () {
        fakeAsync((async) {
          final servers = _servers();
          final client = _client(
            async,
            servers,
            lookUp: ownList,
            initialized: false,
          );

          final result = _settle(async, read(client));

          expect(
            result,
            isA<CurrentVersionFailed>().having(
              (r) => r.noRelay,
              'noRelay',
              isTrue,
            ),
          );
          expect(client.configuredRelays, isEmpty);
          expect(servers[_own]!.reqs, isZero);
        });
      });

      test('reads from the pool when the user has no list', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(),
            lookUp: () async => const [],
          );

          expect(_content(_settle(async, read(client))), equals('old'));
        });
      });

      test('does not look the list up for another author', () {
        fakeAsync((async) {
          final other = getPublicKey(
            '6b911fd37cdf5c81d4c0adb1ab7fa822ed253ab0ad9aa18d77257c88b29b718e',
          );
          var lookups = 0;
          final client = _client(
            async,
            _servers(),
            lookUp: () async {
              lookups++;
              return null;
            },
          );

          final result = _settle(
            async,
            client.readCurrentVersion(kind: _muteList, pubkey: other),
          );

          expect(result, isA<CurrentVersionAbsent>());
          expect(lookups, isZero);
        });
      });

      test('leaves out a relay the user removed', () {
        fakeAsync((async) {
          final servers = _servers();
          final client = _client(
            async,
            servers,
            lookUp: ownList,
            removed: const [_own],
          );

          expect(_content(_settle(async, read(client))), equals('old'));
          expect(servers[_own]!.reqs, isZero);
        });
      });

      test('asks a relay that joins while it reads', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(divineAnswer: const Duration(seconds: 1)),
          );
          final result = read(client);
          async.elapse(const Duration(milliseconds: 500));
          unawaited(client.addRelays(const [_own]));

          expect(_content(_settle(async, result)), equals('newer'));
        });
      });

      test('fails when another relay joins while it asks again', () {
        fakeAsync((async) {
          final servers = _servers(divineAnswer: const Duration(seconds: 1))
            ..[_second] = _Server();
          final client = _client(async, servers);
          final result = read(client);
          async.elapse(const Duration(milliseconds: 500));
          unawaited(client.addRelays(const [_own]));
          async.elapse(const Duration(seconds: 1));
          unawaited(client.addRelays(const [_second]));

          expect(
            _settle(async, result),
            isA<CurrentVersionFailed>().having(
              (r) => r.unansweredRelays,
              'unansweredRelays',
              equals([_second]),
            ),
          );
        });
      });
    });

    group('queryEventsDetailed', () {
      Iterable<String> contents(_Read read) =>
          read.events.map((e) => e.content);

      test('asks a relay on the list once it is connected', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(ownConnect: const Duration(seconds: 3)),
            lookUp: ownList,
          );

          final result = _settle(async, _readContactList(client));

          expect(contents(result), contains('newer'));
          expect(result.timedOut, isFalse);
        });
      });

      test('waits for a relay that was already connecting', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(ownConnect: const Duration(seconds: 8)),
            lookUp: ownList,
          );
          unawaited(client.addRelays(const [_own]));
          async.elapse(const Duration(seconds: 1));

          final result = _settle(async, _readContactList(client));

          expect(contents(result), contains('newer'));
          expect(result.timedOut, isFalse);
        });
      });

      test('returns what the pool holds but as unfinished when the lookup '
          'fails', () {
        fakeAsync((async) {
          final client = _client(async, _servers(), lookUp: () async => null);

          final result = _settle(async, _readContactList(client));

          expect(contents(result), equals(['old']));
          expect(result.timedOut, isTrue);
        });
      });

      test('is unfinished while a relay on the list is still connecting', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(ownConnect: const Duration(minutes: 1)),
            lookUp: ownList,
          );

          final result = _settle(
            async,
            _readContactList(client),
            within: const Duration(seconds: 20),
          );

          expect(result.timedOut, isTrue);
        });
      });

      test('goes on without a relay that could not be reached', () {
        fakeAsync((async) {
          final servers = _servers()
            ..[_own] = _Server(
              reachable: false,
              connectAfter: const Duration(seconds: 5),
            );
          final client = _client(async, servers, lookUp: ownList);
          final first = _settle(
            async,
            _readContactList(client),
            within: const Duration(seconds: 6),
          );
          expect(first.timedOut, isFalse);

          final next = _settle(
            async,
            _readContactList(client),
            within: const Duration(seconds: 1),
          );

          expect(next.timedOut, isFalse);
          expect(contents(next), equals(['old']));
        });
      });

      test('goes on without a relay that never answers the connection', () {
        fakeAsync((async) {
          // A real attempt runs out after 10 s and takes up to 2 s to close.
          final servers = _servers()
            ..[_own] = _Server(
              reachable: false,
              connectAfter: const Duration(seconds: 12),
            );
          final client = _client(async, servers, lookUp: ownList);

          final result = _settle(async, _readContactList(client));

          expect(result.timedOut, isFalse);
          expect(contents(result), equals(['old']));
        });
      });

      test('waits out an indexer that uses its full 10 seconds', () {
        fakeAsync((async) {
          final lookup = Completer<List<String>?>();
          Timer(
            const Duration(seconds: 11),
            () => lookup.complete(const [_own]),
          );
          final client = _client(
            async,
            _servers(),
            lookUp: () => lookup.future,
          );

          final result = _settle(async, _readContactList(client));

          expect(contents(result), contains('newer'));
          expect(result.timedOut, isFalse);
        });
      });

      test('gives the relays their full time after a slow lookup', () {
        fakeAsync((async) {
          final lookup = Completer<List<String>?>();
          Timer(
            const Duration(seconds: 9),
            () => lookup.complete(const [_own]),
          );
          final client = _client(
            async,
            _servers(ownConnect: const Duration(seconds: 9)),
            lookUp: () => lookup.future,
          );

          final result = _settle(async, _readContactList(client));

          expect(contents(result), contains('newer'));
          expect(result.timedOut, isFalse);
        });
      });

      test('ends at once when its scope ends during the lookup', () {
        fakeAsync((async) {
          final logs = LogCaptureService();
          unawaited(logs.clearAllLogs());
          final client = _client(
            async,
            _servers(),
            lookUp: () => Completer<List<String>?>().future,
          );
          final scope = ReadScope();
          final result = scope.run(() => _readContactList(client));
          async.elapse(const Duration(seconds: 1));

          scope.end();
          final read = _settle(
            async,
            result,
            within: const Duration(milliseconds: 1),
          );

          expect(read.timedOut, isTrue);
          expect(
            logs.getRecentLogs().map((entry) => entry.message),
            isNot(contains(contains('could not be looked up'))),
          );
        });
      });

      test('does not look the list up for a read that only shows what it '
          'finds', () {
        fakeAsync((async) {
          var lookups = 0;
          final client = _client(
            async,
            _servers(),
            lookUp: () async {
              lookups++;
              return null;
            },
          );

          final result = _settle(
            async,
            NostrClient.readForDisplay(() => _readContactList(client)),
          );

          expect(lookups, isZero);
          expect(contents(result), equals(['old']));
          expect(result.timedOut, isFalse);
        });
      });

      test('reads again when a relay joins while it reads', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(divineAnswer: const Duration(seconds: 1)),
            lookUp: () async => const [],
          );
          final result = _readContactList(client);
          async.elapse(const Duration(milliseconds: 500));
          unawaited(client.addRelays(const [_own]));

          final read = _settle(async, result);

          expect(contents(read), contains('newer'));
          expect(read.timedOut, isFalse);
        });
      });

      test('returns only the newest version for a limit of one when a relay '
          'joins while it reads', () {
        fakeAsync((async) {
          final client = _client(
            async,
            _servers(divineAnswer: const Duration(seconds: 1)),
            lookUp: () async => const [],
          );
          final result = client.queryEventsDetailed(
            [
              Filter(authors: [_pubkey], kinds: const [_contactList], limit: 1),
            ],
            useCache: false,
            requireAllRelaysSettled: true,
          );
          async.elapse(const Duration(milliseconds: 500));
          unawaited(client.addRelays(const [_own]));

          expect(contents(_settle(async, result)), ['newer']);
        });
      });

      test('is unfinished when relays keep joining', () {
        fakeAsync((async) {
          final servers = _servers(divineAnswer: const Duration(seconds: 1))
            ..[_second] = _Server();
          final client = _client(
            async,
            servers,
            lookUp: () async => const [],
          );
          final result = _readContactList(client);
          async.elapse(const Duration(milliseconds: 500));
          unawaited(client.addRelays(const [_own]));
          async.elapse(const Duration(seconds: 1));
          unawaited(client.addRelays(const [_second]));

          expect(_settle(async, result).timedOut, isTrue);
        });
      });

      test('does not look the list up for a read that settles early, or for '
          'events that are not replaced', () {
        fakeAsync((async) {
          var lookups = 0;
          final client = _client(
            async,
            _servers(),
            lookUp: () async {
              lookups++;
              return null;
            },
          );

          final early = _settle(
            async,
            _readContactList(client, strict: false),
          );
          final notes = _settle(
            async,
            client.queryEventsDetailed(
              [
                Filter(
                  authors: [_pubkey],
                  kinds: const [EventKind.textNote],
                ),
              ],
              requireAllRelaysSettled: true,
            ),
          );

          expect(early.timedOut, isFalse);
          expect(notes.timedOut, isFalse);
          expect(lookups, isZero);
        });
      });
    });

    test('does not look the list up for a read that asks only the relays it '
        'names', () {
      fakeAsync((async) {
        var lookups = 0;
        final client = _client(
          async,
          _servers(),
          lookUp: () async {
            lookups++;
            return null;
          },
        );
        final filters = [
          Filter(authors: [_pubkey], kinds: const [_contactList]),
        ];

        final detailed = _settle(
          async,
          client.queryEventsDetailed(
            filters,
            tempRelays: const [_own],
            relayTypes: const [RelayType.temp],
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        );
        final result = _settle(
          async,
          client.readEvents(
            filters,
            tempRelays: const [_own],
            relayTypes: const [RelayType.temp],
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        );

        expect(detailed.events.map((e) => e.content), equals(['newer']));
        expect(detailed.timedOut, isFalse);
        expect(result.events.map((e) => e.content), equals(['newer']));
        expect(result.isComplete, isTrue);
        expect(lookups, isZero);
      });
    });

    test('readEvents is not complete when the lookup fails', () {
      fakeAsync((async) {
        final client = _client(async, _servers(), lookUp: () async => null);

        final result = _settle(
          async,
          client.readEvents(
            [
              Filter(authors: [_pubkey], kinds: const [_contactList]),
            ],
            useCache: false,
            requireAllRelaysSettled: true,
          ),
        );

        expect(result.events.map((e) => e.content), equals(['old']));
        expect(result.isComplete, isFalse);
      });
    });

    group('queryEventsOnFreshConnections', () {
      Future<_Read> read(NostrClient client) =>
          client.queryEventsOnFreshConnections([
            Filter(authors: [_pubkey], kinds: const [_contactList]),
          ]);

      test('requires a relay discovered only on the fresh retry', () {
        fakeAsync((async) {
          final servers = _servers()..[_own] = _Server(reachable: false);
          var first = true;
          final client = _client(
            async,
            servers,
            lookUp: () async {
              if (!first) return const [_own];
              first = false;
              return null;
            },
          );
          expect(_settle(async, _readContactList(client)).timedOut, isTrue);
          final retry = client.queryEventsOnFreshConnections(
            [
              Filter(authors: [_pubkey], kinds: const [_contactList]),
            ],
            requiredRelays: client.configuredRelays,
          );

          expect(_settle(async, retry).timedOut, isTrue);
          expect(client.configuredRelays, contains(_own));
        });
      });

      test('asks a relay on the list', () {
        fakeAsync((async) {
          final client = _client(async, _servers(), lookUp: ownList);

          final result = _settle(async, read(client));

          expect(result.events.map((e) => e.content), contains('newer'));
          expect(result.timedOut, isFalse);
        });
      });

      test('is unfinished when the lookup fails', () {
        fakeAsync((async) {
          final client = _client(async, _servers(), lookUp: () async => null);

          expect(_settle(async, read(client)).timedOut, isTrue);
        });
      });
    });
  });

  group('NostrClient.addRelays', () {
    test('puts every relay on the list before the first one connects', () {
      fakeAsync((async) {
        final servers = _servers()
          ..[_second] = _Server(
            reachable: false,
            connectAfter: const Duration(seconds: 10),
          );
        final client = _client(async, servers);

        final added = client.addRelays(const [_second, _own]);
        async.elapse(const Duration(milliseconds: 1));

        expect(client.configuredRelays, containsAll([_second, _own]));
        expect(client.connectedRelays, contains(_own));
        expect(_settle(async, added), equals(1));
      });
    });
  });
}
