import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:quest_api_client/quest_api_client.dart';
import 'package:test/test.dart';

import '../helpers/fixtures.dart';

const _pubkey =
    'a1b2c3d4e5f60718293a4b5c6d7e8f90a1b2c3d4e5f60718293a4b5c6d7e8f90';
const _otherPubkey =
    'f0e1d2c3b4a5968778695a4b3c2d1e0ff0e1d2c3b4a5968778695a4b3c2d1e0f';

class _AuthCall {
  _AuthCall(this.url, this.method, this.body);

  final Uri url;
  final String method;
  final String? body;
}

void main() {
  group(QuestApiClient, () {
    late List<http.BaseRequest> requests;
    late List<_AuthCall> authCalls;
    late String signer;
    late Future<http.Response> Function(http.Request request) respond;

    QuestApiClient buildClient({
      bool authorizes = true,
      Duration timeout = QuestApiClient.defaultTimeout,
      Uri? baseUri,
    }) {
      return QuestApiClient(
        baseUri: baseUri,
        timeout: timeout,
        httpClient: MockClient((request) {
          requests.add(request);
          return respond(request);
        }),
        authorize: ({required url, required method, body}) async {
          authCalls.add(_AuthCall(url, method, body));
          if (!authorizes) return null;
          return QuestAuthorization(
            authorizationHeader: 'Nostr signed-$method',
            signerPubkey: signer,
          );
        },
      );
    }

    setUp(() {
      requests = [];
      authCalls = [];
      signer = _pubkey;
      respond = (_) async =>
          http.Response(loadFixtureText('progress_active.json'), 200);
    });

    test('defaults to the production base URL', () {
      expect(
        QuestApiClient.defaultBaseUri,
        equals(Uri.parse('https://badges.divine.video/v1/quests/thirty-days')),
      );
    });

    group('fetchProgress', () {
      test('signs the full URL, including the time zone query', () async {
        final client = buildClient();

        await client.fetchProgress(
          pubkey: _pubkey,
          timeZone: 'America/Argentina/Buenos_Aires',
        );

        final expected = Uri.parse(
          'https://badges.divine.video/v1/quests/thirty-days/progress'
          '?tz=America%2FArgentina%2FBuenos_Aires',
        );
        expect(authCalls.single.url, equals(expected));
        expect(authCalls.single.method, equals('GET'));
        expect(authCalls.single.body, isNull);
        expect(requests.single.url, equals(expected));
        expect(requests.single.method, equals('GET'));
        expect(
          requests.single.headers['Authorization'],
          equals('Nostr signed-GET'),
        );
        expect(requests.single.followRedirects, isFalse);
      });

      test('returns the parsed progress and the exact body text', () async {
        final body = loadFixtureText('progress_active.json');
        final client = buildClient();

        final document = await client.fetchProgress(
          pubkey: _pubkey,
          timeZone: 'Europe/London',
        );

        expect(document.json, equals(body));
        expect(
          document.progress,
          equals(QuestProgress.fromJson(jsonDecode(body))),
        );
      });

      test('keeps an unknown quest id from a newer server', () async {
        respond = (_) async =>
            http.Response(loadFixtureText('progress_unknown_quest.json'), 200);
        final client = buildClient();

        final document = await client.fetchProgress(
          pubkey: _pubkey,
          timeZone: 'Europe/London',
        );

        final known = {
          for (final day in QuestProgress.fromJson(
            loadFixture('progress_active.json'),
          )!.days)
            day.questId,
        };
        expect(
          document.progress.days
              .map((d) => d.questId)
              .where((id) => !known.contains(id)),
          isNotEmpty,
        );
      });

      test('resolves paths under a base URL with a trailing slash', () async {
        final client = buildClient(
          baseUri: Uri.parse('https://staging.example/v1/quests/thirty-days/'),
        );

        await client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC');

        expect(
          requests.single.url,
          equals(
            Uri.parse(
              'https://staging.example/v1/quests/thirty-days/progress?tz=UTC',
            ),
          ),
        );
      });

      test('throws $QuestApiError with the parsed code on failure', () async {
        respond = (_) async =>
            http.Response(loadFixtureText('error_quest_locked.json'), 409);
        final client = buildClient();

        await expectLater(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(
            isA<QuestApiError>()
                .having((e) => e.statusCode, 'statusCode', 409)
                .having((e) => e.code, 'code', QuestApiErrorCode.questLocked),
          ),
        );
      });

      test('treats a redirect as a failure, not a success', () async {
        respond = (_) async => http.Response('', 302);
        final client = buildClient();

        await expectLater(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(
            isA<QuestApiError>().having((e) => e.statusCode, 'status', 302),
          ),
        );
      });

      test('throws $QuestInvalidResponseException for a malformed body', () {
        respond = (_) async => http.Response('{"version": 1}', 200);
        final client = buildClient();

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestInvalidResponseException>()),
        );
      });

      test('throws $QuestInvalidResponseException for a non-JSON body', () {
        respond = (_) async => http.Response('<html>oops</html>', 200);
        final client = buildClient();

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestInvalidResponseException>()),
        );
      });

      test('throws $QuestInvalidResponseException for invalid UTF-8', () {
        respond = (_) async => http.Response.bytes([0xff, 0xfe], 200);
        final client = buildClient();

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestInvalidResponseException>()),
        );
      });

      test('throws $QuestNetworkException when the transport fails', () {
        respond = (request) async =>
            throw http.ClientException('offline', request.url);
        final client = buildClient();

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestNetworkException>()),
        );
      });

      test('throws $QuestNetworkException when the TLS handshake fails', () {
        // IOClient wraps only SocketException and HttpException.
        respond = (_) async => throw const HandshakeException('bad cert');
        final client = buildClient();

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestNetworkException>()),
        );
      });

      test('throws $QuestNetworkException when the connection drops while '
          'the response is read', () {
        final client = QuestApiClient(
          httpClient: MockClient.streaming(
            (request, _) async => http.StreamedResponse(
              Stream<List<int>>.error(const SocketException('reset')),
              200,
            ),
          ),
          authorize: ({required url, required method, body}) async =>
              const QuestAuthorization(
                authorizationHeader: 'Nostr signed',
                signerPubkey: _pubkey,
              ),
        );

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestNetworkException>()),
        );
      });

      test('throws $QuestNetworkException when the request times out', () {
        respond = (_) => Completer<http.Response>().future;
        final client = buildClient(timeout: Duration.zero);

        expect(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestNetworkException>()),
        );
      });

      test('throws $QuestAuthorizationException and sends nothing when the '
          'signer cannot sign', () async {
        final client = buildClient(authorizes: false);

        await expectLater(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestAuthorizationException>()),
        );
        expect(requests, isEmpty);
      });

      test('throws $QuestAuthorizationException and sends nothing when another '
          'account signed', () async {
        signer = _otherPubkey;
        final client = buildClient();

        await expectLater(
          client.fetchProgress(pubkey: _pubkey, timeZone: 'UTC'),
          throwsA(isA<QuestAuthorizationException>()),
        );
        expect(requests, isEmpty);
      });
    });

    group('reportQuest', () {
      test('posts only the quest id and day, signing the exact body', () async {
        final client = buildClient();

        await client.reportQuest(
          pubkey: _pubkey,
          report: const QuestReport(questId: 'send_message', day: 11),
        );

        final request = requests.single as http.Request;
        expect(
          request.url,
          equals(
            Uri.parse(
              'https://badges.divine.video/v1/quests/thirty-days/reports',
            ),
          ),
        );
        expect(request.method, equals('POST'));
        expect(
          jsonDecode(request.body),
          equals(loadFixture('report_request.json')),
        );
        expect(authCalls.single.method, equals('POST'));
        expect(authCalls.single.url, equals(request.url));
        expect(utf8.encode(authCalls.single.body!), equals(request.bodyBytes));
        expect(request.headers['Content-Type'], startsWith('application/json'));
        expect(request.headers['Authorization'], equals('Nostr signed-POST'));
      });

      test('returns the updated progress', () async {
        respond = (_) async =>
            http.Response(loadFixtureText('progress_completed.json'), 200);
        final client = buildClient();

        final document = await client.reportQuest(
          pubkey: _pubkey,
          report: const QuestReport(questId: 'send_message', day: 11),
        );

        expect(document.progress.status, equals(QuestStatus.completed));
      });

      test('throws $QuestApiError for a rejected report', () {
        respond = (_) async => http.Response(
          '{"error":{"code":"not_app_reportable","message":"x"}}',
          422,
        );
        final client = buildClient();

        expect(
          client.reportQuest(
            pubkey: _pubkey,
            report: const QuestReport(questId: 'post_video', day: 2),
          ),
          throwsA(
            isA<QuestApiError>().having(
              (e) => e.code,
              'code',
              QuestApiErrorCode.notAppReportable,
            ),
          ),
        );
      });
    });

    group('recordReferral', () {
      test('posts the inviter and accepts 204', () async {
        respond = (_) async => http.Response('', 204);
        final client = buildClient();
        final referral = QuestReferral(inviterPubkeyHex: _otherPubkey);

        await client.recordReferral(pubkey: _pubkey, referral: referral);

        final request = requests.single as http.Request;
        expect(request.url.path, endsWith('/referral'));
        expect(request.method, equals('POST'));
        expect(jsonDecode(request.body), equals(referral.toJson()));
        expect(authCalls.single.body, equals(request.body));
      });

      test('throws $QuestApiError when already recorded', () {
        respond = (_) async => http.Response(
          '{"error":{"code":"already_recorded","message":"x"}}',
          409,
        );
        final client = buildClient();

        expect(
          client.recordReferral(
            pubkey: _pubkey,
            referral: QuestReferral(inviterPubkeyHex: _otherPubkey),
          ),
          throwsA(
            isA<QuestApiError>().having(
              (e) => e.code,
              'code',
              QuestApiErrorCode.alreadyRecorded,
            ),
          ),
        );
      });
    });

    group('setFeaturing', () {
      test('puts the choice and accepts 204', () async {
        respond = (_) async => http.Response('', 204);
        final client = buildClient();

        await client.setFeaturing(
          pubkey: _pubkey,
          choice: const QuestFeaturingChoice(optIn: true),
        );

        final request = requests.single as http.Request;
        expect(request.url.path, endsWith('/featuring'));
        expect(request.method, equals('PUT'));
        expect(
          jsonDecode(request.body),
          equals(loadFixture('featuring_request.json')),
        );
        expect(authCalls.single.method, equals('PUT'));
      });

      test('throws $QuestApiError for a finisher who has not finished', () {
        respond = (_) async => http.Response(
          '{"error":{"code":"not_finished","message":"x"}}',
          403,
        );
        final client = buildClient();

        expect(
          client.setFeaturing(
            pubkey: _pubkey,
            choice: const QuestFeaturingChoice(optIn: false),
          ),
          throwsA(
            isA<QuestApiError>().having(
              (e) => e.code,
              'code',
              QuestApiErrorCode.notFinished,
            ),
          ),
        );
      });
    });

    group('close', () {
      test('creates and closes its own HTTP client by default', () {
        expect(
          () => QuestApiClient(
            authorize: ({required url, required method, body}) async => null,
          ).close(),
          returnsNormally,
        );
      });

      test('closes the HTTP client', () async {
        final inner = _ClosableClient();
        QuestApiClient(
          httpClient: inner,
          authorize: ({required url, required method, body}) async => null,
        ).close();

        expect(inner.closed, isTrue);
      });
    });
  });

  group('exceptions', () {
    test('describe themselves without leaking a body', () {
      expect(
        const QuestAuthorizationException('no signer').toString(),
        equals('QuestAuthorizationException: no signer'),
      );
      expect(
        const QuestNetworkException('offline').toString(),
        equals('QuestNetworkException: offline'),
      );
      expect(
        const QuestInvalidResponseException('not progress').toString(),
        equals('QuestInvalidResponseException: not progress'),
      );
    });
  });
}

class _ClosableClient extends http.BaseClient {
  bool closed = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      throw UnimplementedError();

  @override
  void close() => closed = true;
}
