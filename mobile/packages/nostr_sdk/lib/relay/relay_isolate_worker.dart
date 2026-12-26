import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:isolate';

import 'package:flutter_socks_proxy/socks_proxy.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../event.dart';
import '../utils/string_util.dart';
import 'relay_isolate.dart';
import 'web_socket_connection_manager.dart';

class RelayIsolateWorker {
  RelayIsolateConfig config;

  ({WebSocketChannel channel, int attempt})? _socket;

  RelayIsolateWorker({required this.config});

  void run() {
    final network = config.network?.trim();
    if (StringUtil.isNotBlank(network)) {
      SocksProxy.initProxy(proxy: network!);
    }

    final receivePort = ReceivePort();
    config.subToMainSendPort.send(receivePort.sendPort);
    receivePort.listen(onMainToSubMessage);
  }

  Future<void> onMainToSubMessage(dynamic message) async {
    if (message is String) {
      final socket = _socket;
      if (socket == null) return;
      try {
        socket.channel.sink.add(message);
      } catch (e) {
        log('WebSocket send failed: $e');
        _socketEnded(socket.channel, socket.attempt);
      }
    } else if (message case (final int command, final int attempt)) {
      if (command == RelayIsolateMsgs.disConnect) {
        unawaited(_closeSocket());
      } else if (command == RelayIsolateMsgs.connect) {
        await _connect(attempt);
      }
    }
  }

  static void runRelayIsolate(RelayIsolateConfig config) {
    RelayIsolateWorker(config: config).run();
  }

  Future<void> _connect(int attempt) async {
    unawaited(_closeSocket());
    final WebSocketChannel channel;
    try {
      channel = const DefaultWebSocketChannelFactory().create(
        Uri.parse(config.url),
      );
    } catch (e) {
      log('WebSocket creation failed: $e');
      config.subToMainSendPort.send((RelayIsolateMsgs.disConnected, attempt));
      return;
    }
    _socket = (channel: channel, attempt: attempt);
    try {
      await channel.ready;
      if (!identical(channel, _socket?.channel)) return;
      channel.stream.listen(
        (message) {
          if (!identical(channel, _socket?.channel)) return;
          final json = jsonDecode(message) as List<dynamic>;
          if (config.eventCheck && json.length > 2 && json[0] == 'EVENT') {
            final event = Event.fromJson(json[2] as Map<String, dynamic>);
            if (!event.isValid || !event.isSigned) return;
          }
          config.subToMainSendPort.send(json);
        },
        onError: (Object error) => _socketEnded(channel, attempt),
        onDone: () => _socketEnded(channel, attempt),
      );
      config.subToMainSendPort.send((RelayIsolateMsgs.connected, attempt));
    } catch (e) {
      log('WebSocket connection failed: ${config.url}: $e');
      _socketEnded(channel, attempt);
    }
  }

  void _socketEnded(WebSocketChannel channel, int attempt) {
    if (!identical(channel, _socket?.channel)) return;
    unawaited(_closeSocket());
    config.subToMainSendPort.send((RelayIsolateMsgs.disConnected, attempt));
  }

  Future<void> _closeSocket() async {
    final channel = _socket?.channel;
    // Detach before awaiting the old handshake so a rapid resume can dial.
    _socket = null;
    if (channel == null) return;
    try {
      await channel.sink.close();
    } catch (e) {
      log('WebSocket close failed: $e');
    }
  }
}
