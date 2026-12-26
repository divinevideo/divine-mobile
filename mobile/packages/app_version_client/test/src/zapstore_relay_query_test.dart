import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_version_client/app_version_client.dart';
import 'package:test/test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

void main() {
  group('fetchZapstoreReleases', () {
    late HttpServer server;
    late AppVersionClient client;
    late Completer<List<dynamic>> request;

    /// Starts a relay that answers the first query with [frames].
    Future<void> startRelay(List<List<Object?>> frames) async {
      request = Completer();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((incoming) async {
          final socket = await WebSocketTransformer.upgrade(incoming);
          final query = await socket.first as String;
          request.complete(jsonDecode(query) as List<dynamic>);
          for (final frame in frames) {
            socket.add(jsonEncode(frame));
          }
          await socket.close();
        });
      client = AppVersionClient(
        connectWebSocket: (_) => WebSocketChannel.connect(
          Uri.parse('ws://${server.address.address}:${server.port}'),
        ),
      );
    }

    tearDown(() async {
      client.dispose();
      await server.close(force: true);
    });

    List<Object?> release(
      String version, {
      String channel = 'main',
      String publisher = AppVersionConstants.zapstorePublisher,
    }) => [
      'EVENT',
      'divine-releases',
      {
        'kind': 30063,
        'pubkey': publisher,
        'tags': [
          ['i', 'co.openvine.app'],
          ['version', version],
          ['d', 'co.openvine.app@$version'],
          ['c', channel],
          ['f', 'android-arm64-v8a'],
        ],
        'content': '',
      },
    ];
    const endOfList = ['EOSE', 'divine-releases'];

    test("returns the releases Divine's key listed", () async {
      await startRelay([release('1.0.45'), release('1.0.44'), endOfList]);

      expect(
        await client.fetchZapstoreReleases(),
        equals(const [
          ZapstoreRelease(version: '1.0.45', platforms: ['android-arm64-v8a']),
          ZapstoreRelease(version: '1.0.44', platforms: ['android-arm64-v8a']),
        ]),
      );
      final [verb, _, filter] = await request.future;
      expect(verb, equals('REQ'));
      expect(
        (filter as Map<String, dynamic>)['authors'],
        equals([AppVersionConstants.zapstorePublisher]),
      );
    });

    test('leaves out releases Zapstore does not offer to everybody', () async {
      await startRelay([
        release('1.0.47', publisher: '0' * 64),
        release('1.0.46', channel: 'beta'),
        release('1.0.45'),
        endOfList,
      ]);

      final releases = await client.fetchZapstoreReleases();

      expect(releases.map((r) => r.version), equals(['1.0.45']));
    });

    test('throws when the relay refuses the query', () async {
      await startRelay([
        ['CLOSED', 'divine-releases', 'error: busy'],
      ]);

      await expectLater(
        client.fetchZapstoreReleases(),
        throwsA(isA<AppVersionFetchException>()),
      );
    });

    test('throws when the relay goes away before the list ends', () async {
      await startRelay([release('1.0.45')]);

      await expectLater(
        client.fetchZapstoreReleases(),
        throwsA(isA<AppVersionFetchException>()),
      );
    });

    test('throws when the relay cannot be reached', () async {
      await startRelay([endOfList]);
      await server.close(force: true);

      await expectLater(
        client.fetchZapstoreReleases(),
        throwsA(isA<AppVersionFetchException>()),
      );
    });
  });
}
