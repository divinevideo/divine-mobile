// ABOUTME: Manages WebSocket connections with self-healing and on-demand reconnection.
// ABOUTME: Single responsibility class for WebSocket lifecycle, designed for testability.

import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:clock/clock.dart';
import 'package:web_socket_channel/status.dart' as close_status;
import 'package:web_socket_channel/web_socket_channel.dart';

import 'relay_base_web.dart' if (dart.library.io) 'relay_base_io.dart';
import 'web_socket_defaults.dart';

export 'web_socket_defaults.dart' show defaultWebSocketConnectionTimeout;

/// Default interval for native WebSocket ping/pong liveness checks.
const defaultWebSocketPingInterval = Duration(seconds: 30);

/// How long a connection that received nothing must have lasted for a
/// transport close to clear the self-heal budget.
const _quietConnectionStableAfter = Duration(seconds: 90);

/// Connection state for the WebSocket
enum ConnectionState { disconnected, connecting, connected }

class _ConnectionLimit {
  _ConnectionLimit.wallClock(this._wallClockDeadline)
    : _budget = null,
      _stopwatch = null;

  _ConnectionLimit.monotonic(
    this._budget,
    Stopwatch Function() stopwatchFactory,
  ) : _wallClockDeadline = null,
      _stopwatch = (stopwatchFactory()..start());

  final DateTime? _wallClockDeadline;
  final Duration? _budget;
  final Stopwatch? _stopwatch;

  bool get isMonotonic => _stopwatch != null;

  bool get isExpired => remainingOr(Duration.zero) == Duration.zero;

  Duration remainingOr(Duration fallback) {
    final remaining = switch ((_wallClockDeadline, _budget, _stopwatch)) {
      (final DateTime deadline, null, null) => deadline.difference(clock.now()),
      (null, final Duration budget, final Stopwatch stopwatch) =>
        budget - stopwatch.elapsed,
      _ => Duration.zero,
    };
    if (remaining <= Duration.zero) return Duration.zero;
    if (fallback == Duration.zero || remaining < fallback) return remaining;
    return fallback;
  }
}

/// Configuration for WebSocket connection behavior
class WebSocketConfig {
  /// Maximum number of reconnection attempts made for one send, and the cap
  /// on consecutive self-heal reconnects after short-lived connections.
  final int maxReconnectAttempts;

  /// Base delay for send-path reconnect backoff (doubles each attempt).
  final Duration baseReconnectDelay;

  /// Maximum delay between reconnection attempts made for one send.
  final Duration maxReconnectDelay;

  /// Maximum time one send may spend reconnecting when it has no deadline.
  final Duration reconnectBudget;

  /// Timeout for initial connection attempt
  final Duration connectionTimeout;

  /// Start a bounded background retry after a failed explicit connect.
  ///
  /// Useful for a listener that must recover before it has sent anything.
  final bool retryInitialConnection;

  /// Maximum time to wait for a WebSocket close handshake.
  final Duration closeTimeout;

  /// Interval for opt-in application-message inactivity checks.
  ///
  /// The connection manager periodically checks if the connection appears
  /// idle (no messages received). If idle for longer than [idleTimeout], the
  /// connection is considered dead and will be disconnected. The check runs
  /// only when both this and [idleTimeout] are non-zero; [Duration.zero]
  /// disables it.
  final Duration heartbeatInterval;

  /// Maximum time without receiving a message before connection is
  /// considered dead.
  ///
  /// [Duration.zero], the default, disables idle detection, including the
  /// idle check in [WebSocketConnectionManager.checkHealth]: a live relay may
  /// have no Nostr events to send. The default and platform channel factories
  /// instead set a native ping interval, so a socket that misses a pong
  /// closes, independently of Nostr traffic.
  final Duration idleTimeout;

