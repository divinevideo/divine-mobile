import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  group(EffectCatalogClient, () {
    EffectCatalogClient clientAnswering(
      Future<http.Response> Function(http.Request request) answer, {
      Duration timeout = const Duration(seconds: 5),
    }) => EffectCatalogClient(
      baseUrl: 'https://static.example/effects/v1',
      httpClient: MockClient(answer),
      timeout: timeout,
    );

    group('fetchCatalog', () {
      test('downloads the catalog as UTF-8', () async {
        late Uri asked;
        final client = clientAnswering((request) async {
          asked = request.url;
          // Without a charset, which http would read as Latin-1.
          return http.Response.bytes(utf8.encode('Frühling'), 200);
        });

        expect(await client.fetchCatalog(), 'Frühling');
        expect(
          asked.toString(),
          'https://static.example/effects/v1/catalog.json',
        );
      });

      test('throws on an error answer', () {
        final client = clientAnswering((_) async => http.Response('', 404));

        expect(
          client.fetchCatalog(),
          throwsA(
            isA<EffectCatalogDownloadException>().having(
              (error) => error.toString(),
              'text',
              contains('404'),
            ),
          ),
        );
      });

      test('throws without a network', () {
        final client = clientAnswering(
          (_) async => throw http.ClientException('no network'),
        );

        expect(
          client.fetchCatalog(),
          throwsA(isA<EffectCatalogDownloadException>()),
        );
      });

      test('throws when the server does not answer', () {
        final client = clientAnswering(
          (_) => Completer<http.Response>().future,
          timeout: Duration.zero,
        );

        expect(
          client.fetchCatalog(),
          throwsA(isA<EffectCatalogDownloadException>()),
        );
      });

      test('closes the connection of a server that stops sending, never comes '
          'to an end or answers with an error', () async {
        for (final (status, stalls) in [
          (200, true),
          (200, false),
          (404, true),
        ]) {
          final server = await ServerSocket.bind(
            InternetAddress.loopbackIPv4,
            0,
          );
          addTearDown(server.close);
          final closed = Completer<void>();
          server.listen((socket) {
            Timer? drip;
            socket
              ..done.ignore()
              ..listen(
                (_) {
                  socket.write(
                    'HTTP/1.1 $status \r\nContent-Length: 100000\r\n\r\n{',
                  );
                  if (stalls) return;
                  drip ??= Timer.periodic(
                    const Duration(milliseconds: 5),
                    (_) => socket.write(' '),
                  );
                },
                onError: (Object _) {},
                onDone: () {
                  drip?.cancel();
                  socket.destroy();
                  if (!closed.isCompleted) closed.complete();
                },
              );
          });
          final httpClient = http.Client();
          addTearDown(httpClient.close);
          final client = EffectCatalogClient(
            baseUrl: 'http://127.0.0.1:${server.port}',
            httpClient: httpClient,
            timeout: const Duration(milliseconds: 100),
          );

          await expectLater(
            client.fetchCatalog(),
            throwsA(isA<EffectCatalogDownloadException>()),
          );
          await expectLater(
            closed.future.timeout(const Duration(seconds: 5)),
            completes,
          );
        }
      });
    });

    group('fetchTable', () {
      test('downloads the file its hash names', () async {
        late Uri asked;
        final client = clientAnswering((request) async {
          asked = request.url;
          return http.Response.bytes([1, 2, 3], 200);
        });

        expect(await client.fetchTable('abc'), [1, 2, 3]);
        expect(asked.path, '/effects/v1/files/abc.png');
      });

      test('gives up on a file larger than any table', () {
        final client = clientAnswering(
          (_) async => http.Response.bytes(
            List.filled(EffectCatalogClient.maxTableBytes + 1, 0),
            200,
          ),
        );

        expect(
          client.fetchTable('abc'),
          throwsA(isA<EffectCatalogDownloadException>()),
        );
      });
    });

    group('fetchFile', () {
      test('downloads each file of a shader effect by its hash', () async {
        final asked = <String>[];
        final client = clientAnswering((request) async {
          asked.add(request.url.path);
          return http.Response.bytes([1, 2, 3], 200);
        });

        for (final file in CatalogFile.values) {
          expect(await client.fetchFile(file, 'abc'), [1, 2, 3]);
        }

        expect(asked, [
          '/effects/v1/files/abc.glsl',
          '/effects/v1/files/abc.metal',
        ]);
      });

      test('gives up on a file larger than the catalog allows', () {
        for (final file in CatalogFile.values) {
          final client = clientAnswering(
            (_) async => http.Response.bytes(
              List.filled(CatalogFile.maxBytes + 1, 0),
              200,
            ),
          );

          expect(
            client.fetchFile(file, 'abc'),
            throwsA(isA<EffectCatalogDownloadException>()),
          );
        }
      });
    });
  });
}
