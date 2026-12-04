// ABOUTME: In-process WebSocket relay stand-in for nostr_sdk socket tests.
// ABOUTME: Counts sockets opened and closed so leaks are directly observable.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// One client socket and every frame it sent, in order.
class TestRelayConnection {
  TestRelayConnection._(this.index, this._socket);

  /// 1-based position among every socket the server has accepted.
  final int index;
  final WebSocket _socket;

  /// Every frame this socket sent, decoded.
  final messages = <List<dynamic>>[];

  /// The filters of each REQ this socket holds open, keyed by subscription id.
  final _subscriptions = <String, List<Map<String, dynamic>>>{};

  bool _open = true;

  /// The REQ frames this socket sent.
  Iterable<List<dynamic>> get reqs =>
      messages.where((message) => message.first == 'REQ');

  /// The EVENT frames this socket sent.
  Iterable<List<dynamic>> get events =>
      messages.where((message) => message.first == 'EVENT');

  void _receive(List<dynamic> message) {
    messages.add(message);
    switch (message) {
      case ['REQ', final String id, ...final filters]:
        _subscriptions[id] = filters.cast<Map<String, dynamic>>();
      case ['CLOSE', final String id]:
        _subscriptions.remove(id);
    }
  }

  /// The id of an open REQ on this socket that [event] matches, if any.
  String? _subscriptionFor(Map<String, dynamic> event) {
    if (!_open) return null;
    for (final MapEntry(:key, :value) in _subscriptions.entries) {
      if (value.any((filter) => _matches(filter, event))) return key;
    }
    return null;
  }

  static bool _matches(
    Map<String, dynamic> filter,
    Map<String, dynamic> event,
  ) {
    final createdAt = event['created_at'] as int;
    final since = filter['since'] as int?;
    if (since != null && createdAt < since) return false;
    final until = filter['until'] as int?;
    if (until != null && createdAt > until) return false;
    final kinds = filter['kinds'] as List<dynamic>?;
    if (kinds != null && !kinds.contains(event['kind'])) return false;
    final authors = filter['authors'] as List<dynamic>?;
    if (authors != null && !authors.contains(event['pubkey'])) return false;
    final mentioned = filter['#p'] as List<dynamic>?;
    if (mentioned != null) {
      final tags = (event['tags'] as List<dynamic>).cast<List<dynamic>>();
      final pTags = tags.where((t) => t.length > 1 && t[0] == 'p');
      if (!pTags.any((t) => mentioned.contains(t[1]))) return false;
    }
    return true;
  }
}

/// A loopback WebSocket server that stands in for a relay.
///
/// [connectionCount] is the point of the harness: a socket opened by a
/// reconnect that should never have run shows up here even though nothing in
/// the app holds a reference to it any more.
class TestRelayServer {
  TestRelayServer._(this._server) {
    _requests = _server.listen(_handleRequest);
  }

  final HttpServer _server;
  final _sockets = <WebSocket>[];
  final receivedMessages = <List<dynamic>>[];
  late final StreamSubscription<HttpRequest> _requests;

  /// Every socket the server has accepted, oldest first.
  final connections = <TestRelayConnection>[];

  /// Called for each `EVENT` a client publishes, after it is recorded.
  void Function(TestRelayConnection connection, Map<String, dynamic> event)?
  onEvent;

  /// How long each WebSocket handshake is held before the upgrade, so a
  /// client can be caught mid-connect.
  Duration upgradeDelay = Duration.zero;

  /// How many upcoming WebSocket handshakes to refuse with a 503.
  int rejectUpgrades = 0;

  /// While true, REQs are not answered with EOSE until [releaseEose].
  bool holdEose = false;

  final _heldEose = <(WebSocket, String)>[];

  /// Sends every EOSE held back by [holdEose].
  void releaseEose() {
    holdEose = false;
    for (final (socket, id) in _heldEose) {
      _addIfOpen(socket, jsonEncode(['EOSE', id]));
    }
    _heldEose.clear();
  }

