import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:meta/meta.dart';

import '../client_utils/keys.dart';
import '../event.dart';
import '../event_kind.dart';
import '../filter.dart';
import '../nip19/nip19.dart';
import '../nip19/pubkey_for_logs.dart';
import '../relay/client_connected.dart';
import '../relay/relay.dart';
import '../relay/relay_base.dart';
import '../relay/relay_isolate.dart';
import '../relay/relay_mode.dart';
import '../relay/relay_status.dart';
import '../relay/web_socket_connection_manager.dart';
import '../signer/local_nostr_signer.dart';
import '../signer/nostr_signer.dart';
import '../signer/signer_failure.dart';
import '../subscription.dart';
import '../utils/string_util.dart';
import 'nostr_remote_request.dart';
import 'nostr_remote_response.dart';
import 'nostr_remote_signer_info.dart';

/// Exception thrown when bunker requires user authentication via URL
class BunkerAuthRequiredException implements Exception {
  final String authUrl;
  final String requestId;

  BunkerAuthRequiredException(this.authUrl, this.requestId);

  @override
  String toString() => 'BunkerAuthRequiredException: $authUrl';
}

/// Thrown when a request is made on, or still waiting on, a closed
/// [NostrRemoteSigner].
class NostrRemoteSignerClosedException implements Exception {
  /// Creates the exception.
  const NostrRemoteSignerClosedException();

  @override
  String toString() => 'NostrRemoteSignerClosedException: Signer closed';
}

class _PendingRemoteRequest {
  _PendingRemoteRequest(this.method, this.frame, this.deadline);

  final String method;
  final List<dynamic> frame;
  final DateTime deadline;
  final Map<Relay, int> sentGenerations = {};
}

class NostrRemoteSigner extends NostrSigner {
  int relayMode;

  NostrRemoteSignerInfo info;

  late LocalNostrSigner localNostrSigner;

  final Relay Function(String address, RelayStatus status)? _relayFactory;

  final void Function(String message) _logger;

  NostrRemoteSigner(
    this.relayMode,
    this.info, {
    @visibleForTesting
    Relay Function(String address, RelayStatus status)? relayFactory,
    @visibleForTesting void Function(String message) logger = log,
  }) : _relayFactory = relayFactory,
       _logger = logger {
    if (!keyIsValid(info.remoteSignerPubkey)) {
      throw ArgumentError.value(
        info.remoteSignerPubkey,
        'info.remoteSignerPubkey',
        'A valid remote signer pubkey is required',
      );
    }
  }

  List<Relay> relays = [];

  Map<String, Completer<String?>> callbacks = {};

  // Keep each request until it receives a response or times out.
  final Map<String, _PendingRemoteRequest> _pendingRequests = {};

  /// Callback for when an auth URL is received and needs to be opened.
  void Function(String authUrl)? onAuthUrlReceived;

  /// Tracks challenges until their request settles or the signer closes.
  final Set<String> _openedAuthUrls = {};

  /// How many request ids are remembered as having opened an auth URL.
  @visibleForTesting
  int get openedAuthChallengeCount => _openedAuthUrls.length;

  // Record only authenticated events, before awaiting decrypt, so concurrent
  // deliveries of a forged ID cannot suppress a genuine response.
  static const _maxSeenResponses = 1024;
  final Set<String> _seenResponseIds = {};

  /// The time of the first connect, retained across sockets so a reply can
  /// still arrive after the bunker's clock moves back.
  int? _subscriptionSinceTimestamp;

  // The connection manager owns spontaneous reconnects for RelayBase.
  // Isolate-mode relays do not have a manager, so keep a bounded retry there.
  static const _maxIsolateRetries = 5;
  static const _isolateRetryBaseDelay = Duration(milliseconds: 100);
  final Map<Relay, int> _isolateRetryCounts = {};
  final Map<Relay, Timer> _isolateRetries = {};

  /// The id of the kind-24133 subscription saved on each relay.
  final Map<Relay, String> _subscriptionIds = {};