  const WebSocketConfig({
    this.maxReconnectAttempts = 4,
    this.baseReconnectDelay = const Duration(seconds: 2),
    this.maxReconnectDelay = const Duration(seconds: 8),
    this.reconnectBudget = const Duration(seconds: 30),
    this.connectionTimeout = defaultWebSocketConnectionTimeout,
    this.retryInitialConnection = false,
    this.closeTimeout = const Duration(seconds: 2),
    this.heartbeatInterval = const Duration(seconds: 30),
    this.idleTimeout = Duration.zero,
  });

  /// Default configuration
  static const WebSocketConfig defaultConfig = WebSocketConfig();
}

/// Factory for creating WebSocket channels, injectable for testing
abstract class WebSocketChannelFactory {
  WebSocketChannel create(Uri uri);
}

/// Default factory using web_socket_channel
class DefaultWebSocketChannelFactory implements WebSocketChannelFactory {
  const DefaultWebSocketChannelFactory();

  @override
  WebSocketChannel create(Uri uri) {
    return createWebSocketChannel(
      uri,
      pingInterval: defaultWebSocketPingInterval,
    );
  }
}

/// {@template web_socket_connection_manager}
/// Manages a single WebSocket connection with self-healing, on-demand
/// reconnection and idle detection.
///
/// Reconnects on demand when a message is sent while disconnected. A stream
/// error, a remote close, or an idle drop that the caller did not request also
/// starts a bounded reconnect on its own, because a receive-only socket (a
/// live REQ with nothing left to send) never reaches the send path (#8992).
/// After [disconnect] the connection stays down until an explicit [connect],
/// and [dispose] ends reconnection for good — neither a send nor a connect
/// revives it. Once the self-heal budget is spent on a relay that keeps
/// dropping the socket, it stays down until the next send or explicit
/// connect.
///
/// Application inactivity checks are opt-in. The default and platform channel
/// factories set a native ping interval, so a socket that misses a pong
/// closes, independently of Nostr traffic; a custom factory gets no liveness
/// check unless it sets one.
///
/// Designed for testability with:
/// - Injectable WebSocketChannelFactory for mocking
/// - Stream-based state and message notifications
/// - Configurable timeouts and retry behavior
/// - Clear separation from protocol-specific logic
/// {@endtemplate}
class WebSocketConnectionManager {
  /// {@macro web_socket_connection_manager}
  ///
  /// [stopwatchFactory] defaults to a native monotonic stopwatch. Tests can
  /// inject a stopwatch that advances with their simulated timers.
  WebSocketConnectionManager({
    required this.url,
    this.config = WebSocketConfig.defaultConfig,
    WebSocketChannelFactory? channelFactory,
    Stopwatch Function()? stopwatchFactory,
    void Function(String)? logger,
  }) : _channelFactory =
           channelFactory ?? const DefaultWebSocketChannelFactory(),
       _stopwatchFactory = stopwatchFactory ?? Stopwatch.new,
       log = logger ?? _defaultLog;

  final String url;
  final WebSocketConfig config;
  final WebSocketChannelFactory _channelFactory;
  final Stopwatch Function() _stopwatchFactory;

  WebSocketChannel? _channel;
  StreamSubscription? _channelSubscription;

  // State management
  ConnectionState _state = ConnectionState.disconnected;
  int _reconnectAttempts = 0;
  bool _shouldReconnect = true;

  // A caller-requested disconnect ends every backoff loop started before it,
  // even when a later connect() has already allowed reconnects again.
  int _disconnectGeneration = 0;

  // Monotonic counter incremented on every dial attempt, reconnect, and
  // explicit disconnect so a reconnect() suspended in _closeChannel() can tell
  // whether another connect/reconnect/disconnect superseded it.
  int _dialEpoch = 0;

  // Unique token for the currently active background reconnect loop
  // (self-heal or retryInitialConnection). Only the loop holding this token
  // may keep retrying or clear it; disconnect(), reconnect(), an explicit
  // connect() superseding a sleeping self-heal, and a successful connect
  // invalidate any earlier sleeping loop.
  int _nextRetryToken = 0;
  int? _activeRetryToken;
  bool _activeRetryIsInitial = false;