  /// How many sockets clients have opened over this server's lifetime.
  int connectionCount = 0;

  /// How many of those have since closed, from either end — a client
  /// teardown, [dropConnections], or [close].
  int closedConnectionCount = 0;

  bool _closed = false;

  String get url => 'ws://127.0.0.1:${_server.port}';

  /// Sockets that are still open — the leak this harness exists to catch.
  ///
  /// A server-side drop counts as closed too, so a test that calls
  /// [dropConnections] and then sees this climb back is watching the client
  /// dial a socket nothing is left holding.
  int get openConnectionCount => connectionCount - closedConnectionCount;

  /// Binds a loopback server. Set [rejectUpgrades] to refuse handshakes.
  static Future<TestRelayServer> start({int? port}) async {
    final server = await HttpServer.bind(
      InternetAddress.loopbackIPv4,
      port ?? 0,
    );
    return TestRelayServer._(server);
  }

  /// Sends a relay message (e.g. `['EVENT', subId, eventJson]`) to every
  /// connected client. Callers ignore the subscription id, so any value works.
  void push(Object message) {
    final text = jsonEncode(message);
    for (final socket in _sockets) {
      socket.add(text);
    }
  }

  /// Forwards [event] the way a relay forwards an ephemeral event: only to
  /// open sockets holding a REQ it matches, and nowhere else, since nothing
  /// stores it for a later REQ. Returns how many sockets received it.
  int deliverToSubscribers(Map<String, dynamic> event) {
    var delivered = 0;
    for (final connection in connections) {
      final id = connection._subscriptionFor(event);
      if (id == null) continue;
      _addIfOpen(connection._socket, jsonEncode(['EVENT', id, event]));
      delivered++;
    }
    return delivered;
  }

  /// Drops every live socket while the server keeps listening, so a client
  /// sees its connection die and can dial back in.
  Future<void> dropConnections() async {
    final live = List<WebSocket>.of(_sockets);
    _sockets.clear();
    for (final socket in live) {
      await socket.close();
    }
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (!WebSocketTransformer.isUpgradeRequest(request)) {
      request.response.statusCode = HttpStatus.badRequest;
      await request.response.close();
      return;
    }

    if (rejectUpgrades > 0) {
      rejectUpgrades -= 1;
      request.response.statusCode = HttpStatus.serviceUnavailable;
      await request.response.close();
      return;
    }

    if (upgradeDelay > Duration.zero) {
      await Future<void>.delayed(upgradeDelay);
    }
    final socket = await WebSocketTransformer.upgrade(request);
    _sockets.add(socket);
    connectionCount += 1;
    final connection = TestRelayConnection._(connectionCount, socket);
    connections.add(connection);
    socket.listen(
      (message) {
        final decoded = jsonDecode(message as String) as List<dynamic>;
        receivedMessages.add(decoded);
        connection._receive(decoded);
        // Nothing is stored, so every REQ ends its stored events at once.
        if (decoded case ['REQ', final String id, ...]) {
          if (holdEose) {
            _heldEose.add((socket, id));
          } else {
            _addIfOpen(socket, jsonEncode(['EOSE', id]));
          }
        }
        if (decoded case ['EVENT', final Map<String, dynamic> event]) {
          onEvent?.call(connection, event);
        }
      },
      onDone: () {
        connection._open = false;
        closedConnectionCount += 1;
      },
      onError: (Object _) {},
    );
  }

  /// Writes to [socket] unless the client has already closed it.
  static void _addIfOpen(WebSocket socket, String text) {
    if (socket.closeCode != null) return;
    try {
      socket.add(text);
    } on StateError {
      // The client closed the socket between the check and the write.
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    for (final socket in _sockets) {
      await socket.close();
    }
    await _requests.cancel();
    await _server.close(force: true);
  }
}
