// ABOUTME: Platform-specific WebSocketChannelFactory implementation.
// ABOUTME: Handles custom SSL certificate handling for non-web platforms.

import 'package:web_socket_channel/web_socket_channel.dart';

import 'relay_base_web.dart' if (dart.library.io) 'relay_base_io.dart';
import 'web_socket_connection_manager.dart';

/// {@template platform_websocket_channel_factory}
/// Platform-aware WebSocket channel factory.
///
/// On non-web platforms (iOS, Android, desktop), wss:// connections use
/// platform certificate validation for remote hosts and tolerate
/// self-signed certificates only for local-stack loopback hosts.
/// On web platform, uses standard WebSocket.connect().
/// {@endtemplate}
class PlatformWebSocketChannelFactory implements WebSocketChannelFactory {
  /// {@macro platform_websocket_channel_factory}
  const PlatformWebSocketChannelFactory({
    this.pingInterval = defaultWebSocketPingInterval,
  });

  /// Interval at which native sockets send WebSocket ping control frames.
  final Duration? pingInterval;

  @override
  WebSocketChannel create(Uri uri) {
    return uri.scheme == 'wss'
        ? createSecureWebSocketChannel(uri, pingInterval: pingInterval)
        : createWebSocketChannel(uri, pingInterval: pingInterval);
  }
}
