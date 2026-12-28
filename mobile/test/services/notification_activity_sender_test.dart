import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/nip98_http_client.dart';
import 'package:openvine/services/notification_activity_sender.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group(NotificationActivitySender, () {
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const update = NotificationActivityUpdate(
      sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
      sequence: 1,
      visit: 1,
      state: NotificationActivityState.foreground,
    );
    late _MockAuthService auth;
    late Nip98AuthService nip98;
    late List<http.Request> requests;
    late NotificationActivitySender sender;
    late int signatures;
    var rejectClock = false;
    Future<void> Function()? beforeSignature;
    var current = true;

    setUp(() {
      signatures = 0;
      rejectClock = false;
      current = true;
      beforeSignature = null;
      auth = _MockAuthService();
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
          allowUserInteraction: false,
        ),
      ).thenAnswer((invocation) async {
        signatures++;
        await beforeSignature?.call();
        return Event(
          owner,
          27235,
          invocation.namedArguments[#tags]! as List<List<String>>,
          '',
          createdAt: invocation.namedArguments[#createdAt] as int?,
        );
      });
      nip98 = Nip98AuthService(authService: auth);
      requests = [];
      final transport = MockClient((request) async {
        requests.add(request);
        if (rejectClock && requests.length == 1) {
          return http.Response(
            '{"error":"Auth failed: event timestamp is in the future"}',
            401,
            headers: {'date': 'Thu, 29 Oct 2026 19:00:00 GMT'},
          );
        }
        return http.Response('', 204);
      });
      final signedTransport = Nip98HttpClient(
        inner: transport,
        authService: nip98,
        trustedOrigin: Uri.parse('https://api.example.com'),
        allowUserInteraction: false,
      );
      final client = FunnelcakeApiClient(
        baseUrl: 'https://api.example.com',
        httpClient: signedTransport,
      );
      addTearDown(signedTransport.close);
      addTearDown(transport.close);
      addTearDown(client.dispose);
      addTearDown(nip98.dispose);
      sender = NotificationActivitySender(
        client: client,
        authService: nip98,
      );
    });

    test('every retry freshly signs the exact URL, method, and body', () async {
      await sender.send(owner, update, () => current);
      await sender.send(owner, update, () => current);

      expect(signatures, 2);
      expect(requests, hasLength(2));
      expect(requests.last.body, requests.first.body);
      for (final request in requests) {
        final event = jsonDecode(
          utf8.decode(
            base64Decode(
              request.headers['Authorization']!.substring(6),
            ),
          ),
        ) as Map<String, dynamic>;
        expect(event['pubkey'], owner);
        expect(event['tags'], contains(equals(['u', request.url.toString()])));
        expect(event['tags'], contains(equals(['method', 'POST'])));
        expect(
          event['tags'],
          contains(
            equals([
              'payload',
              sha256.convert(utf8.encode(request.body)).toString(),
            ]),
          ),
        );
      }
    });

    test('account switch during signing prevents HTTP transmission', () async {
      final signing = Completer<void>();
      beforeSignature = () => signing.future;
      final operation = sender.send(owner, update, () => current);
      current = false;
      signing.complete();
      await operation;
      expect(requests, isEmpty);
    });

    test('clock-skew retry also uses only noninteractive signing', () async {
      rejectClock = true;
      await sender.send(owner, update, () => current);
      expect(requests, hasLength(2));
      expect(signatures, 2);
      expect(requests.last.body, update.body);
    });

    test('a retired update cannot be sent after corrected signing', () async {
      rejectClock = true;
      final retrySigning = Completer<void>();
      final releaseRetry = Completer<void>();
      beforeSignature = () async {
        if (signatures == 2) {
          retrySigning.complete();
          await releaseRetry.future;
        }
      };
      final operation = sender.send(owner, update, () => current);
      await retrySigning.future;
      current = false;
      releaseRetry.complete();

      await expectLater(operation, throwsA(isA<FunnelcakeApiException>()));
      expect(requests, hasLength(1));
      expect(signatures, 2);
      // A retry that never signs leaves retrySigning pending; fail, don't hang.
    }, timeout: const Timeout(Duration(seconds: 10)));

    test('a different current signing owner is never used', () async {
      await sender.send('b' * 64, update, () => current);
      expect(signatures, 0);
      expect(requests, isEmpty);
    });

    test('background update uses tight timeout when HTTP stalls', () {
      fakeAsync((async) {
        const backgroundUpdate = NotificationActivityUpdate(
          sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
          sequence: 2,
          visit: 1,
          state: NotificationActivityState.background,
        );
        final stalled = Completer<http.Response>();
        final localTransport = MockClient((_) => stalled.future);
        final localClient = FunnelcakeApiClient(
          baseUrl: 'https://api.example.com',
          httpClient: localTransport,
        );
        addTearDown(localClient.dispose);
        addTearDown(localTransport.close);
        final localSender = NotificationActivitySender(
          client: localClient,
          authService: nip98,
        );

        Object? caught;
        unawaited(
          localSender
              .send(owner, backgroundUpdate, () => true)
              .then<void>((_) {}, onError: (Object error) => caught = error),
        );

        async.elapse(
          NotificationActivitySender.defaultBackgroundTimeout -
              const Duration(milliseconds: 1),
        );
        expect(caught, isNull);
        async.elapse(const Duration(milliseconds: 1));
        expect(caught, isA<FunnelcakeTimeoutException>());
      });
    });

    test(
      'background timeout retires late clock-skew retry so it never transmits',
      () {
        fakeAsync((async) {
          const backgroundUpdate = NotificationActivityUpdate(
            sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
            sequence: 2,
            visit: 1,
            state: NotificationActivityState.background,
          );
          rejectClock = true;
          final stalledRetrySign = Completer<void>();
          beforeSignature = () async {
            if (signatures == 2) {
              await stalledRetrySign.future;
            }
          };

          Object? caught;
          unawaited(
            sender
                .send(owner, backgroundUpdate, () => true)
                .then<void>((_) {}, onError: (Object error) => caught = error),
          );

          async.elapse(NotificationActivitySender.defaultBackgroundTimeout);
          expect(caught, isA<FunnelcakeTimeoutException>());
          expect(requests, hasLength(1));

          stalledRetrySign.complete();
          async.flushMicrotasks();
          expect(requests, hasLength(1));
        });
      },
    );

    test(
      'background update times out if remote signing stalls past budget',
      () {
        fakeAsync((async) {
          const backgroundUpdate = NotificationActivityUpdate(
            sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
            sequence: 2,
            visit: 1,
            state: NotificationActivityState.background,
          );
          final stalledSign = Completer<void>();
          beforeSignature = () => stalledSign.future;

          Object? caught;
          unawaited(
            sender
                .send(owner, backgroundUpdate, () => true)
                .then<void>((_) {}, onError: (Object error) => caught = error),
          );

          async.elapse(NotificationActivitySender.defaultBackgroundTimeout);
          expect(caught, isA<FunnelcakeTimeoutException>());
          expect(requests, isEmpty);

          // Late signing completion must not leak a request after timeout.
          stalledSign.complete();
          async.flushMicrotasks();
          expect(requests, isEmpty);
        });
      },
    );

    test(
      'background update shares its timeout budget across signing and HTTP',
      () {
        fakeAsync((async) {
          const backgroundUpdate = NotificationActivityUpdate(
            sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
            sequence: 2,
            visit: 1,
            state: NotificationActivityState.background,
          );
          final signing = Completer<void>();
          beforeSignature = () => signing.future;
          final stalledHttp = Completer<http.Response>();
          final localTransport = MockClient((_) => stalledHttp.future);
          final localClient = FunnelcakeApiClient(
            baseUrl: 'https://api.example.com',
            httpClient: localTransport,
          );
          addTearDown(localClient.dispose);
          addTearDown(localTransport.close);
          final localSender = NotificationActivitySender(
            client: localClient,
            authService: nip98,
          );

          Object? caught;
          unawaited(
            localSender
                .send(owner, backgroundUpdate, () => true)
                .then<void>((_) {}, onError: (Object error) => caught = error),
          );

          async.elapse(const Duration(seconds: 3));
          signing.complete();
          async.flushMicrotasks();
          expect(caught, isNull);

          async.elapse(const Duration(seconds: 1, milliseconds: 999));
          expect(caught, isNull);
          async.elapse(const Duration(milliseconds: 1));
          expect(caught, isA<FunnelcakeTimeoutException>());
        });
      },
    );

    test('foreground update keeps the default client timeout', () {
      fakeAsync((async) {
        final stalled = Completer<http.Response>();
        final localTransport = MockClient((_) => stalled.future);
        final localClient = FunnelcakeApiClient(
          baseUrl: 'https://api.example.com',
          httpClient: localTransport,
        );
        addTearDown(localClient.dispose);
        addTearDown(localTransport.close);
        final localSender = NotificationActivitySender(
          client: localClient,
          authService: nip98,
        );

        Object? caught;
        unawaited(
          localSender
              .send(owner, update, () => true)
              .then<void>((_) {}, onError: (Object error) => caught = error),
        );

        async.elapse(NotificationActivitySender.defaultBackgroundTimeout);
        expect(caught, isNull);
        async.elapse(const Duration(seconds: 10));
        expect(caught, isA<FunnelcakeTimeoutException>());
      });
    });
  });
}