  /// Self-heal reconnects attempted back-to-back after short-lived
  /// connections. Reset by a stable connection or an explicit connect, so
  /// only a relay that keeps accepting and then immediately dropping the
  /// socket can exhaust it (#8992).
  int _consecutiveSelfHealReconnects = 0;

  /// Whether the current connection received at least one inbound frame.
  bool _receivedMessageOnThisConnection = false;

  /// Set by [dispose] before its first await, so a connect that is already
  /// in flight can tell that its owner is gone by the time it resumes.
  bool _disposed = false;

  // Timers
  Timer? _heartbeatTimer;

  // Activity tracking for idle detection
  DateTime? _lastActivityAt;

  /// When the current connection was established, used to judge whether a
  /// closed connection lived long enough to clear the self-heal budget.
  DateTime? _connectedAt;

  // Stream controllers for external consumers
  final _stateController = StreamController<ConnectionState>.broadcast();
  final _messageController = StreamController<String>.broadcast();
  final _errorController = StreamController<String>.broadcast();

  /// Stream of connection state changes
  Stream<ConnectionState> get stateStream => _stateController.stream;

  /// Stream of received messages (raw strings)
  Stream<String> get messageStream => _messageController.stream;

  /// Stream of error messages
  Stream<String> get errorStream => _errorController.stream;

  /// Current connection state
  ConnectionState get state => _state;

  /// Whether currently connected
  bool get isConnected => _state == ConnectionState.connected;

  /// Number of reconnection attempts made
  int get reconnectAttempts => _reconnectAttempts;

  /// When the last message was received (or connection established)
  DateTime? get lastActivityAt => _lastActivityAt;

  /// Duration since last activity (or null if never connected)
  Duration? get idleDuration {
    if (_lastActivityAt == null) return null;
    return clock.now().difference(_lastActivityAt!);
  }

  /// Whether the connection appears idle (no activity beyond timeout)
  bool get isIdle {
    if (_state != ConnectionState.connected) return false;
    if (config.idleTimeout == Duration.zero) return false;
    final idle = idleDuration;
    if (idle == null) return false;
    return idle > config.idleTimeout;
  }

  /// Logger function, can be overridden for testing
  void Function(String message) log;

  static void _defaultLog(String message) {
    developer.log('[WebSocketConnectionManager] $message');
  }

  /// Connect to the WebSocket server.
  ///
  /// Returns false without dialing while already connecting or while a
  /// [WebSocketConfig.retryInitialConnection] retry is running. If a self-heal
  /// backoff is sleeping, this supersedes it and dials immediately.
  Future<bool> connect() async {
    if (_disposed) {
      log('Connect refused: $url - manager is disposed');
      return false;
    }

    if (_state == ConnectionState.connected) {
      log('Already connected to $url');
      return true;
    }

    if (_state == ConnectionState.connecting) {
      log('Already connecting to $url');
      return false;
    }

    final generation = _disconnectGeneration;
    if (_activeRetryToken != null && _activeRetryIsInitial) return false;

    // Supersede any sleeping self-heal backoff before starting an immediate
    // dial so the sleeping loop exits on wake instead of racing this connect.
    final hadSelfHeal = _activeRetryToken != null && !_activeRetryIsInitial;
    _activeRetryToken = null;
    _activeRetryIsInitial = false;

    _shouldReconnect = true;
    _consecutiveSelfHealReconnects = 0;
    final connected = await _doConnect();
    if (!connected &&
        (config.retryInitialConnection || hadSelfHeal) &&
        generation == _disconnectGeneration &&
        _shouldReconnect &&
        _state == ConnectionState.disconnected) {
      _startBackgroundRetry(isInitial: config.retryInitialConnection);
    }
    return connected;
  }