  final Map<Relay, int> _readyGenerations = {};
  bool _isClosed = false;
  bool _isPaused = false;

  // Whether pause() has taken the relays down. A pause that lands while a
  // request awaits its response keeps them up until the last one settles.
  bool _relaysSuspended = false;

  Future<String?> connect({bool sendConnectRequest = true}) async {
    _logger(
      '[NIP46] connect: STARTING - _subscriptionSinceTimestamp=$_subscriptionSinceTimestamp, relays.length=${relays.length}, callbacks=${callbacks.keys.toList()}',
    );

    if (_isClosed) return null;
    if (StringUtil.isBlank(info.nsec)) {
      _logger('[NIP46] connect: nsec is blank, returning null');
      return null;
    }

    localNostrSigner = LocalNostrSigner(Nip19.decode(info.nsec!));
    _logger('[NIP46] connect: created localNostrSigner');

    final query = await genQueryMsg();
    if (_isClosed || query == null) return null;

    if (relays.isEmpty) {
      // Register these before starting the handshake so pause/close can
      // also take down a relay still dialing.
      for (final addr in info.relays.toSet()) {
        relays.add(_createRelay(addr, query));
      }
    }
    await Future.wait(relays.map(_connectIfDisconnected));

    if (sendConnectRequest) {
      _logger(
        '[NIP46] connect: relays status after delay: ${relays.map((r) => "${r.relayStatus.addr}=${r.relayStatus.connected}").join(", ")}',
      );

      var request = NostrRemoteRequest("connect", [
        info.remoteSignerPubkey,
        info.optionalSecret ?? "",
        "sign_event,get_relays,get_public_key,nip04_encrypt,nip04_decrypt,nip44_encrypt,nip44_decrypt",
      ]);
      _logger(
        '[NIP46] connect: sending connect request id=${request.id} to remoteSignerPubkey=${pubkeyForLogs(info.remoteSignerPubkey)}',
      );
      var result = await sendAndWaitForResult(request, timeout: 120);
      _logger(
        '[NIP46] connect: completed '
        '(hasResult=${result != null && result.isNotEmpty})',
      );
      return result;
    }
    return null;
  }

  Future<String?> pullPubkey() async {
    var request = NostrRemoteRequest("get_public_key", []);
    var pubkey = await sendAndWaitForResult(request, timeout: 120);
    // Never bind the session to a malformed pubkey: get_public_key must
    // return a 32-byte hex key, and everything downstream trusts this value
    // as the account identity (#7344).
    if (pubkey == null || !keyIsValid(pubkey)) {
      _logger('[NIP46] pullPubkey: dropping non-hex get_public_key result');
      return null;
    }
    final normalizedPubkey = pubkey.toLowerCase();
    info.userPubkey = normalizedPubkey;
    return normalizedPubkey;
  }

