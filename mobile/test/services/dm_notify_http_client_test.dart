// ABOUTME: Tests the HTTP client that asks a Divine relay to alert a DM
// ABOUTME: recipient, and the per-environment notify wiring.

import 'dart:async';
import 'dart:convert';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/services/dm_notify_http_client.dart';
import 'package:unified_logger/unified_logger.dart';

final Uri _url = Uri.parse('https://relay.divine.video/api/dm/notify');
final String _body = '{"wrapId":"${'a' * 64}","ticket":"${'b' * 64}"}';
const _authorization = 'Nostr c2lnbmVk';

Future<DmNotifyOutcome> _send(
  Future<http.Response> Function(http.Request request) handler, {
  Duration timeout = const Duration(seconds: 10),
}) => DmNotifyHttpClient(
  httpClient: MockClient(handler),
  timeout: timeout,
).send(url: _url, body: _body, authorization: _authorization);

void main() {
  group(DmNotifyHttpClient, () {
    group('send', () {
      test('POSTs the exact body bytes with the authorization', () async {
        late http.Request seen;

        final outcome = await _send((request) async {
          seen = request;
          return http.Response('', 202);
        });

        expect(outcome, DmNotifyOutcome.accepted);
        expect(seen.method, 'POST');
        expect(seen.url, _url);
        expect(seen.headers['Authorization'], _authorization);
        expect(seen.headers['Content-Type'], 'application/json');
        expect(seen.bodyBytes, utf8.encode(_body));
        // Authorization covers this exact URL, including its path.
        expect(seen.followRedirects, isFalse);
      });

      test('keeps credentials on the URL named in the proof', () async {
        late http.Request sent;
        final outcome = await _send((request) async {
          sent = request;
          return http.Response('', 307, headers: {'location': '/other'});
        });

        expect(sent.followRedirects, isFalse);
        expect(outcome, DmNotifyOutcome.rejected);
      });

      test('reports a refusal the relay will repeat as rejected', () async {
        for (final status in [400, 401, 403, 404, 410]) {
          expect(
            await _send((_) async => http.Response('', status)),
            DmNotifyOutcome.rejected,
            reason: 'status $status',
          );
        }
      });

      test('reports an overloaded or failing relay as retryable', () async {
        for (final status in [408, 429, 500, 502, 503]) {
          expect(
            await _send((_) async => http.Response('', status)),
            DmNotifyOutcome.retryable,
            reason: 'status $status',
          );
        }
      });

      test('reports an unreachable relay as retryable instead of '
          'throwing', () async {
        expect(
          await _send((_) async => throw http.ClientException('offline')),
          DmNotifyOutcome.retryable,
        );
      });

      test('reports a relay that does not answer in time as '
          'retryable', () async {
        final never = Completer<http.Response>();

        expect(
          await _send((_) => never.future, timeout: Duration.zero),
          DmNotifyOutcome.retryable,
        );
      });

      group('logging', () {
        setUp(() async {
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
        });

        List<String> clientWarnings() => [
          for (final entry in LogCaptureService().getRecentLogs(
            minLevel: LogLevel.warning,
          ))
            if (entry.name == 'DmNotifyHttpClient') entry.message,
        ];

        // The wrap id is in the body beside the ticket: a log without it
        // carries no part of the body.
        Future<void> expectNoBodyLogged() async {
          final logs = (await LogCaptureService().getAllLogsAsText()).join(
            '\n',
          );
          expect(logs, isNot(contains('a' * 64)));
          expect(logs, isNot(contains('b' * 64)));
        }

        test('logs the status of a refused request, never its body', () async {
          for (final status in [400, 503]) {
            await _send((_) async => http.Response(_body, status));
          }

          expect(clientWarnings(), [
            contains('HTTP 400'),
            contains('HTTP 503'),
          ]);
          await expectNoBodyLogged();
        });

        test('logs the type of a failure to reach the relay, never its '
            'body', () async {
          // An error that quotes the request it could not send.
          await _send(
            (_) async => throw http.ClientException('could not send $_body'),
          );
          await _send(
            (_) => Completer<http.Response>().future,
            timeout: Duration.zero,
          );

          expect(clientWarnings(), [
            contains('ClientException'),
            contains('TimeoutException'),
          ]);
          await expectNoBodyLogged();
        });

        test('logs nothing for an accepted request', () async {
          await _send((_) async => http.Response('', 202));

          expect(clientWarnings(), isEmpty);
        });
      });
    });
  });

  group('dmNotifyConfigFor', () {
    test('posts to the relay host of production and names its relay', () {
      final config = dmNotifyConfigFor(
        environment: EnvironmentConfig.production,
        client: DmNotifyHttpClient(
          httpClient: MockClient((_) async {
            return http.Response('', 200);
          }),
        ),
        isFlagOn: () => false,
        isFlagLoaded: () => true,
        isRestricted: () => false,
      );

      expect(config.url, Uri.parse('https://relay.divine.video/api/dm/notify'));
      expect(config.relayUrl, 'wss://relay.divine.video');
      expect(config.status(), DmNotifyStatus.disabled);
    });

    test('follows the environment to its own relay', () {
      final config = dmNotifyConfigFor(
        environment: const EnvironmentConfig(
          environment: AppEnvironment.staging,
        ),
        client: DmNotifyHttpClient(
          httpClient: MockClient((_) async {
            return http.Response('', 200);
          }),
        ),
        isFlagOn: () => true,
        isFlagLoaded: () => true,
        isRestricted: () => false,
      );

      expect(
        config.url,
        Uri.parse('https://relay.staging.divine.video/api/dm/notify'),
      );
      expect(config.relayUrl, 'wss://relay.staging.divine.video');
    });

    group('status', () {
      DmNotifyConfig configWith({
        required bool flagOn,
        required bool restricted,
        bool loaded = true,
      }) => dmNotifyConfigFor(
        environment: EnvironmentConfig.production,
        client: DmNotifyHttpClient(
          httpClient: MockClient((_) async => http.Response('', 200)),
        ),
        isFlagOn: () => flagOn,
        isFlagLoaded: () => loaded,
        isRestricted: () => restricted,
      );

      test('is enabled while the flag is on for an unrestricted account', () {
        expect(
          configWith(flagOn: true, restricted: false).status(),
          DmNotifyStatus.enabled,
        );
      });

      test('is disabled for a protected minor, whatever the flag says', () {
        expect(
          configWith(flagOn: true, restricted: true, loaded: false).status(),
          DmNotifyStatus.disabled,
        );
      });

      test('is disabled while the loaded flag is off', () {
        expect(
          configWith(flagOn: false, restricted: false).status(),
          DmNotifyStatus.disabled,
        );
      });

      test('is unknown until the flag is loaded', () {
        expect(
          configWith(flagOn: false, restricted: false, loaded: false).status(),
          DmNotifyStatus.unknown,
        );
      });
    });
  });
}