  void _startBackgroundRetry({required bool isInitial}) {
    final token = ++_nextRetryToken;
    _activeRetryToken = token;
    _activeRetryIsInitial = isInitial;
    unawaited(
      _tryReconnect(retryToken: token).whenComplete(() {
        if (_activeRetryToken == token) {
          _activeRetryToken = null;
          _activeRetryIsInitial = false;
        }
      }),
    );
  }

  Future<bool> _doConnect({_ConnectionLimit? limit}) async {
    if (_disposed) {
      log('Connect refused: $url - manager is disposed');
      return false;
    }

    if (limit?.isExpired ?? false) return false;

    _dialEpoch++;
    _setState(ConnectionState.connecting);

    WebSocketChannel? channel;
    Duration? handshakeTimeout;
    try {
      final uri = Uri.parse(url);
      if (uri.scheme != 'ws' && uri.scheme != 'wss') {
        throw ArgumentError('Invalid WebSocket URL scheme: ${uri.scheme}');
      }

      // Budget first: a socket created with no time left to await it leaves
      // `channel.ready` unlistened, so its later failure escapes as an
      // unhandled zone error — what the `await` below exists to prevent.
      handshakeTimeout =
          limit?.remainingOr(config.connectionTimeout) ??
          config.connectionTimeout;
      if (handshakeTimeout == Duration.zero) {
        log('Connect abandoned: $url - no handshake time left');
        _markDisconnectedIfOwned(channel);
        return false;
      }

      log('Connecting to $url');
      channel = _channelFactory.create(uri);
      _channel = channel;

      // Wait for the WebSocket handshake to complete. Without this,
      // IOWebSocketChannel.connect() returns immediately and DNS/TLS
      // failures surface as unhandled async errors in the zone instead
      // of being caught here.
      await channel.ready.timeout(handshakeTimeout);

      // A dispose, a disconnect, or a newer connect can all run inside the
      // handshake window, and each of them detaches this channel. Adopting it
      // anyway would arm a heartbeat `Timer.periodic` and hold a live socket
      // that no owner can reach — so nothing could ever close either (#7367).
      if (_disposed || !identical(_channel, channel)) {
        log('Discarding socket for $url: its owner went away mid-handshake');
        await _closeOrphanedChannel(channel, limit: limit);
        return false;
      }

      // Set up message listener
      _channelSubscription = channel.stream.listen(
        _onMessage,
        onError: _onStreamError,
        onDone: _onStreamDone,
        cancelOnError: false,
      );

      _activeRetryToken = null;
      _activeRetryIsInitial = false;
      _setState(ConnectionState.connected);
      _reconnectAttempts = 0;
      _receivedMessageOnThisConnection = false;

      // Track connection time as initial activity
      _lastActivityAt = _connectedAt = clock.now();

      // Start heartbeat timer if configured
      _startHeartbeat();

      log('Connected to $url');

      return true;
    } on WebSocketChannelException catch (e) {
      if (_ownsChannel(channel)) {
        log('Connection failed (WebSocket): $e');
        _emitError('Connection failed: $e');
      }
      _markDisconnectedIfOwned(channel);
      return false;
    } on TimeoutException {
      if (_ownsChannel(channel)) {
        // Name the budget: it is now min(connectionTimeout, time left), so a
        // stall and a spent deadline would otherwise log identically.
        log('Connection timed out after $handshakeTimeout');
        _emitError('Connection timed out');
      }
      // Clean up the channel that never finished connecting
      await _closeOrphanedChannel(channel, limit: limit);
      _markDisconnectedIfOwned(channel);
      return false;
    } catch (e) {
      if (_ownsChannel(channel)) {
        log('Connection failed: $e');
        _emitError('Connection failed: $e');
      }
      _markDisconnectedIfOwned(channel);
      return false;
    }
  }