  Future<void> onMessage(Relay relay, List<dynamic> json) async {
    if (_isClosed) return;
    final messageType = json[0];
    if (messageType == 'EVENT') {
      try {
        relay.relayStatus.noteReceive();

        final subscriptionId = json[1];
        final event = Event.fromJson(json[2]);
        if (_seenResponseIds.contains(event.id)) return;
        _logger(
          '[NIP46] onMessage: received event subscriptionId=$subscriptionId, kind=${event.kind} from ${pubkeyForLogs(event.pubkey)}, createdAt=${event.createdAt}',
        );
        if (event.kind == EventKind.nostrRemoteSigning) {
          // NIP-46 responses must be authored by the paired remote signer.
          // Compare against the signer key, not the user's account key: those
          // keys legitimately differ for some bunkers.
          final expectedSigner = info.remoteSignerPubkey;
          if (event.pubkey.toLowerCase() != expectedSigner.toLowerCase()) {
            _logger(
              '[NIP46] onMessage: dropping kind-24133 event from an '
              'unexpected author: expected=${pubkeyForLogs(expectedSigner)} '
              'got=${pubkeyForLogs(event.pubkey)}',
            );
            return;
          }
          // isValid is id-integrity (sha256); isSigned is the Schnorr
          // verification. Both are required — an attacker clears isValid
          // trivially by recomputing the id over their own forged event.
          if (!event.isValid || !event.isSigned) {
            _logger(
              '[NIP46] onMessage: dropping kind-24133 event from '
              '${pubkeyForLogs(event.pubkey)} that failed id/signature '
              'validation',
            );
            return;
          }
          _seenResponseIds.add(event.id);
          if (_seenResponseIds.length > _maxSeenResponses) {
            _seenResponseIds.remove(_seenResponseIds.first);
          }

          var response = await NostrRemoteResponse.decrypt(
            event.content,
            localNostrSigner,
            event.pubkey,
          );
          if (_isClosed) return;
          if (response != null) {
            if (response.result == 'auth_url' && !response.isAuthChallenge) {
              _logger(
                '[NIP46] onMessage: ignoring malformed auth challenge for '
                'id=${response.id}',
              );
              return;
            }
            // An auth challenge answers a request the client already sent, so
            // its id must be one we are waiting on. Correlating here (and not
            // logging the URL) closes the last of the unsolicited-challenge
            // surface after the author check above (#7339).
            if (response.isAuthChallenge) {
              if (!callbacks.containsKey(response.id)) {
                _logger(
                  '[NIP46] onMessage: ignoring auth challenge for unknown '
                  'request id=${response.id}',
                );
                return;
              }
              _logger(
                '[NIP46] onMessage: auth challenge received for '
                'id=${response.id}',
              );
              // Only open the auth URL once per request ID. This prevents
              // re-opening the browser on reconnection when historical events
              // are replayed from the relay.
              if (_openedAuthUrls.contains(response.id)) {
                _logger(
                  '[NIP46] onMessage: auth URL already opened for id=${response.id}, ignoring',
                );
                return;
              }
              _openedAuthUrls.add(response.id);

              // Don't remove the callback - we need to wait for the actual response
              // after user approves in the browser
              if (onAuthUrlReceived != null) {
                onAuthUrlReceived!(response.error!);
              }
              return; // Keep waiting for the real response
            }

            var completer = callbacks.remove(response.id);
            // Also remove from pending requests since we got a response
            final method =
                _pendingRequests.remove(response.id)?.method ?? 'nip46_request';
            _openedAuthUrls.remove(response.id);
            _suspendRelaysIfIdle();
            if (completer != null) {
              // Check if bunker returned an error response
              final error = response.error;
              if (error != null) {
                _logger(
                  '[NIP46] onMessage: bunker returned error for id=${response.id} '
                  '(method=$method)',
                );
                // A refused connect may echo the pairing credential. Keep
                // the explanation safe even when callers log the exception.
                var reason = error;
                final secret = info.optionalSecret;
                if (method == 'connect' &&
                    secret != null &&
                    secret.isNotEmpty) {
                  for (final value in {
                    secret,
                    Uri.encodeComponent(secret),
                    Uri.encodeQueryComponent(secret),
                  }) {
                    reason = reason.replaceAll(value, '[REDACTED]');
                  }
                }
                completer.completeError(
                  SignerRequestRefusedException(
                    method,
                    reason: reason.isEmpty ? null : reason,
                  ),
                );
              } else {
                completer.complete(response.result);
              }
            }
          } else {
            _logger('[NIP46] onMessage: failed to decrypt response');
          }
        }
      } catch (err, stackTrace) {
        _logger('[NIP46] onMessage error: $err\n$stackTrace');
        // Re-throw to ensure the error is not silently swallowed
        // This allows the caller to handle the error appropriately
        rethrow;
      }
    } else if (messageType == 'EOSE') {
      if (json.length > 1 && json[1] == _subscriptionIds[relay]) {
        // An answered inbox subscription proves this connection recovered;
        // bound consecutive failures rather than all failures over its lifetime.
        _isolateRetryCounts.remove(relay);
        await _onSubscriptionReady(relay);
      }
    } else if (messageType == "NOTICE") {
      _logger('[NIP46] onMessage: NOTICE: ${json.length > 1 ? json[1] : ""}');
    } else if (messageType == "AUTH") {
      _logger('[NIP46] onMessage: AUTH challenge received');
    } else if (messageType == "OK") {
      _logger(
        '[NIP46] onMessage: OK received: ${json.length > 1 ? json.sublist(1).join(", ") : ""}',
      );
    }
  }

