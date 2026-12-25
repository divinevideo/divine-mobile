// ABOUTME: Relay implementation that runs in a separate isolate for performance.
// ABOUTME: Handles JSON decoding and event signature checks off the main thread.

import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:clock/clock.dart';

import 'client_connected.dart';
import 'read_scope.dart';
import 'relay.dart';
import 'relay_isolate_worker.dart';

// The real relay, whick is run in other isolate.
// It can move jsonDecode and event id check and sign check from main Isolate
class RelayIsolate extends Relay {
  bool eventSignCheck;

  String? relayNetwork;

  RelayIsolate(
    super.url,
    super.relayStatus, {
    this.eventSignCheck = false,
    this.relayNetwork,
  });

  Isolate? isolate;

  ReceivePort? subToMainReceivePort;

  SendPort? mainToSubSendPort;

  Completer<bool>? relayConnectResultComplete;

  bool _disposed = false;
  bool _connectionIsFresh = true;
  // A reply from a socket being torn down cannot complete the next dial.
  int _connectionAttempt = 0;

  @override
  bool get connectionIsFresh => _connectionIsFresh;

  @override
  Future<bool> doConnect() async {
    if (_disposed) return false;
    if (relayStatus.connected == ClientConnected.connected) {
      _connectionIsFresh = false;
      return true;
    }
    final connecting = relayConnectResultComplete;
    if (connecting != null) return connecting.future;

    _connectionIsFresh = true;
    _connectionAttempt++;
    relayStatus.connected = ClientConnected.connecting;
    final result = relayConnectResultComplete = Completer();
    if (subToMainReceivePort == null) {
      getRelayInfo(url);
      final port = subToMainReceivePort = ReceivePort("relay_stm_$url");
      subToMainListener(port);
      try {
        final spawned = await Isolate.spawn(
          RelayIsolateWorker.runRelayIsolate,
          RelayIsolateConfig(
            url: url,
            subToMainSendPort: port.sendPort,
            eventCheck: eventSignCheck,
            network: relayNetwork,
          ),
        );
        if (_disposed) {
          spawned.kill();
        } else {
          isolate = spawned;
        }
      } catch (_) {
        port.close();
        subToMainReceivePort = null;
        rethrow;
      }
    } else {
      _sendConnect();
    }
    return result.future;
  }

  void _sendConnect() {
    mainToSubSendPort?.send((RelayIsolateMsgs.connect, _connectionAttempt));
  }

  @override
  Future<void> disconnect() async {
    if (relayStatus.connected == ClientConnected.disconnect) return;
    relayStatus.connected = ClientConnected.disconnect;
    _connectionAttempt++;
    _relayConnectComplete(false);
    mainToSubSendPort?.send((RelayIsolateMsgs.disConnect, _connectionAttempt));
    relayStatusCallback?.call();
  }

  /// Sends a message to the relay via its isolate.
  ///
  /// [skipReconnect] is accepted for API compatibility with [Relay.send]
  /// but has no effect here: the worker isolate never redials on its own, so
  /// the owner reconnects through [connect].
  @override
  Future<bool> send(
    List message, {
    bool queueIfFailed = true,
    bool skipReconnect = false,
    DateTime? deadline,
  }) async {
    if (message is GuardedPublishFrame) return false;
    if (message is ScopedReadRequest && !message.scope.canRead) return false;
    if (deadline != null && !clock.now().isBefore(deadline)) {
      return false;
    }

    if (mainToSubSendPort == null) {
      if (queueIfFailed) {
        pendingMessages.add(message);
      }
      return false;
    }

    try {
      // Defensive serialization: Ensure all data is JSON-serializable
      final sanitizedMessage = sanitizeForJson(message);
      final encoded = jsonEncode(sanitizedMessage);
      if (deadline != null && !clock.now().isBefore(deadline)) {
        return false;
      }
      mainToSubSendPort!.send(encoded);
      return true;
    } catch (e) {
      if (queueIfFailed &&
          !(message is ScopedReadRequest && !message.scope.canRead)) {
        pendingMessages.add(message);
      }
      onError(e.toString(), reconnect: true);
    }

    return false;
  }

  /// Recursively sanitize data structures to ensure JSON serializability
  dynamic sanitizeForJson(dynamic data) {
    if (data == null) {
      return null;
    } else if (data is String || data is num || data is bool) {
      return data;
    } else if (data is List) {
      return data.map((item) => sanitizeForJson(item)).toList();
    } else if (data is Map) {
      final result = <String, dynamic>{};
      data.forEach((key, value) {
        // Ensure keys are strings
        final stringKey = key.toString();
        result[stringKey] = sanitizeForJson(value);
      });
      return result;
    } else {
      // For any other type, try to convert to JSON-compatible format
      try {
        // If it has a toJson method, use it
        if (data.toJson != null) {
          return sanitizeForJson(data.toJson());
        }
      } catch (e) {
        // Ignore toJson errors and fall through
      }

      // As last resort, convert to string
      return data.toString();
    }
  }

  void subToMainListener(ReceivePort receivePort) {
    receivePort.listen((message) {
      if (message case (final int status, final int attempt)) {
        if (attempt != _connectionAttempt) return;
        if (status == RelayIsolateMsgs.connected) {
          relayStatus.connected = ClientConnected.connected;
          relayStatusCallback?.call();
          _relayConnectComplete(true);
        } else if (status == RelayIsolateMsgs.disConnected) {
          onError("Websocket error $url", reconnect: true);
          _relayConnectComplete(false);
        }
      } else if (message is List && onMessage != null) {
        onMessage!(this, message);
      } else if (message is SendPort) {
        mainToSubSendPort = message;
        if (relayConnectResultComplete != null) _sendConnect();
      }
    });
  }

  void _relayConnectComplete(bool result) {
    if (relayConnectResultComplete != null) {
      relayConnectResultComplete!.complete(result);
      relayConnectResultComplete = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _relayConnectComplete(false);
    subToMainReceivePort?.close();
    mainToSubSendPort = null;
    isolate?.kill();
    super.dispose();
  }
}

class RelayIsolateConfig {
  final String url;
  final SendPort subToMainSendPort;
  final bool eventCheck;
  String? network;

  RelayIsolateConfig({
    required this.url,
    required this.subToMainSendPort,
    required this.eventCheck,
    this.network,
  });
}

class RelayIsolateMsgs {
  static const int connect = 1;

  static const int disConnect = 2;

  static const int connected = 101;

  static const int disConnected = 102;
}