  /// Clears [_channel] unless something else already installed a different
  /// one, so a failing connect cannot null out a channel it does not own.
  ///
  /// A null [channel] means creation itself failed and there is no attempt
  /// left to keep — the field is cleared, as it always was.
  void _detachChannel(WebSocketChannel? channel) {
    if (channel == null || identical(_channel, channel)) _channel = null;
  }

  /// Marks a failed connect disconnected only while it still owns the socket.
  ///
  /// An explicit reconnect can replace [_channel] while an older handshake is
  /// waiting or cleaning up. That older attempt must not disconnect the newer
  /// owner when it eventually fails.
  void _markDisconnectedIfOwned(WebSocketChannel? channel) {
    if (!_ownsChannel(channel)) return;
    _detachChannel(channel);
    _setState(ConnectionState.disconnected);
  }

  bool _ownsChannel(WebSocketChannel? channel) =>
      channel == null ? _channel == null : identical(_channel, channel);

  /// Closes a socket that no longer has an owner.
  Future<void> _closeOrphanedChannel(
    WebSocketChannel? channel, {
    _ConnectionLimit? limit,
  }) async {
    if (channel == null) return;
    await _closeSink(channel, description: 'orphaned channel', limit: limit);
  }

  /// Publishes to [errorStream] unless teardown already closed it.
  void _emitError(String message) {
    if (_errorController.isClosed) return;
    _errorController.add(message);
  }

  void _onMessage(dynamic message) {
    _lastActivityAt = clock.now();
    _receivedMessageOnThisConnection = true;
    if (_messageController.isClosed) return;
    if (message is String) {
      _messageController.add(message);
    } else {
      _messageController.add(message.toString());
    }
  }

  void _onStreamError(dynamic error) {
    log('Stream error: $error');
    _emitError('Stream error: $error');
    _handleDisconnect();
  }

  void _onStreamDone() {
    final code = _channel?.closeCode;
    final reason = _channel?.closeReason ?? '';
    // dart:io closes a socket whose ping went unanswered with 1001 and no
    // reason, which otherwise reads exactly like an orderly relay close.
    if (code == close_status.goingAway && reason.isEmpty) {
      log(
        'Stream closed with code 1001 and no reason: a liveness ping timed '
        'out, or the relay went away',
      );
    } else {
      log('Stream closed by remote (code: $code, reason: "$reason")');
    }
    _handleDisconnect();
  }

  void _handleDisconnect({bool dueToIdle = false}) {
    _stopHeartbeat();

    // Must close the sink, not just drop the reference: the idle heartbeat
    // and checkHealth() tear down a *live* socket, and cancelling the stream
    // subscription alone leaves the underlying connection open forever.
    // Fire-and-forget because every caller is synchronous; _closeChannel
    // detaches _channel before its first await, so a reconnect racing this
    // close keeps its fresh channel.
    unawaited(_closeChannel());

    _setState(ConnectionState.disconnected);

    if (!_shouldReconnect) return;

    // A connection that lasted and was either used or stayed up for a
    // sustained period clears the budget on a transport failure. One that
    // accepted and immediately closed is not stable, and repeated short-lived
    // cycles are capped at [WebSocketConfig.maxReconnectAttempts] so a relay
    // that keeps dropping the socket cannot drive an unbounded dial loop
    // (#8992).
    if (!dueToIdle && _closedConnectionWasStable()) {
      _consecutiveSelfHealReconnects = 0;
    } else {
      _consecutiveSelfHealReconnects++;
    }
    if (_consecutiveSelfHealReconnects > config.maxReconnectAttempts) {
      log('Self-heal reconnect budget exhausted for $url');
      return;
    }

    // A receive-only socket (a live REQ with nothing left to send) never
    // reaches the on-demand reconnect in send(), so repair it here (#8992).
    _startBackgroundRetry(isInitial: false);
  }