  Relay _createRelay(String address, List<dynamic> query) {
    final status = RelayStatus(address);
    final relay =
        _relayFactory?.call(address, status) ??
        (relayMode == RelayMode.baseMode
            ? RelayBase(
                address,
                status,
                connectionConfig: const WebSocketConfig(
                  retryInitialConnection: true,
                ),
              )
            : RelayIsolate(address, status));
    relay.onMessage = onMessage;
    final subscriptionId = query[1] as String;
    _subscriptionIds[relay] = subscriptionId;
    relay.saveSubscription(
      Subscription(
        [query[2] as Map<String, dynamic>],
        _routedByOnMessage,
        id: subscriptionId,
      ),
    );
    relay.relayStatusCallback = () => _onRelayStatusChanged(relay);
    return relay;
  }

  /// Subscription events reach [onMessage] through [Relay.onMessage].
  static void _routedByOnMessage(Event event) {}

  void _onRelayStatusChanged(Relay relay) {
    if (relay.relayStatus.connected != ClientConnected.connected) {
      _readyGenerations.remove(relay);
    }
    if (relay is RelayIsolate) {
      _scheduleIsolateReconnect(relay);
    }
  }

  Future<void> _connectIfDisconnected(Relay relay) async {
    if (_isClosed ||
        _relaysSuspended ||
        relay.isSocketConnecting ||
        relay.relayStatus.connected != ClientConnected.disconnect) {
      return;
    }
    await _dialRelay(relay);
  }

  /// Dials [relay] without gating on the trailing [RelayStatus.connected]
  /// mirror. Used both for normal reconnects and when a direct write fails
  /// during the window before `stateStream` delivers a disconnect.
  Future<void> _dialRelay(Relay relay) async {
    if (_isClosed || _relaysSuspended || relay.isSocketConnecting) {
      return;
    }
    _readyGenerations.remove(relay);
    await relay.connect(
      onReplayFailure: (id) => _logger(
        '[NIP46] could not re-issue subscription $id on '
        '${relay.relayStatus.addr}',
      ),
    );
  }

  void _scheduleIsolateReconnect(Relay relay) {
    if (_isClosed ||
        _relaysSuspended ||
        relay.relayStatus.connected != ClientConnected.disconnect ||
        _isolateRetries.containsKey(relay)) {
      return;
    }
    final retry = _isolateRetryCounts[relay] ?? 0;
    if (retry >= _maxIsolateRetries) return;
    _isolateRetryCounts[relay] = retry + 1;
    _isolateRetries[relay] = Timer(
      Duration(
        milliseconds: _isolateRetryBaseDelay.inMilliseconds * (1 << retry),
      ),
      () {
        _isolateRetries.remove(relay);
        unawaited(_connectIfDisconnected(relay));
      },
    );
  }

  void _cancelIsolateRetries() {
    for (final retry in _isolateRetries.values) {
      retry.cancel();
    }
    _isolateRetries.clear();
    _isolateRetryCounts.clear();
  }

