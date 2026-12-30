// ABOUTME: A real NostrClient over scripted relay connections, for tests that
// ABOUTME: need its settlement rules and not a stubbed query result.

import 'dart:async';

import 'package:db_client/db_client.dart'
    show AppDatabase, AppDbClient, DbClient;
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:nostr_sdk/relay/client_connected.dart';

class _MockRelayManager extends Mock implements RelayManager {}

/// How a scripted relay behaves until a test changes it.
enum RelayBehavior {
  /// Answers every REQ and accepts every EVENT.
  answering,

  /// Takes a connection, then answers nothing.
  silent,

  /// Refuses the connection.
  unreachable,
}

/// What one relay stores and how it behaves, shared by every connection to it.
class ScriptedRelay {
  /// A relay at [url] that stores [events].
  ScriptedRelay(
    this.url, {
    List<Event> events = const [],
    this.behavior = RelayBehavior.answering,
  }) : events = [...events];

  /// The address the user's relay list holds.
  final String url;

  /// Every event the relay stores, oldest first.
  final List<Event> events;

  /// Read again for each frame, so a test can bring the relay back.
  RelayBehavior behavior;

  /// The newest Kind 0 the relay serves, or null when it has none.
  Event? get profile {
    final profiles = events.where((event) => event.kind == 0).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return profiles.lastOrNull;
  }
}

class _Connection extends Relay {
  _Connection(String url, this._relay) : super(url, RelayStatus(url));

  final ScriptedRelay? _relay;

  RelayBehavior get _behavior => _relay?.behavior ?? RelayBehavior.unreachable;

  @override
  Future<bool> doConnect() async {
    if (_behavior == RelayBehavior.unreachable) return false;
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
    if (_behavior == RelayBehavior.unreachable) return false;
    if (_behavior == RelayBehavior.silent) return true;
    switch (message) {
      case ['REQ', final String id, ...final filters]:
        final wanted = [
          for (final filter in filters)
            Filter.fromJson(filter as Map<String, dynamic>),
        ];
        _deliver([
          for (final event in _relay!.events)
            if (wanted.any((filter) => filter.checkEvent(event)))
              ['EVENT', id, event.toJson()],
          ['EOSE', id],
        ]);
      case ['EVENT', final Map<String, dynamic> json]:
        final event = Event.fromJson(json);
        _relay!.events.add(event);
        _deliver([
          ['OK', event.id, true, ''],
        ]);
    }
    return true;
  }

  /// One frame per turn of the event loop, as a socket hands them over: the
  /// pool checks an event's signature before it reads the EOSE behind it.
  void _deliver(List<List<dynamic>> frames) {
    for (final frame in frames) {
      Timer.run(() {
        final dynamic result = onMessage!(this, frame);
        if (result is Future) unawaited(result);
      });
    }
  }
}

/// A client signing with [privateKey] that can reach [relays]. The first is
/// Divine's own, which the user's list lacks when [listsDivine] is false.
/// With a [database], the client keeps an event cache in it, as the app's does.
Future<NostrClient> scriptedClient(
  String privateKey,
  List<ScriptedRelay> relays, {
  bool listsDivine = true,
  AppDatabase? database,
}) async {
  final listed = listsDivine ? relays : relays.skip(1).toList();
  ScriptedRelay? at(String url) {
    final wanted = normalizeRelayUrl(url);
    return relays
        .where((relay) => normalizeRelayUrl(relay.url) == wanted)
        .firstOrNull;
  }

  final nostr = Nostr(
    LocalNostrSigner(privateKey),
    [],
    (url) => _Connection(url, at(url)),
  );
  await nostr.refreshPublicKey();
  for (final relay in listed) {
    await nostr.relayPool.add(_Connection(relay.url, relay));
  }
  final manager = _MockRelayManager();
  List<String> connected() => [
    for (final relay in listed)
      if (relay.behavior != RelayBehavior.unreachable) relay.url,
  ];
  when(() => manager.defaultRelayUrl).thenReturn(relays.first.url);
  when(
    () => manager.configuredRelays,
  ).thenReturn([for (final relay in listed) relay.url]);
  when(() => manager.connectedRelays).thenAnswer((_) => connected());
  when(() => manager.isRelayAllowed(any())).thenReturn(true);
  when(() => manager.isUserRemovedRelay(any())).thenAnswer((_) async => false);
  when(() => manager.needsBackgroundPublishRecovery).thenReturn(false);
  when(() => manager.diagnosticsSink).thenReturn(null);
  when(manager.dispose).thenAnswer((_) async {});
  when(manager.retryDisconnectedRelays).thenAnswer((_) async {});
  return NostrClient.forTesting(
    nostr: nostr,
    relayManager: manager,
    dbClient: database == null
        ? null
        : AppDbClient(DbClient(generatedDatabase: database), database),
  );
}