  /// Whether the connection that just closed proved stable enough to clear
  /// the self-heal budget.
  ///
  /// Lasting at least one backoff interval is the floor: a socket that dies
  /// sooner was never useful, whatever it sent first — a NOTICE, CLOSED, or
  /// AUTH frame is a refusal, not work. Above that floor, inbound traffic or
  /// a sufficiently long lifetime indicates a stable connection.
  bool _closedConnectionWasStable() {
    final connectedAt = _connectedAt;
    if (connectedAt == null) return false;
    final age = clock.now().difference(connectedAt);
    if (age < config.baseReconnectDelay) return false;
    if (_receivedMessageOnThisConnection) return true;
    // An actual transport close after a long quiet connection gets a fresh
    // budget; the caller keeps an opt-in idle drop from ever resetting it.
    return age >= _quietConnectionStableAfter;
  }

  /// Disconnect from the WebSocket server
  Future<void> disconnect() async {
    _shouldReconnect = false;
    _disconnectGeneration++;
    _dialEpoch++;
    _activeRetryToken = null;
    _activeRetryIsInitial = false;
    _stopHeartbeat();

    final closing = _closeChannel();
    _setState(ConnectionState.disconnected);
    await closing;
    log('Disconnected from $url');
  }

  Future<void> _closeChannel() async {
    _channelSubscription?.cancel();
    _channelSubscription = null;

    // Detach before the first await so callers that do not await this future
    // cannot have a later _doConnect's channel nulled out when the close
    // finally completes.
    final channel = _channel;
    _channel = null;
    if (channel == null) return;

    await _closeSink(channel, description: 'channel');
  }

  Future<void> _closeSink(
    WebSocketChannel channel, {
    required String description,
    _ConnectionLimit? limit,
  }) async {
    final closeTimeout =
        limit?.remainingOr(config.closeTimeout) ?? config.closeTimeout;
    if (closeTimeout == Duration.zero) {
      unawaited(
        _closeSinkWithin(
          channel,
          description: description,
          timeout: config.closeTimeout,
        ),
      );
      return;
    }
    await _closeSinkWithin(
      channel,
      description: description,
      timeout: closeTimeout,
    );
  }

  Future<void> _closeSinkWithin(
    WebSocketChannel channel, {
    required String description,
    required Duration timeout,
  }) async {
    try {
      await channel.sink.close().timeout(timeout);
    } on TimeoutException {
      log('Timed out closing $description after $timeout');
    } catch (e) {
      log('Error closing $description: $e');
    }
  }

  /// Send a message through the WebSocket.
  ///
  /// If disconnected, attempts to reconnect first (unless [skipReconnect]
  /// is true). Set [skipReconnect] to true for query fan-out paths where
  /// blocking on reconnection would delay all other relay queries.
  /// Returns true if message was sent, false if send failed.
  Future<bool> send(
    String message, {
    bool skipReconnect = false,
    DateTime? deadline,
    bool Function()? canPublish,
  }) async {
    final callerLimit = deadline == null
        ? null
        : _ConnectionLimit.wallClock(deadline);
    if (callerLimit?.isExpired ?? false) return false;

    // Try to reconnect if disconnected
    if (_state == ConnectionState.disconnected) {
      if (skipReconnect) {
        log('Disconnected, skipping reconnect (skipReconnect=true)');
        return false;
      }
      log('Disconnected, attempting reconnect before send');
      final connected = await _tryReconnect(callerLimit: callerLimit);
      if (callerLimit?.isExpired ?? false) return false;
      if (!connected) {
        log('Reconnect failed, cannot send');
        return false;
      }
    }

    // Wait if currently connecting
    if (_state == ConnectionState.connecting) {
      log('Connecting, waiting before send');
      final connected = await _waitForConnection(limit: callerLimit);
      if (callerLimit?.isExpired ?? false) return false;
      if (!connected) {
        log('Connection failed, cannot send');
        return false;
      }
    }

    if (callerLimit?.isExpired ?? false) return false;
    return _doSend(message, canPublish);
  }

  /// Send a message synchronously (no reconnection attempt).
  ///
  /// Returns true if message was sent, false if not connected.