  /// Marks [relay]'s current socket ready once its saved inbox subscription
  /// receives EOSE, then flushes pending requests onto that socket.
  ///
  /// Kind 24133 is ephemeral (NIP-01), and third-party bunker relays may
  /// process frames concurrently. Waiting for the saved subscription's EOSE
  /// confirms the inbox is active before any request is written, so an
  /// immediate reply cannot be dropped and a failed REQ write never releases
  /// pending requests (#8101).
  Future<void> _onSubscriptionReady(Relay relay) async {
    if (_isClosed ||
        _relaysSuspended ||
        relay.isSocketConnecting ||
        relay.relayStatus.connected != ClientConnected.connected) {
      return;
    }
    final generation = relay.connectionGeneration;
    _readyGenerations[relay] = generation;
    for (final requestId in _pendingRequests.keys.toList()) {
      await _writeRequest(relay, requestId, generation);
    }
  }

  Future<void> _writeRequest(
    Relay relay,
    String requestId,
    int generation,
  ) async {
    final request = _pendingRequests[requestId];
    if (request == null ||
        _isClosed ||
        _relaysSuspended ||
        !clock.now().isBefore(request.deadline) ||
        relay.isSocketConnecting ||
        relay.relayStatus.connected != ClientConnected.connected ||
        relay.connectionGeneration != generation ||
        _readyGenerations[relay] != generation ||
        request.sentGenerations[relay] == generation) {
      return;
    }
    request.sentGenerations[relay] = generation;
    final written = await relay.send(
      request.frame,
      queueIfFailed: false,
      skipReconnect: true,
      deadline: request.deadline,
    );
    if (!written) {
      if (request.sentGenerations[relay] == generation) {
        request.sentGenerations.remove(relay);
      }
      if (!clock.now().isBefore(request.deadline)) {
        return;
      }
      if (_readyGenerations[relay] == generation) {
        _readyGenerations.remove(relay);
      }
      // If the socket dropped right before its disconnect event reached
      // relayStatus, redial directly so the pending request is not stranded.
      if (!_isClosed &&
          !_relaysSuspended &&
          _pendingRequests.containsKey(requestId)) {
        if (!_isolateRetries.containsKey(relay)) {
          _isolateRetryCounts.remove(relay);
        }
        unawaited(_dialRelay(relay));
      }
    }
  }

  Future<List?> genQueryMsg() async {
    final filter = await _subscriptionFilter();
    if (filter == null) return null;
    final subscriptionId = StringUtil.rndSecureNameStr(12);
    _logger('[NIP46] genQueryMsg: subscription $subscriptionId filter=$filter');
    return ['REQ', subscriptionId, filter];
  }

  /// The kind-24133 filter for answers to this client from the paired
  /// remote signer, or null while the client key has no public key.
  Future<Map<String, dynamic>?> _subscriptionFilter() async {
    final pubkey = await localNostrSigner.getPublicKey();
    if (pubkey == null) {
      _logger('[NIP46] genQueryMsg: pubkey is null');
      return null;
    }
    final since = _subscriptionSinceTimestamp ??= _nowInSeconds();
    // The receive-side author check remains the backstop for a relay that
    // ignores this filter.
    return Filter(
      // 30 s earlier, for clock skew between this device and the bunker.
      since: since - 30,
      p: [pubkey],
      kinds: [EventKind.nostrRemoteSigning],
      authors: [info.remoteSignerPubkey],
    ).toJson();
  }

  static int _nowInSeconds() => clock.now().millisecondsSinceEpoch ~/ 1000;

