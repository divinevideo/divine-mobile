// ABOUTME: Exercises the production TLS WebSocket factory on loopback.
// ABOUTME: OpenSSL generates a disposable certificate; no keys are checked in.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:nostr_sdk/relay/platform_websocket_factory.dart';
import 'package:nostr_sdk/relay/relay_base.dart';
import 'package:nostr_sdk/relay/relay_status.dart';
import 'package:nostr_sdk/relay/web_socket_connection_manager.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/status.dart' as status;

void main() {
  group('production TLS sockets', () {
    late Directory directory;
    late SecurityContext context;
    setUpAll(() async {
      directory = await Directory.systemTemp.createTemp('nostr-loopback-tls-');
      final key = '${directory.path}/key.pem';
      final cert = '${directory.path}/cert.pem';
      final generated = await Process.run('openssl', [
        'req',
        '-x509',
        '-newkey',
        'rsa:2048',
        '-nodes',
        '-keyout',
        key,
        '-out',
        cert,
        '-days',
        '1',
        '-subj',
        '/CN=localhost',
      ]);
      expect(
        generated.exitCode,
        0,
        reason: 'OpenSSL creates the loopback fixture',
      );
      context = SecurityContext()
        ..useCertificateChain(cert)
        ..usePrivateKey(key);
    });
    tearDownAll(() async {
      await directory.delete(recursive: true);
    });

    test(
      'a missing TLS peer PONG closes the native connection',
      () => _withRealHttp(() async {
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          context,
        );
        addTearDown(() => server.close(force: true));
        final upgraded = Completer<Socket>();
        final requests = server.listen(
          (request) => upgraded.complete(_upgradeSocket(request)),
        );
        addTearDown(requests.cancel);
        final channel = const PlatformWebSocketChannelFactory(
          pingInterval: Duration(milliseconds: 50),
        ).create(Uri.parse('wss://127.0.0.1:${server.port}'));
        addTearDown(channel.sink.close);
        await channel.ready;
        final socket = await upgraded.future;
        addTearDown(socket.destroy);
        final response = expectLater(
          channel.stream.first.timeout(const Duration(seconds: 2)),
          throwsStateError,
        );
        final frame = await socket.first.timeout(const Duration(seconds: 2));
        expect(frame.first, 0x89);
        await response;
        expect(channel.closeCode, status.goingAway);
      }),
    );

    test(
      'a healthy TLS peer remains usable across control pings',
      () => _withRealHttp(() async {
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          context,
        );
        addTearDown(() => server.close(force: true));
        final upgraded = Completer<Socket>();
        final requests = server.listen(
          (request) => upgraded.complete(_upgradeSocket(request)),
        );
        addTearDown(requests.cancel);
        // Allow the native client and loopback peer to process PONG even
        // while other package tests are using the runner.
        final channel = const PlatformWebSocketChannelFactory(
          pingInterval: Duration(seconds: 1),
        ).create(Uri.parse('wss://127.0.0.1:${server.port}'));
        addTearDown(channel.sink.close);
        await channel.ready;
        final socket = await upgraded.future;
        addTearDown(socket.destroy);
        final bytes = StreamIterator(socket.expand((chunk) => chunk));
        addTearDown(bytes.cancel);
        for (var round = 0; round < 2; round++) {
          final payload = await _readPing(bytes);
          socket.add([0x8a, payload.length, ...payload]);
          await socket.flush();
        }
        final response = channel.stream.first.timeout(
          const Duration(seconds: 3),
        );
        final message = utf8.encode('still connected');
        socket.add([0x81, message.length, ...message]);
        expect(await response, 'still connected');
        expect(channel.closeCode, isNull);
      }),
    );

    test(
      'the configured TLS upgrade budget can exceed ten seconds',
      () => _withRealHttp(() async {
        final server = await HttpServer.bindSecure(
          InternetAddress.loopbackIPv4,
          0,
          context,
        );
        addTearDown(() => server.close(force: true));
        final permitUpgrade = Completer<void>();
        Timer? upgradeTimer;
        addTearDown(() {
          upgradeTimer?.cancel();
          if (!permitUpgrade.isCompleted) permitUpgrade.complete();
        });
        final sockets = <WebSocket>[];
        addTearDown(() async {
          for (final socket in sockets) {
            await socket.close();
          }
        });
        final requests = server.listen((request) async {
          if (!WebSocketTransformer.isUpgradeRequest(request)) {
            request.response.statusCode = HttpStatus.notFound;
            await request.response.close();
            return;
          }
          upgradeTimer = Timer(
            const Duration(seconds: 11),
            permitUpgrade.complete,
          );
          await permitUpgrade.future;
          try {
            final socket = await WebSocketTransformer.upgrade(request);
            sockets.add(socket);
            socket.listen((_) {});
          } on Object {
            // The old hard-coded timeout closes this fixture's pending upgrade.
          }
        });
        addTearDown(requests.cancel);
        final url = 'wss://127.0.0.1:${server.port}';
        final relay = RelayBase(
          url,
          RelayStatus(url),
          connectionConfig: const WebSocketConfig(
            connectionTimeout: Duration(seconds: 15),
          ),
        );
        addTearDown(relay.dispose);
        expect(await relay.connect(), isTrue);
      }),
      timeout: const Timeout(Duration(seconds: 25)),
    );
  });
}

Future<Socket> _upgradeSocket(HttpRequest request) async {
  final key = request.headers.value('sec-websocket-key');
  final accept = sha1.convert(
    ascii.encode('${key}258EAFA5-E914-47DA-95CA-C5AB0DC85B11'),
  );
  request.response
    ..statusCode = HttpStatus.switchingProtocols
    ..headers.set('connection', 'Upgrade')
    ..headers.set('upgrade', 'websocket')
    ..headers.set('sec-websocket-accept', base64.encode(accept.bytes));
  return request.response.detachSocket();
}

/// Reads one masked client PING, including its payload for the matching PONG.
Future<List<int>> _readPing(StreamIterator<int> bytes) async {
  Future<int> nextByte() async {
    expect(await bytes.moveNext().timeout(const Duration(seconds: 4)), isTrue);
    return bytes.current;
  }

  expect(await nextByte(), 0x89);
  final maskedLength = await nextByte();
  expect(maskedLength, inInclusiveRange(0x80, 0xfd));
  final mask = [for (var i = 0; i < 4; i++) await nextByte()];
  final length = maskedLength & 0x7f;
  return [for (var i = 0; i < length; i++) (await nextByte()) ^ mask[i % 4]];
}

// A merged Flutter test runner may already have installed its HTTP-400 mock.
// Keep the real client local to these socket tests rather than mutating that
// shared override or opting out of the optimized runner.
class _NativeHttpOverrides extends HttpOverrides {}

Future<void> _withRealHttp(Future<void> Function() body) =>
    HttpOverrides.runWithHttpOverrides(body, _NativeHttpOverrides());
