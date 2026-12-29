// ABOUTME: Unit tests for universal_link_resolver — pure Uri -> path mapping
// ABOUTME: Covers divine.video host gating and every DeepLinkType branch

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/universal_link_resolver.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/screens/search_results/view/search_results_page.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/divine_profile_url.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  // Uri.parse accepts these, but each holds a percent-escape that is not
  // valid UTF-8, so Uri.pathSegments (the first two) or Uri.queryParametersAll
  // (the last) throws FormatException when a resolver reads it.
  const undecodableUrls = [
    'https://divine.video/x/%FF',
    'https://divine.video/hashtag/caf%E9',
    'https://divine.video/people-lists/abc?owner=%FF',
  ];

  group('divineUrlToPushRoute', () {
    test('maps video links to video detail routes', () {
      expect(
        divineUrlToPushRoute(Uri.parse('https://divine.video/video/abc123')),
        equals('/video/abc123'),
      );
    });

    test('carries the author a video link names into the route', () {
      const author =
          'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
      expect(
        divineUrlToPushRoute(
          Uri.parse('https://divine.video/video/abc123?author=$author'),
        ),
        equals('/video/abc123?author=$author'),
      );
    });

    test('preserves note1 video references for in-app resolution', () {
      const noteId =
          'note1w3jhxaq69g8m70m7g6g8j2rf7x0s5h7k0d0l0m9d3c4s5u6v7w8q9xyz0p';
      expect(
        divineUrlToPushRoute(Uri.parse('https://divine.video/video/$noteId')),
        equals('/video/$noteId'),
      );
    });

    test('accepts www.divine.video host alias', () {
      expect(
        divineUrlToPushRoute(
          Uri.parse('https://www.divine.video/profile/npub1abc123'),
        ),
        equals('/profile/npub1abc123'),
      );
    });

    test('maps local list links to the internal list route', () {
      expect(
        divineUrlToPushRoute(Uri.parse('https://divine.video/list/my-vines')),
        equals('/list/my-vines'),
      );
    });

    test('maps authored list links to the internal list route', () {
      const authorPubkey = syntheticTestPubkey;
      expect(
        divineUrlToPushRoute(
          Uri.parse('https://divine.video/list/$authorPubkey/my-vines'),
        ),
        equals('/list/$authorPubkey/my-vines'),
      );
    });

    test('maps shared people list links to the internal route', () {
      const ownerPubkey = syntheticTestPubkey;
      expect(
        divineUrlToPushRoute(
          Uri.parse(
            'https://divine.video/people-lists/crew?owner=$ownerPubkey',
          ),
        ),
        equals('/people-lists/crew?owner=$ownerPubkey'),
      );
    });

    test('maps legacy /v/ and root /{npub} links', () {
      expect(
        divineUrlToPushRoute(Uri.parse('https://divine.video/v/vine123')),
        equals('/video/vine123'),
      );
      expect(
        divineUrlToPushRoute(
          Uri.parse('https://divine.video/$syntheticTestNpub'),
        ),
        equals('/profile/$syntheticTestNpub'),
      );
    });

    test('maps web list playback links to the requested video index', () {
      const path = '/list/$syntheticTestPubkey/loops';
      for (final (suffix, destination) in const [
        ('', path),
        ('/play', '$path?play=0'),
        ('/play#3', '$path?play=2'),
        ('/play?start=4', '$path?play=4'),
        ('/play?start=4#3', '$path?play=2'),
      ]) {
        final uri = Uri.parse('https://divine.video$path$suffix');
        expect(divineUrlToPushRoute(uri), destination, reason: suffix);
        expect(universalLinkToRouterPath(uri), destination, reason: suffix);
      }
    });

    test(
      'accepts creator subdomain content links and rejects service hosts',
      () {
        expect(
          divineUrlToPushRoute(
            Uri.parse('https://alice.divine.video/video/abc123'),
          ),
          equals('/video/abc123'),
        );
        expect(
          divineUrlToPushRoute(
            Uri.parse(
              'https://alice.divine.video/list/$syntheticTestPubkey/my-vines',
            ),
          ),
          equals('/list/$syntheticTestPubkey/my-vines'),
        );
        expect(
          divineUrlToPushRoute(
            Uri.parse('https://login.divine.video/video/abc123'),
          ),
          isNull,
        );
        expect(
          divineUrlToPushRoute(
            Uri.parse('https://about.divine.video/video/abc123'),
          ),
          isNull,
        );
      },
    );

    // A throw here leaves a tapped link in a message doing nothing, where
    // null lets the launcher open it outside the app.
    for (final url in undecodableUrls) {
      test('returns null for $url, which Uri cannot decode', () {
        expect(divineUrlToPushRoute(Uri.parse(url)), isNull);
      });
    }
  });

  group('divineProfileUsernameForUri', () {
    test('extracts username from creator subdomain and /u/ profile URLs', () {
      expect(
        divineProfileUsernameForUri(Uri.parse('https://alice.divine.video')),
        equals('alice'),
      );
      expect(
        divineProfileUsernameForUri(
          Uri.parse('https://Alice.divine.video/play'),
        ),
        equals('alice'),
      );
      expect(
        divineProfileUsernameForUri(Uri.parse('https://divine.video/u/alice')),
        equals('alice'),
      );
      expect(
        divineProfileUsernameForUri(
          Uri.parse('https://www.divine.video/u/alice/play'),
        ),
        equals('alice'),
      );
    });

    test('returns null for reserved hosts, NIP-19 keys, content subpaths, and other domains', () {
      const sampleNsec =
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
      for (final raw in const [
        'https://about.divine.video',
        'https://badges.divine.video',
        'https://apps.divine.video',
        'https://crossposter.divine.video',
        'https://media.divine.video',
        'https://login.divine.video',
        'https://www.divine.video',
        'https://alice.divine.video/video/abc123',
        'https://a.b.divine.video',
        'https://divine.video/u/about',
        'https://divine.video/u/badges',
        'https://divine.video/u/%20about',
        'https://divine.video/u/login%20',
        'https://$sampleNsec.divine.video',
        'https://divine.video/u/$sampleNsec',
        'https://divine.video/u/%20$sampleNsec',
        'https://divine.video/u/$sampleNsec%20',
        'https://divine.video/u/%20$syntheticTestNpub',
        'https://divine.video/u/$syntheticTestNpub/',
        'httpfoo://alice.divine.video',
        'https://example.com/u/alice',
      ]) {
        expect(
          divineProfileUsernameForUri(Uri.parse(raw)),
          isNull,
          reason: raw,
        );
      }
    });
  });

  group('universalLinkToRouterPath', () {
    group('host gating', () {
      test('returns null for non-http schemes', () {
        expect(
          universalLinkToRouterPath(Uri.parse('divine://signer-callback')),
          isNull,
        );
      });

      test('returns null for unrelated hosts', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://example.com/search/music'),
          ),
          isNull,
        );
      });

      test('returns null for path-only URIs (in-app navigation)', () {
        expect(universalLinkToRouterPath(Uri.parse('/home/0')), isNull);
      });

      test('accepts divine.video host', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/search/music'),
          ),
          equals('/search-results/music'),
        );
      });

      test('accepts www.divine.video host alias', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://www.divine.video/search/music'),
          ),
          equals('/search-results/music'),
        );
      });

      test('returns null for login.divine.video — OAuth callback paths '
          'already match internal GoRoutes by coincidence', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://login.divine.video/search/music'),
          ),
          isNull,
        );
      });

      test('rewrites legacy /v/:id universal links to /video/:id', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/v/vine123'),
          ),
          equals('/video/vine123'),
        );
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/video/abc123'),
          ),
          isNull,
        );
      });

      test('keeps the author hint when rewriting a legacy Vine video link', () {
        final uri = Uri.parse(
          'https://divine.video/v/vine123?author=$syntheticTestPubkey',
        );
        const expected = '/video/vine123?author=$syntheticTestPubkey';
        expect(universalLinkToRouterPath(uri), expected);
        expect(divineUrlToPushRoute(uri), expected);
      });
    });

    group('search', () {
      test('maps /search/:term to /search-results/:term', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/search/flutter'),
          ),
          equals('/search-results/flutter'),
        );
      });

      test('maps /search/:term/:index by dropping the index', () {
        // The internal SearchResultsPage route does not accept a trailing
        // index, so it is intentionally dropped.
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/search/flutter/3'),
          ),
          equals('/search-results/flutter'),
        );
      });

      test('returns null for /search without a term', () {
        expect(
          universalLinkToRouterPath(Uri.parse('https://divine.video/search')),
          isNull,
        );
      });
    });

    group('profile', () {
      test('maps /profile/:npub to /profile/:npub', () {
        const npub =
            'npub1xyz000000000000000000000000000000000000000000000000000000000';
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/profile/$npub'),
          ),
          equals('/profile/$npub'),
        );
      });

      test('maps /profile/:npub/:index to /profile/:npub/:index', () {
        const npub =
            'npub1abc000000000000000000000000000000000000000000000000000000000';
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/profile/$npub/7'),
          ),
          equals('/profile/$npub/7'),
        );
      });

      test('keeps a punctuated segment in one path segment', () {
        // The link's segment is arbitrary UTF-8 once decoded. Raw, the `?`
        // ends the path and the location names a different profile.
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/profile/a%3Fb%3Dc'),
          ),
          equals('/profile/a%3Fb%3Dc'),
        );
        expect(
          Uri.parse(
            universalLinkToRouterPath(
              Uri.parse('https://divine.video/profile/a%2Fb'),
            )!,
          ).pathSegments,
          equals(['profile', 'a/b']),
        );
      });
    });

    group('list', () {
      const authorPubkey = syntheticTestPubkey;

      test('maps a shared people list link to its owner-qualified route', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse(
              'https://divine.video/people-lists/crew?owner=$authorPubkey',
            ),
          ),
          equals('/people-lists/crew?owner=$authorPubkey'),
        );
      });

      test('maps /list/:listId to the internal list route', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/list/my-vines'),
          ),
          equals('/list/my-vines'),
        );
      });

      test('maps /list/:listId on www host to the internal list route', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://www.divine.video/list/my-vines'),
          ),
          equals('/list/my-vines'),
        );
      });

      test('maps /list/:pubkey/:listId to the internal list route', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/list/$authorPubkey/my-vines'),
          ),
          equals('/list/$authorPubkey/my-vines'),
        );
      });

      test('preserves URL-encoded list identifiers', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/list/$authorPubkey/my%20vines'),
          ),
          equals('/list/$authorPubkey/my%20vines'),
        );
      });

      test('returns null for /list without a list id', () {
        expect(
          universalLinkToRouterPath(Uri.parse('https://divine.video/list')),
          isNull,
        );
      });
    });

    group('series', () {
      test("maps /series/:pubkey to the creator's series route", () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/series/$syntheticTestNpub'),
          ),
          equals(RoutePaths.creatorSeriesFor(syntheticTestPubkey)),
        );
      });

      test('returns null for a creator that is not a key', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/series/not-a-pubkey'),
          ),
          isNull,
        );
      });

      test('returns null for a custom-scheme series link with a non-key '
          'creator', () {
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///series/not-a-pubkey')),
          isNull,
        );
      });
    });

    group('hashtag', () {
      test('maps /hashtag/:tag to /hashtag/:tag', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/hashtag/flutter'),
          ),
          equals('/hashtag/flutter'),
        );
      });

      test('preserves URL-encoded non-ASCII tags', () {
        // Uri.parse decodes the percent-encoded emoji into pathSegments;
        // HashtagScreenRouter.pathForTag then re-encodes it via
        // Uri.encodeComponent, so the round-trip is deterministic.
        final encoded = Uri.encodeComponent('🔥');
        final result = universalLinkToRouterPath(
          Uri.parse('https://divine.video/hashtag/$encoded'),
        );
        expect(result, equals('/hashtag/$encoded'));
      });
    });

    group('paths deferred to the DeepLinkService listener', () {
      test('/video/:id returns null (listener uses push for back-nav)', () {
        expect(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/video/abc123'),
          ),
          isNull,
        );
      });

      test('unknown divine.video path returns null', () {
        expect(
          universalLinkToRouterPath(Uri.parse('https://divine.video/nope')),
          isNull,
        );
      });

      test('divine:// app routes return null — the custom scheme has its '
          'own resolver', () {
        expect(
          universalLinkToRouterPath(Uri.parse('divine:///saved-videos')),
          isNull,
        );
      });
    });

    group('percent-escapes that are not valid UTF-8', () {
      for (final url in undecodableUrls) {
        test('returns null for $url, which Uri cannot decode', () {
          expect(universalLinkToRouterPath(Uri.parse(url)), isNull);
        });
      }
    });
  });

  group('customSchemeToRouterPath', () {
    test('maps the authority-less saved-videos link to its route', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///saved-videos')),
        equals('/saved-videos'),
      );
    });

    group('post-analytics link', () {
      const eventId =
          'c218ed9ce99db3c216ca7c70f7a289a3da56fe0b9ba1492b3179db73c8e63a4d';
      const author =
          '81acbb70475b8b715c38d072ce93769ca275783d187990117ec0c01ea849bf95';
      const coordinate = '34236:$author:a&b=c+d?e/f g';
      const encoded = '34236:$author:a%26b%3Dc%2Bd%3Fe%2Ff%20g';

      test('maps to the post analytics route with its coordinate', () {
        final path = customSchemeToRouterPath(
          Uri.parse('divine:///post-analytics/$eventId?coordinate=$encoded'),
        );

        expect(
          path,
          equals(RoutePaths.postAnalytics(eventId, coordinate: coordinate)),
        );
        expect(
          Uri.parse(path!).queryParameters['coordinate'],
          equals(coordinate),
        );
      });

      test('maps to the bare route when no coordinate rides along', () {
        expect(
          customSchemeToRouterPath(
            Uri.parse('divine:///post-analytics/$eventId'),
          ),
          equals('/creator-analytics/$eventId'),
        );
      });

      test('returns null for the authority form and a short id', () {
        expect(
          customSchemeToRouterPath(
            Uri.parse('divine://post-analytics/$eventId'),
          ),
          isNull,
        );
        expect(
          customSchemeToRouterPath(
            Uri.parse('divine:///post-analytics/abc123'),
          ),
          isNull,
        );
      });

      test('leaves routing to the coordinator in deepLinkRouterPath', () {
        expect(
          deepLinkRouterPath(
            const DeepLink(
              type: DeepLinkType.postAnalytics,
              postEventId: eventId,
            ),
          ),
          isNull,
        );
      });
    });

    test('returns null for a NIP-46 signer callback', () {
      expect(
        customSchemeToRouterPath(
          Uri.parse(
            'divine://nostrconnect?x-source=aegis&relay=wss://localrelay.link:28443',
          ),
        ),
        isNull,
      );
    });

    test('returns null for an unlisted app route', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///settings')),
        isNull,
      );
    });

    // Parity with the served AASA claim set: the custom scheme reaches
    // exactly what a web page can already reach over https (#6733).
    test('maps the universal-link claim paths to their routes', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///video/abc123')),
        equals(VideoDetailScreen.pathForId('abc123')),
      );
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///profile/npub1abc123')),
        equals(ProfileScreenRouter.pathForNpub('npub1abc123')),
      );
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///hashtag/vines')),
        equals(HashtagScreenRouter.pathForTag('vines')),
      );
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///list/my-vines')),
        isNotNull,
      );
      expect(
        customSchemeToRouterPath(
          Uri.parse('divine:///series/$syntheticTestPubkey'),
        ),
        equals(RoutePaths.creatorSeriesFor(syntheticTestPubkey)),
      );
    });

    test('maps a shared people list to its route with the author', () {
      expect(
        customSchemeToRouterPath(
          Uri.parse('divine:///people-lists/$syntheticTestPubkey/crew'),
        ),
        equals(
          RoutePaths.peopleListForId('crew', ownerPubkey: syntheticTestPubkey),
        ),
      );
    });

    test('does not open a people list that names no author', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///people-lists/crew')),
        isNull,
      );
    });

    test('resolves a people list editor path as its https form does', () {
      final target = customSchemeToRouterPath(
        Uri.parse('divine:///people-lists/crew/edit'),
      );

      expect(target, isNot(RoutePaths.peopleListEditForId('crew')));
      expect(
        target,
        equals(
          universalLinkToRouterPath(
            Uri.parse('https://divine.video/people-lists/crew/edit'),
          ),
        ),
      );
    });

    test('rejects a people list that names two authors as https does', () {
      final first = testPubkeyFromSeed(1);
      final second = testPubkeyFromSeed(2);
      final target = customSchemeToRouterPath(
        Uri.parse('divine:///people-lists/crew?owner=$first&owner=$second'),
      );

      expect(
        target,
        isNot(RoutePaths.peopleListForId('crew', ownerPubkey: first)),
      );
      expect(
        target,
        isNot(RoutePaths.peopleListForId('crew', ownerPubkey: second)),
      );
      expect(
        target,
        equals(
          universalLinkToRouterPath(
            Uri.parse(
              'https://divine.video/people-lists/crew'
              '?owner=$first&owner=$second',
            ),
          ),
        ),
      );
    });

    test('returns null for a people list query that cannot be decoded', () {
      expect(
        customSchemeToRouterPath(
          Uri.parse('divine:///people-lists/crew?owner=%FF'),
        ),
        isNull,
      );
    });

    test('rewrites /search/* to the internal search-results route', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///search/music')),
        equals(
          SearchResultsPage.pathForQuery('music', requestFocusOnMount: false),
        ),
      );
    });

    // The issue's own repro (#6733): the likers screen had to be reached by
    // long-press because the deep link would not route. DeepLinkService has
    // no DeepLinkType for it, so it resolves by path passthrough.
    test('passes deeper paths under a claimed prefix through verbatim', () {
      expect(
        customSchemeToRouterPath(Uri.parse('divine:///video/abc123/likers')),
        equals('/video/abc123/likers'),
      );
    });

    test('preserves the query string on a passthrough path', () {
      expect(
        customSchemeToRouterPath(
          Uri.parse('divine:///video/abc123/likers?a=34236%3Apk%3Ad'),
        ),
        contains('a=34236'),
      );
    });

    test('returns null for a bare claimed prefix naming no destination', () {
      expect(customSchemeToRouterPath(Uri.parse('divine:///video')), isNull);
    });

    test('returns null for the authority form of a claimed prefix', () {
      // Only the authority-less form addresses routes; `video` in the
      // authority is an unrecognised callback host, not a path segment.
      expect(
        customSchemeToRouterPath(Uri.parse('divine://video/abc123')),
        isNull,
      );
    });

    test(
      'resolves valid divine:///l/{code} and rejects malformed short links',
      () {
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///l/Abc12345')),
          equals('/l/Abc12345'),
        );
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///l/notvalid123')),
          isNull,
        );
        expect(
          customSchemeToRouterPath(Uri.parse('divine:///l/%FF')),
          isNull,
        );
      },
    );

    test('returns null for a divine.video universal link', () {
      expect(
        customSchemeToRouterPath(
          Uri.parse('https://divine.video/video/abc123'),
        ),
        isNull,
      );
    });
  });
}