  Future<String?> sendAndWaitForResult(
    NostrRemoteRequest request, {
    int timeout = 60,
  }) async {
    if (_isClosed) return null;

    var senderPubkey = await localNostrSigner.getPublicKey();
    if (_isClosed) return null;
    _logger(
      '[NIP46] sendAndWaitForResult: method=${request.method}, senderPubkey=${pubkeyForLogs(senderPubkey)}',
    );
    var content = await request.encrypt(
      localNostrSigner,
      info.remoteSignerPubkey,
    );
    _logger(
      '[NIP46] sendAndWaitForResult: encrypted content length=${content?.length ?? 0}',
    );
    if (StringUtil.isNotBlank(senderPubkey) && content != null) {
      Event? event = Event(senderPubkey!, EventKind.nostrRemoteSigning, [
        getRemoteSignerPubkeyTags(),
      ], content);
      event = await localNostrSigner.signEvent(event);
      if (event != null) {
        var json = ["EVENT", event.toJson()];
        _logger(
          '[NIP46] sendAndWaitForResult: sending event id=${event.id} to ${relays.length} relays',
        );

        if (_isClosed) {
          _logger(
            '[NIP46] sendAndWaitForResult: signer closed while signing, '
            'abandoning request',
          );
          return null;
        }

        // set completer to callbacks
        var completer = Completer<String?>();
        callbacks[request.id] = completer;

        final duration = Duration(seconds: timeout);
        final pending = _PendingRemoteRequest(
          request.method,
          json,
          clock.now().add(duration),
        );
        _pendingRequests[request.id] = pending;
        // An explicit request is active work even while the app is paused.
        // A preceding response may have suspended the now-idle sockets.
        _relaysSuspended = false;

        // Reconnect on demand if a previous dial failed. A socket still
        // dialing or awaiting EOSE sends this request once its inbox
        // subscription is confirmed live.
        for (final relay in relays) {
          final generation = _readyGenerations[relay];
          if (!relay.isSocketConnecting &&
              relay.relayStatus.connected == ClientConnected.connected &&
              generation != null &&
              generation == relay.connectionGeneration) {
            unawaited(_writeRequest(relay, request.id, generation));
          } else {
            if (relay.relayStatus.connected == ClientConnected.disconnect &&
                !_isolateRetries.containsKey(relay)) {
              _isolateRetryCounts.remove(relay);
            }
            unawaited(_connectIfDisconnected(relay));
          }
        }

        _logger(
          '[NIP46] sendAndWaitForResult: waiting for response with timeout=${timeout}s',
        );
        try {
          return await completer.future.timeout(
            duration,
            onTimeout: () {
              _logger(
                '[NIP46] sendAndWaitForResult: TIMEOUT waiting for response',
              );
              // Clean up callback and pending request on timeout
              callbacks.remove(request.id);
              _pendingRequests.remove(request.id);
              _openedAuthUrls.remove(request.id);
              _suspendRelaysIfIdle();
              throw TimeoutException(
                'Bunker request timed out after ${timeout}s',
                Duration(seconds: timeout),
              );
            },
          );
        } on TimeoutException {
          rethrow;
        }
      } else {
        _logger('[NIP46] sendAndWaitForResult: failed to sign event');
      }
    } else {
      _logger('[NIP46] sendAndWaitForResult: senderPubkey or content is null');
    }
    return null;
  }

  /// Throws [SignerRequestRefusedException] when the bunker answers with an
  /// error, [NostrRemoteSignerClosedException] after [close], and
  /// [TimeoutException] when the bunker does not answer.
  @override
  Future<String> decrypt(pubkey, ciphertext) =>
      _requireResult(NostrRemoteRequest("nip04_decrypt", [pubkey, ciphertext]));

  /// Throws as [decrypt] does.
  @override
  Future<String> encrypt(pubkey, plaintext) =>
      _requireResult(NostrRemoteRequest("nip04_encrypt", [pubkey, plaintext]));

  @override
  Future<String?> getPublicKey() async {
    return info.userPubkey;
  }

  @override
  Future<Map?> getRelays() async {
    var request = NostrRemoteRequest("get_relays", []);
    var result = await sendAndWaitForResult(request);
    if (StringUtil.isNotBlank(result)) {
      return jsonDecode(result!);
    }
    return null;
  }

  /// Throws as [decrypt] does.
  @override
  Future<String> nip44Decrypt(pubkey, ciphertext) =>
      _requireResult(NostrRemoteRequest("nip44_decrypt", [pubkey, ciphertext]));

  /// Throws as [decrypt] does.
  @override
  Future<String> nip44Encrypt(pubkey, plaintext) =>
      _requireResult(NostrRemoteRequest("nip44_encrypt", [pubkey, plaintext]));

