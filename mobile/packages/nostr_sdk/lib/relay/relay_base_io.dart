// ABOUTME: Platform-specific implementation for non-web platforms (iOS, Android, desktop)
// ABOUTME: Owns TLS upgrade clients and sets up WebSocket ping/pong liveness.

import 'dart:io';

import 'package:nostr_sdk/utils/loopback_host.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import 'web_socket_defaults.dart';

/// Creates a WebSocket channel for non-web platforms.
///
/// Remote hosts go through platform certificate validation; self-signed
/// certificates are tolerated only for local-stack loopback hosts in debug
/// builds.
HttpClient createSecureWebSocketHttpClient() {
  final httpClient = HttpClient();
  httpClient.badCertificateCallback = (cert, host, port) =>
      allowsLocalBadCertificateHost(host);
  return httpClient;
}

/// Creates a WebSocket channel for non-web platforms.
WebSocketChannel createSecureWebSocketChannel(
  Uri wsUrl, {
  Duration? pingInterval,
  Duration connectionTimeout = defaultWebSocketConnectionTimeout,
}) {
  final httpClient = createSecureWebSocketHttpClient();
  final socket = WebSocket.connect(wsUrl.toString(), customClient: httpClient)
      .timeout(connectionTimeout)
      .then((socket) => socket..pingInterval = pingInterval)
      // The upgraded socket has already been detached from this client.
      // Closing the client also aborts a stalled or failed upgrade.
      .whenComplete(() => httpClient.close(force: true));
  return IOWebSocketChannel(socket);
}

/// Creates a standard WebSocket channel for non-web platforms.
WebSocketChannel createWebSocketChannel(Uri wsUrl, {Duration? pingInterval}) {
  return IOWebSocketChannel.connect(wsUrl, pingInterval: pingInterval);
}