  bool _doSend(String message, bool Function()? canPublish) {
    if (_channel == null) return false;

    try {
      if (canPublish?.call() == false) return false;
      _channel!.sink.add(message);
      return true;
    } catch (e) {
      final reason = canPublish == null
          ? e.toString()
          : e.runtimeType.toString();
      log('Send error: $reason');
      _emitError('Send error: $reason');
      _handleDisconnect();
      return false;
    }
  }

  /// Send a JSON-encodable message asynchronously (with reconnection)
  Future<bool> sendJson(
    dynamic data, {
    bool skipReconnect = false,
    DateTime? deadline,
    bool Function()? canPublish,
  }) async {
    if (deadline != null && !clock.now().isBefore(deadline)) return false;

    final String encoded;
    try {
      encoded = jsonEncode(data);
    } catch (e) {
      final reason = canPublish == null
          ? e.toString()
          : e.runtimeType.toString();
      log('JSON encode error: $reason');
      _emitError('JSON encode error: $reason');
      return false;
    }

    // Sending stays outside the try: [send] reports its own failures as
    // `false` plus a 'Send error' on [errorStream], and reporting one of
    // those as a JSON encode error would be wrong.
    return send(
      encoded,
      skipReconnect: skipReconnect,
      deadline: deadline,
      canPublish: canPublish,
    );
  }

  /// Send a JSON-encodable message synchronously (no reconnection)

  // --- Reconnection ---

  Future<bool> _tryReconnect({
    _ConnectionLimit? callerLimit,
    int? retryToken,
  }) async {
    final limit =
        callerLimit ??
        _ConnectionLimit.monotonic(config.reconnectBudget, _stopwatchFactory);
    final generation = _disconnectGeneration;
    var attempts = 0;
    _reconnectAttempts = 0;
    while (_shouldReconnect &&
        generation == _disconnectGeneration &&
        (retryToken == null || _activeRetryToken == retryToken) &&
        _state == ConnectionState.disconnected) {
      if (limit.isExpired) return _stopAtReconnectLimit(limit);
      if (attempts >= config.maxReconnectAttempts) {
        log('Max reconnect attempts reached for $url');
        _emitError('Max reconnect attempts reached');
        return false;
      }

      // Exponential backoff: base * 2^attempts, capped at max
      final delayMs =
          (config.baseReconnectDelay.inMilliseconds *
                  (1 << attempts.clamp(0, 8)))
              .clamp(0, config.maxReconnectDelay.inMilliseconds);
      final delay = Duration(milliseconds: delayMs);

      final attempt = attempts + 1;
      final wait = limit.remainingOr(delay);
      if (wait < delay) {
        log(
          'Reconnect budget cannot fit the next backoff for $url; '
          'stopping before attempt $attempt',
        );
        return _stopAtReconnectLimit(limit);
      }
      log(
        'Reconnecting in ${delay.inSeconds}s '
        '(attempt $attempt/${config.maxReconnectAttempts})',
      );
      await Future<void>.delayed(wait);

      if (!_shouldReconnect ||
          generation != _disconnectGeneration ||
          (retryToken != null && _activeRetryToken != retryToken)) {
        return false;
      }
      if (limit.isExpired) {
        return _stopAtReconnectLimit(limit);
      }

      // Another sender may have started or completed a handshake during the
      // backoff. Join that connection instead of creating a competing socket.
      if (_state == ConnectionState.connected) return true;
      if (_state == ConnectionState.connecting) {
        return _waitForConnection(limit: limit);
      }

      attempts = attempt;
      _reconnectAttempts = attempt;
      final connected = await _doConnect(limit: limit);
      if (connected) return true;
    }

    return _state == ConnectionState.connected;
  }

  bool _stopAtReconnectLimit(_ConnectionLimit limit) {
    if (limit.isMonotonic) _emitError('Reconnect budget exhausted');
    return false;
  }