  /// Sends [request] and returns the bunker's result, throwing in place of
  /// the `null` [sendAndWaitForResult] returns when nothing was sent.
  Future<String> _requireResult(NostrRemoteRequest request) async {
    final result = await sendAndWaitForResult(request);
    if (result != null) return result;
    if (_isClosed) throw const NostrRemoteSignerClosedException();
    throw StateError('NIP-46 ${request.method} request was not sent');
  }

  @override
  Future<Event?> signEvent(Event event) async {
    var eventJsonMap = event.toJson();
    eventJsonMap.remove("id");
    eventJsonMap.remove("pubkey");
    eventJsonMap.remove("sig");
    var eventJsonText = jsonEncode(eventJsonMap);
    // print("eventJsonText");
    // print(eventJsonText);
    var request = NostrRemoteRequest("sign_event", [eventJsonText]);
    var result = await sendAndWaitForResult(request);
    if (StringUtil.isNotBlank(result)) {
      // print("signEventResult");
      // print(result);
      var eventMap = jsonDecode(result!);
      return Event.fromJson(eventMap);
    }

    return null;
  }

  List<String>? _remotePubkeyTags;

  List<String> getRemoteSignerPubkeyTags() {
    _remotePubkeyTags ??= ["p", info.remoteSignerPubkey];
    return _remotePubkeyTags!;
  }

  /// Disconnects idle signer relays until [resume] or the next request.
  ///
  /// While a request awaits its response the relays stay connected, and they
  /// disconnect once the last pending request is answered or times out: the
  /// user approves in another app, and relays do not store the ephemeral
  /// response for a socket that comes back later.
  void pause() {
    if (_isClosed || _isPaused) return;
    _isPaused = true;
    _suspendRelaysIfIdle();
  }

  void _suspendRelaysIfIdle() {
    if (_isClosed ||
        !_isPaused ||
        _relaysSuspended ||
        _pendingRequests.isNotEmpty) {
      return;
    }
    _relaysSuspended = true;
    _readyGenerations.clear();
    _cancelIsolateRetries();
    for (final relay in relays) {
      unawaited(relay.disconnect());
    }
  }

  /// Restores the signer relays and their pending response subscriptions.
  void resume() {
    if (_isClosed || !_isPaused) return;
    _isPaused = false;
    _relaysSuspended = false;
    _isolateRetryCounts.clear();
    // Let a close or second pause on this turn take priority over redialing.
    scheduleMicrotask(() {
      for (final relay in relays) {
        unawaited(_connectIfDisconnected(relay));
      }
    });
  }

  /// Whether the signer is currently paused
  bool get isPaused => _isPaused;

  /// Takes a relay down for good.
  ///
  /// [Relay.disconnect] alone leaves the relay connectable: it closes the
  /// socket but keeps the connection manager, so a reconnect resuming later
  /// reuses it and opens a fresh socket plus heartbeat. [Relay.dispose] is
  /// what sets the disposed flag that makes the relay refuse that connect
  /// (#7962, guard added in #7367).
  void _shutDownRelay(Relay relay) {
    try {
      relay.disconnect();
      relay.dispose();
    } catch (e) {
      _logger(
        '[NIP46] error shutting down relay ${relay.relayStatus.addr}: $e',
      );
    }
  }

  @override
  void close() {
    _logger('[NIP46] close: closing signer and disconnecting all relays');
    _isClosed = true;

    // Disconnect all relays to stop reconnection attempts
    for (final relay in relays) {
      _shutDownRelay(relay);
    }
    relays.clear();

    // Clear all pending callbacks
    for (final completer in callbacks.values) {
      if (!completer.isCompleted) {
        completer.completeError(const NostrRemoteSignerClosedException());
      }
    }
    callbacks.clear();
    _pendingRequests.clear();
    _openedAuthUrls.clear();
    _seenResponseIds.clear();
    _readyGenerations.clear();
    _subscriptionIds.clear();
    _cancelIsolateRetries();
  }
}
