// ABOUTME: Verifies where a DM notify POST goes when the signed endpoint
// ABOUTME: redirects to another path on the same HTTP server.

@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_notify_http_client.dart';

// Use the real VM transport for this client inside Flutter's test environment.
class _LoopbackHttpOverrides extends HttpOverrides {}

void main() {
  group('DmNotifyHttpClient redirects', () {
    for (final status in [
      HttpStatus.temporaryRedirect,
      HttpStatus.permanentRedirect,
    ]) {
      test(
        'a $status response sends no request to the unsigned path',
        () async {
          final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
          addTearDown(() => server.close(force: true));
          final signedUrl = Uri(
            scheme: 'http',
            host: server.address.address,
            port: server.port,
            path: dmNotifyPath,
          );
          final unsignedUrl = signedUrl.replace(path: '/unsigned');
          final urls = <Uri>[];
          final bodies = <List<int>>[];
          final methods = <String>[];
          final authorizations = <String?>[];
          server.listen((request) async {
            urls.add(request.requestedUri);
            methods.add(request.method);
            authorizations.add(
              request.headers.value(HttpHeaders.authorizationHeader),
            );
            bodies.add(
              await request.fold(<int>[], (bytes, data) => bytes..addAll(data)),
            );
            if (request.requestedUri == signedUrl) {
              request.response.statusCode = status;
              request.response.headers.set(
                HttpHeaders.locationHeader,
                unsignedUrl.toString(),
              );
            } else {
              request.response.statusCode = HttpStatus.accepted;
            }
            await request.response.close();
          });

          final client = HttpOverrides.runWithHttpOverrides(
            DmNotifyHttpClient.new,
            _LoopbackHttpOverrides(),
          );
          addTearDown(client.close);
          const body = '{"wrapId": "synthetic-wrap", "ticket": "test-only"}\n';
          const authorization = 'Nostr Zml4dHVyZQ==';
          final outcome = await client.send(
            url: signedUrl,
            body: body,
            authorization: authorization,
          );

          expect(urls, [signedUrl]);
          expect(methods, ['POST']);
          expect(authorizations, [authorization]);
          expect(bodies, [utf8.encode(body)]);
          expect(outcome, DmNotifyOutcome.rejected);
        },
      );
    }
  });
}
