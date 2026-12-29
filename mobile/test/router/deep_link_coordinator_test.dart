// ABOUTME: Tests the in-app deep link handler that used to be a build() closure
// ABOUTME: Asserts where each DeepLinkType lands, per #3337 AC 2

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/deep_link_coordinator.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group(DeepLinkCoordinator, () {
    late GoRouter router;
    late _MockAuthService authService;

    setUp(() {
      authService = _MockAuthService();
      router = GoRouter(
        initialLocation: '/home/0',
        routes: [
          for (final path in const [
            '/home/:i',
            '/explore',
            '/welcome',
            '/video/:id',
            '/profile/:npub',
            '/l/:code',
            '/u/:username',
            '/profile/:npub/:i',
            '/hashtag/:tag',
            '/search/:term',
            '/list/:pubkey/:id',
            '/people-lists/:id',
            '/series/:pubkey',
            '/saved-videos',
            '/creator-analytics/:videoId',
          ])
            GoRoute(path: path, builder: (_, _) => const SizedBox()),
        ],
      );
      addTearDown(router.dispose);
    });

    String handleAndReadLocation(DeepLink link) {
      DeepLinkCoordinator(
        router: router,
        authService: authService,
      ).handle(AsyncValue.data(link));
      return router.routeInformationProvider.value.uri.toString();
    }

    group('handle', () {
      test('routes short links through the guarded receiver', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.shortLink, shortCode: 'Abc12345'),
          ),
          equals('/l/Abc12345'),
        );
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.shortLink, shortCode: 'Other123'),
          ),
          equals('/l/Other123'),
        );
      });

      test('routes username profile links through the guarded receiver', () {
        expect(
          handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.profileUsername,
              username: 'alice',
            ),
          ),
          equals('/u/alice'),
        );
        expect(
          handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.profileUsername,
              username: 'bob',
            ),
          ),
          equals('/u/bob'),
        );
      });

      test('routes a video link to its detail route', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.video, videoRef: 'abc123'),
          ),
          equals('/video/abc123'),
        );
      });

      test('routes an index-less profile link to the profile grid', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.profile, npub: 'npub1abc'),
          ),
          equals('/profile/npub1abc'),
        );
      });

      test('routes a profile link with an index to feed mode', () {
        expect(
          handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.profile,
              npub: 'npub1abc',
              index: 4,
            ),
          ),
          equals('/profile/npub1abc/4'),
        );
      });

      test('routes a shared people list link to its owner-qualified route', () {
        const ownerPubkey =
            'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';
        expect(
          handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.peopleList,
              listPubkey: ownerPubkey,
              listId: 'crew',
            ),
          ),
          equals('/people-lists/crew?owner=$ownerPubkey'),
        );
      });

      test("routes a series link to the creator's series", () {
        expect(
          handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.series,
              listPubkey: syntheticTestPubkey,
            ),
          ),
          equals('/series/$syntheticTestPubkey'),
        );
      });

      // The segment arrives decoded from the link, so it is arbitrary text.
      // Unencoded, a `?` binds the route to a prefix of it and opens a
      // different profile than the link named.
      test('keeps a question mark inside the profile id', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.profile, npub: 'a?b=c'),
          ),
          equals('/profile/a%3Fb%3Dc'),
        );
      });

      // Unencoded, a `/` splits the id into two segments, which matches the
      // profile route that takes a video index instead.
      test('keeps a slash inside the profile id', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.profile, npub: 'a/7'),
          ),
          equals('/profile/a%2F7'),
        );
      });

      test('routes a hashtag link to that hashtag', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.hashtag, hashtag: 'flutter'),
          ),
          equals('/hashtag/flutter'),
        );
      });

      test('routes a saved-videos link', () {
        expect(
          handleAndReadLocation(
            const DeepLink(type: DeepLinkType.savedVideos),
          ),
          equals('/saved-videos'),
        );
      });

      group('post analytics', () {
        const eventId =
            'c218ed9ce99db3c216ca7c70f7a289a3da56fe0b9ba1492b3179db73c8e63a4d';
        const coordinate =
            '34236:81acbb70475b8b715c38d072ce93769ca275783d187990117ec0c01ea849bf95'
            ':a&b=c d';

        test('routes the link to that post with its coordinate', () {
          final location = handleAndReadLocation(
            const DeepLink(
              type: DeepLinkType.postAnalytics,
              postEventId: eventId,
              postCoordinate: coordinate,
            ),
          );

          expect(
            location,
            equals(RoutePaths.postAnalytics(eventId, coordinate: coordinate)),
          );
        });

        // `go` rebuilds the matched hierarchy, so account stats sits under the
        // post and back from the post lands there. `push` would put the post
        // alone over the feed.
        testWidgets('builds account stats beneath the post', (tester) async {
          final nested = GoRouter(
            initialLocation: '/home/0',
            routes: [
              GoRoute(
                path: '/home/0',
                builder: (_, _) => const Text('feed'),
              ),
              GoRoute(
                path: '/creator-analytics',
                builder: (_, _) => const Text('account stats'),
                routes: [
                  GoRoute(
                    path: ':videoId',
                    builder: (_, _) => const Text('post stats'),
                  ),
                ],
              ),
            ],
          );
          addTearDown(nested.dispose);
          await tester.pumpWidget(
            MaterialApp.router(
              routerConfig: nested,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          );

          DeepLinkCoordinator(
            router: nested,
            authService: authService,
          ).handle(
            const AsyncValue.data(
              DeepLink(
                type: DeepLinkType.postAnalytics,
                postEventId: eventId,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('post stats'), findsOneWidget);

          nested.pop();
          await tester.pumpAndSettle();

          expect(find.text('account stats'), findsOneWidget);
        });

        test('leaves the current route alone when the link has no id', () {
          expect(
            handleAndReadLocation(
              const DeepLink(type: DeepLinkType.postAnalytics),
            ),
            equals('/home/0'),
          );
        });
      });

      test('leaves the current route alone for an unknown link', () {
        expect(
          handleAndReadLocation(const DeepLink(type: DeepLinkType.unknown)),
          equals('/home/0'),
        );
      });

      test('leaves the current route alone when a video link has no ref', () {
        expect(
          handleAndReadLocation(const DeepLink(type: DeepLinkType.video)),
          equals('/home/0'),
        );
      });

      test(
        'leaves the current route alone when a profile link has no npub',
        () {
          expect(
            handleAndReadLocation(const DeepLink(type: DeepLinkType.profile)),
            equals('/home/0'),
          );
        },
      );

      // `https://divine.video/profile/` parses to an empty npub, which must
      // be read as a missing field, not routed to `/profile/` with an empty
      // segment.
      test(
        'leaves the current route alone when a profile link is empty',
        () {
          expect(
            handleAndReadLocation(
              const DeepLink(type: DeepLinkType.profile, npub: ''),
            ),
            equals('/home/0'),
          );
        },
      );

      test('reconnects relays on a signer callback without navigating', () {
        when(
          () => authService.onSignerCallbackReceived(
            relayUrl: any(named: 'relayUrl'),
          ),
        ).thenReturn(null);

        final location = handleAndReadLocation(
          const DeepLink(
            type: DeepLinkType.signerCallback,
            signerCallbackRelay: 'wss://relay.example.com',
          ),
        );

        expect(location, equals('/home/0'));
        verify(
          () => authService.onSignerCallbackReceived(
            relayUrl: 'wss://relay.example.com',
          ),
        ).called(1);
      });

      test('navigates nothing while the stream is still loading', () {
        DeepLinkCoordinator(
          router: router,
          authService: authService,
        ).handle(const AsyncValue<DeepLink>.loading());

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/home/0'),
        );
      });

      test('navigates nothing when the stream reports an error', () {
        DeepLinkCoordinator(router: router, authService: authService).handle(
          const AsyncValue<DeepLink>.error('boom', StackTrace.empty),
        );

        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals('/home/0'),
        );
      });
    });

    group('logging a link that carries a secret (#10385)', () {
      // NIP-19's published test vector; it controls no real account.
      const nsec =
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';

      for (final (link, navigatingLine) in const [
        (
          DeepLink(type: DeepLinkType.profile, npub: nsec),
          'Navigating to profile',
        ),
        (
          DeepLink(type: DeepLinkType.video, videoRef: nsec),
          'Navigating to video',
        ),
        (
          DeepLink(type: DeepLinkType.hashtag, hashtag: nsec),
          'Navigating to hashtag',
        ),
        (
          DeepLink(type: DeepLinkType.search, searchTerm: nsec),
          'Navigating to search',
        ),
      ]) {
        test('does not log the nsec of a ${link.type.name} link', () async {
          await LogCaptureService().clearAllLogs();

          handleAndReadLocation(link);

          final logged = [
            for (final entry in LogCaptureService().getRecentLogs())
              entry.message,
          ].join('\n');
          expect(logged, contains(navigatingLine));
          // Unbracketed: each navigation line's own redaction, not the
          // sink's. Checked per line, since either line's redaction would
          // satisfy a check over both.
          final navigationLines = [
            for (final line in logged.split('\n'))
              if (line.contains('Navigat')) line,
          ];
          expect(navigationLines, hasLength(2));
          for (final line in navigationLines) {
            expect(line, contains('/REDACTED'));
          }
          expect(logged.toLowerCase(), isNot(contains('nsec1')));
        });
      }
    });
  });
}
