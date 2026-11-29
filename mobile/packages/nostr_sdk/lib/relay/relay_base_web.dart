// ABOUTME: Platform-specific implementation for web platform
// ABOUTME: Provides WebSocket channel creation without dart:io dependencies

import 'package:web_socket_channel/web_socket_channel.dart';

import 'web_socket_defaults.dart';

/// Creates a WebSocket channel for web platform (no custom SSL handling needed)
WebSocketChannel createSecureWebSocketChannel(
  Uri wsUrl, {
  Duration? pingInterval,
  Duration connectionTimeout = defaultWebSocketConnectionTimeout,
}) {
  // Browser WebSocket clients do not expose control-frame pings.
  return WebSocketChannel.connect(wsUrl);
}

/// Creates a standard WebSocket channel for web platform
WebSocketChannel createWebSocketChannel(Uri wsUrl, {Duration? pingInterval}) {
  // Browser WebSocket clients do not expose control-frame pings.
  return WebSocketChannel.connect(wsUrl);
}