  Future<bool> _waitForConnection({_ConnectionLimit? limit}) async {
    final waitTimeout =
        limit?.remainingOr(config.connectionTimeout) ??
        config.connectionTimeout;
    if (waitTimeout == Duration.zero) return false;

    // Wait up to connectionTimeout for connection to complete
    final completer = Completer<bool>();
    StreamSubscription<ConnectionState>? sub;

    sub = stateStream.listen((state) {
      if (state == ConnectionState.connected) {
        sub?.cancel();
        if (!completer.isCompleted) completer.complete(true);
      } else if (state == ConnectionState.disconnected) {
        sub?.cancel();
        if (!completer.isCompleted) completer.complete(false);
      }
    });

    // Also check current state
    if (_state == ConnectionState.connected) {
      sub.cancel();
      return true;
    }
    if (_state == ConnectionState.disconnected) {
      sub.cancel();
      return false;
    }

    final result = await completer.future.timeout(
      waitTimeout,
      onTimeout: () {
        sub?.cancel();
        return false;
      },
    );

    return result;
  }

  /// Reset reconnection state, allowing fresh attempts
  void resetReconnection() {
    _reconnectAttempts = 0;
  }

  /// Force immediate reconnection, resetting backoff
  Future<bool> reconnect() async {
    if (_disposed) {
      log('Reconnect refused: $url - manager is disposed');
      return false;
    }

    resetReconnection();
    final generation = ++_disconnectGeneration;
    final epoch = ++_dialEpoch;
    _activeRetryToken = null;
    _activeRetryIsInitial = false;
    _shouldReconnect = true;
    _consecutiveSelfHealReconnects = 0;
    // Neither resetReconnection nor _closeChannel touches the heartbeat, so
    // without this a reconnect that fails leaves the previous connection's
    // Timer.periodic running with nothing to beat on. disconnect() and
    // _handleDisconnect both stop it; this is the sibling that did not.
    _stopHeartbeat();
    final closing = _closeChannel();
    _setState(ConnectionState.disconnected);
    await closing;
    if (_disposed ||
        !_shouldReconnect ||
        generation != _disconnectGeneration ||
        epoch != _dialEpoch ||
        _state != ConnectionState.disconnected) {
      return false;
    }
    return _doConnect();
  }

  // --- Heartbeat / Idle Detection ---

  void _startHeartbeat() {
    if (config.heartbeatInterval == Duration.zero ||
        config.idleTimeout == Duration.zero) {
      return;
    }

    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(config.heartbeatInterval, (_) {
      _onHeartbeat();
    });
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
  }

  void _onHeartbeat() {
    if (_state != ConnectionState.connected) return;
    if (config.idleTimeout == Duration.zero) return;

    final idle = idleDuration;
    if (idle != null && idle > config.idleTimeout) {
      log(
        'Connection idle for ${idle.inSeconds}s (timeout: '
        '${config.idleTimeout.inSeconds}s), forcing disconnect',
      );
      _handleDisconnect(dueToIdle: true);
    }
  }

  /// Check if the connection is healthy and force disconnect if idle.
  ///
  /// Returns true if the connection is healthy (connected and not idle),
  /// false if disconnected or was disconnected due to idle timeout.
  bool checkHealth() {
    if (_state != ConnectionState.connected) return false;

    if (isIdle) {
      log('Health check failed: connection idle, forcing disconnect');
      _handleDisconnect(dueToIdle: true);
      return false;
    }

    return true;
  }

  // --- State management ---

  void _setState(ConnectionState newState) {
    if (_state != newState) {
      _state = newState;
      if (!_stateController.isClosed) {
        _stateController.add(newState);
      }
    }
  }

  /// Dispose of resources
  ///
  /// [_disposed] is set before the first await so a connect that is already
  /// in flight sees it the moment it resumes.
  Future<void> dispose() async {
    _disposed = true;
    await disconnect();
    await _stateController.close();
    await _messageController.close();
    await _errorController.close();
  }
}
