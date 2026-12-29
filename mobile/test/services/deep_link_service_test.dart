// ABOUTME: Unit tests for DeepLinkService URL parsing and deep link handling
// ABOUTME: Tests video URLs, profile URLs, and unknown URL patterns

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/services/deep_link_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group('legacy invite links', () {
    test('parse without writing the code to diagnostics', () async {
      // The /invite branch is gone, so these land on the unknown-path log.
      // iOS still claims /invite/* through the served AASA, so the code
      // reaches that log site on a real device until the claim is withdrawn.
      await LogCaptureService().clearAllLogs();

      final link = DeepLinkService.parseDeepLink(
        'https://divine.video/invite/ABCD-EFGH-SECRET',
      );

      expect(link.type, DeepLinkType.unknown);
      final logged = [
        for (final entry in LogCaptureService().getRecentLogs()) entry.message,
      ].join('\n');
      expect(
        logged,
        isNot(contains('ABCD-EFGH-SECRET')),
        reason: 'a retired invite code must not reach diagnostics',
      );
    });
  });

  group('secrets pasted into a link (#10385)', () {
    // NIP-19's published test vector; it controls no real account.
    const nsec =
        'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';

    group('parseDeepLink', () {
      for (final (route, parsedLine) in const [
        ('video', 'Parsed video deep link ref'),
        ('hashtag', 'Parsed hashtag deep link'),
        ('search', 'Parsed search deep link'),
        ('list', 'Parsed list deep link id'),
      ]) {
        test('does not log an nsec carried by a /$route link', () async {
          await LogCaptureService().clearAllLogs();

          DeepLinkService.parseDeepLink('https://divine.video/$route/$nsec');

          final logged = [
            for (final entry in LogCaptureService().getRecentLogs())
              entry.message,
          ].join('\n');
          expect(logged, contains(parsedLine));
          expect(logged.toLowerCase(), isNot(contains('nsec1')));
        });
      }
    });

    // Any app can open divine://, so the key can sit where only the log sink
    // stops it: the host, or the first segment of an app route.
    group('a divine:// link carrying the key', () {
      for (final (label, url, logLine) in const [
        (
          'as its host',
          'divine://$nsec/x',
          'unrecognised authority',
        ),
        (
          'as its first segment',
          'divine:///$nsec',
          'No DeepLinkType for divine:// route',
        ),
      ]) {
        test('does not log the key $label', () async {
          await LogCaptureService().clearAllLogs();

          DeepLinkService.parseDeepLink(url);

          final logged = [
            for (final entry in LogCaptureService().getRecentLogs())
              entry.message,
          ].join('\n');
          expect(logged, contains(logLine));
          expect(logged.toLowerCase(), isNot(contains('nsec1')));
        });
      }
    });

    // app_links throws while parsing a malformed link, and the error's text
    // carries the raw link.
    group('a link the platform cannot parse', () {
      const events = EventChannel('com.llfbandit.app_links/events');
      const messages = MethodChannel('com.llfbandit.app_links/messages');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      late DeepLinkService service;

      setUp(() {
        messenger
          ..setMockMethodCallHandler(messages, (_) async => null)
          ..setMockStreamHandler(
            events,
            MockStreamHandler.inline(
              onListen: (_, sink) =>
                  sink.success('divine://[x]/verify?token=SECRETTOKEN'),
            ),
          );
        service = DeepLinkService();
      });

      tearDown(() {
        service.dispose();
        messenger
          ..setMockMethodCallHandler(messages, null)
          ..setMockStreamHandler(events, null);
      });

      test('logs the stream error without the link', () async {
        await LogCaptureService().clearAllLogs();

        await service.initialize();
        await pumpEventQueue();

        final logged = [
          for (final entry in LogCaptureService().getRecentLogs())
            '${entry.message} ${entry.error ?? ''}',
        ].join('\n');
        expect(logged, contains('Deep link stream error'));
        expect(logged, isNot(contains('SECRETTOKEN')));
      });
    });

    group('$DeepLink toString', () {
      for (final link in const [
        DeepLink(type: DeepLinkType.profile, npub: nsec),
        DeepLink(type: DeepLinkType.video, videoRef: nsec),
        DeepLink(type: DeepLinkType.hashtag, hashtag: nsec),
        DeepLink(type: DeepLinkType.search, searchTerm: nsec),
        DeepLink(type: DeepLinkType.list, listId: nsec),
        DeepLink(type: DeepLinkType.shortLink, shortCode: nsec),
        DeepLink(type: DeepLinkType.challenge, challengeNaddr: nsec),
      ]) {
        test('does not render an nsec in a ${link.type.name} link', () {
          expect(link.toString().toLowerCase(), isNot(contains('nsec1')));
        });
      }

      test('renders an uppercase nsec in a profile link as redacted', () {
        final link = DeepLink(
          type: DeepLinkType.profile,
          npub: nsec.toUpperCase(),
        );

        expect(link.toString(), contains('<redacted>'));
      });

      test('renders a profile npub with its hex, as other logs do', () {
        const npub =
            'npub10elfcs4fr0l0r8af98jlmgdh9c8tcxjvz9qkw038js35mp4dma8qzvjptg';
        const hex =
            '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e';
        const link = DeepLink(type: DeepLinkType.profile, npub: npub);

        expect(link.toString(), contains('$npub ($hex)'));
      });
    });
  });

  group('DeepLinkService URL Parsing', () {
    group('Video URL Parsing', () {
      test('parses valid video URL correctly', () {
        const videoId = 'abc123def456';
        const url = 'https://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
        expect(result.npub, isNull);
      });

      test('parses video URL with 64-char hex ID', () {
        const videoId =
            'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';
        const url = 'https://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('parses video URL with note1 event reference', () {
        const videoId =
            'note1w3jhxaq69g8m70m7g6g8j2rf7x0s5h7k0d0l0m9d3c4s5u6v7w8q9xyz0p';
        const url = 'https://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('parses video URL with nevent reference', () {
        const videoId =
            'nevent1qqsqzg69v7y6hn00qy352euf40x77qfrg4ncn27dauqjx3t83x4ummspz4mhxue69uhhyetvv9ujuetcv9khqmr99e3k7mgprpmhxue69uhhyetvv9ujumn0wd68ytnhd9hxgqgawaehxw309aex2mrp0yhxgetnwss82un9wfjkccte9ehx7um5wghx7un8qgswaehxw309aex2mrp0yh8xarj9e3k7mgzyq8';
        const url = 'https://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('handles video URL with trailing slash', () {
        const videoId = 'abc123';
        const url = 'https://divine.video/video/$videoId/';

        final result = DeepLinkService.parseDeepLink(url);

        // Should still parse - trailing slash creates empty segment
        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects video URL without ID', () {
        const url = 'https://divine.video/video';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
        expect(result.videoRef, isNull);
      });

      // #10929: a d tag can name videos from more than one account.
      test('reads the author a video link names', () {
        const author =
            'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/video/abc123?author=${author.toUpperCase()}',
        );

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals('abc123'));
        expect(result.videoAuthor, equals(author));
      });

      test('ignores an author that is not a hex pubkey', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/video/abc123?author=npub1notahexkey',
        );

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals('abc123'));
        expect(result.videoAuthor, isNull);
      });

      test('rejects video URL with extra path segments', () {
        const url = 'https://divine.video/video/abc123/extra';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });
    });

    group('Profile URL Parsing', () {
      test('parses valid profile URL correctly', () {
        const npub = 'npub1abc123def456';
        const url = 'https://divine.video/profile/$npub';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.profile));
        expect(result.npub, equals(npub));
        expect(result.videoRef, isNull);
      });

      test('parses profile URL with real npub format', () {
        const npub =
            'npub1sn0wdenkukak0d9dfczzeacvhkrgz92ak56egt7vdgzn8pv2wfqqhrjdv9';
        const url = 'https://divine.video/profile/$npub';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.profile));
        expect(result.npub, equals(npub));
      });

      test('rejects profile URL without npub', () {
        const url = 'https://divine.video/profile';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
        expect(result.npub, isNull);
      });

      test('parses profile URL with video index', () {
        const npub = 'npub1abc123def456';
        const url = 'https://divine.video/profile/$npub/3';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.profile));
        expect(result.npub, equals(npub));
        expect(result.index, equals(3));
      });

      test('parses profile URL with non-numeric index as null', () {
        const npub = 'npub1abc123def456';
        const url = 'https://divine.video/profile/$npub/extra';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.profile));
        expect(result.npub, equals(npub));
        expect(result.index, isNull);
      });
    });

    group('Hashtag URL Parsing', () {
      test('parses /hashtag/{tag} correctly', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/hashtag/vibes',
        );

        expect(result.type, equals(DeepLinkType.hashtag));
        expect(result.hashtag, equals('vibes'));
        expect(result.index, isNull);
      });

      test('parses /hashtag/{tag}/{index} with index', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/hashtag/music/5',
        );

        expect(result.type, equals(DeepLinkType.hashtag));
        expect(result.hashtag, equals('music'));
        expect(result.index, equals(5));
      });

      test('rejects hashtag URL without tag', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/hashtag',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });
    });

    group('Search URL Parsing', () {
      test('parses /search/{term} correctly', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/search/flutter',
        );

        expect(result.type, equals(DeepLinkType.search));
        expect(result.searchTerm, equals('flutter'));
        expect(result.index, isNull);
      });

      test('parses /search/{term}/{index} with index', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/search/dart/2',
        );

        expect(result.type, equals(DeepLinkType.search));
        expect(result.searchTerm, equals('dart'));
        expect(result.index, equals(2));
      });

      test('rejects search URL without term', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/search',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });
    });

    group('List URL Parsing', () {
      const authorPubkey = syntheticTestPubkey;

      test('parses /list/{listId}', () {
        const url = 'https://divine.video/list/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, isNull);
        expect(result.listId, equals('my-vines'));
      });

      test('parses /list/{listId} on www host', () {
        const url = 'https://www.divine.video/list/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, isNull);
        expect(result.listId, equals('my-vines'));
      });

      test('parses /list/{pubkey}/{listId} with hex pubkey', () {
        const url = 'https://divine.video/list/$authorPubkey/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('my-vines'));
        expect(result.videoRef, isNull);
        expect(result.npub, isNull);
      });

      test('normalizes uppercase hex pubkey to lowercase', () {
        final url =
            'https://divine.video/list/${authorPubkey.toUpperCase()}/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, equals(authorPubkey));
      });

      test('normalizes npub author to hex', () {
        final npub = NostrKeyUtils.encodePubKey(authorPubkey);
        final url = 'https://divine.video/list/$npub/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('my-vines'));
      });

      test('normalizes nprofile author to hex', () {
        final nprofile = NIP19Tlv.encodeNprofile(
          Nprofile(
            pubkey: authorPubkey,
            relays: ['wss://relay.divine.video'],
          ),
        );
        final url = 'https://divine.video/list/$nprofile/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('my-vines'));
      });

      test('parses /people-lists/{listId}?owner={pubkey}', () {
        const url =
            'https://divine.video/people-lists/crew?owner=$authorPubkey';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('crew'));
      });

      test('normalizes an npub people list owner to hex', () {
        final npub = NostrKeyUtils.encodePubKey(authorPubkey);
        final url = 'https://divine.video/people-lists/crew?owner=$npub';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listPubkey, equals(authorPubkey));
      });

      test('ignores a people list link without an owner', () {
        // Without an owner the path names the viewer's own list, which
        // nobody else can open.
        const url = 'https://divine.video/people-lists/crew';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('ignores a people list link with a malformed owner', () {
        const url = 'https://divine.video/people-lists/crew?owner=not-a-key';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('parses /people-lists/{pubkey}/{listId}, the web address', () {
        // The shape the Share action sends and divine.video routes.
        const url = 'https://divine.video/people-lists/$authorPubkey/crew';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('crew'));
      });

      test('normalizes an npub author in the web people list address', () {
        final npub = NostrKeyUtils.encodePubKey(authorPubkey);
        final url = 'https://divine.video/people-lists/$npub/crew';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('crew'));
      });

      test('decodes a URL-encoded people list identifier', () {
        const url = 'https://divine.video/people-lists/$authorPubkey/my%20crew';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listId, equals('my crew'));
      });

      test('ignores a people list address whose author is not a key', () {
        const url = 'https://divine.video/people-lists/not-a-key/crew';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('ignores a list link whose author npub does not decode', () {
        const url =
            'https://divine.video/list/$syntheticMisspelledNpub/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('decodes URL-encoded list identifiers', () {
        const url =
            'https://divine.video/list/$authorPubkey/my%20favorite%20vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listId, equals('my favorite vines'));
      });

      test('treats a two-segment list URL as a local list id', () {
        const url = 'https://divine.video/list/$authorPubkey';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, isNull);
        expect(result.listId, equals(authorPubkey));
      });

      test('rejects a 2-segment list URL with an empty list id '
          '(trailing slash)', () {
        const url = 'https://divine.video/list/';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
        expect(result.listId, isNull);
      });

      test('rejects a 3-segment list URL with an empty list id '
          '(trailing slash)', () {
        // A trailing slash yields a 3rd, empty path segment, so this reaches
        // the parse branch with a valid pubkey and an empty list id — the
        // isEmpty half of the guard, distinct from the missing-segment case.
        const url = 'https://divine.video/list/$authorPubkey/';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
        expect(result.listId, isNull);
      });

      test('rejects bare /list path', () {
        const url = 'https://divine.video/list';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects list URL with an invalid author pubkey', () {
        const url = 'https://divine.video/list/not-a-pubkey/my-vines';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects list URL with extra path segments', () {
        const url = 'https://divine.video/list/$authorPubkey/my-vines/extra';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('parses web compilation /list/{pubkey}/{listId}/play URLs', () {
        const url = 'https://divine.video/list/$authorPubkey/my-vines/play';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.list));
        expect(result.listPubkey, equals(authorPubkey));
        expect(result.listId, equals('my-vines'));
      });
    });

    group('Web Video, User, and Root NIP-19 URL Parsing', () {
      test('parses legacy Vine /v/{legacyVineId} video URLs', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/v/h7x8y9abc',
        );

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals('h7x8y9abc'));
      });

      test('parses /u/{npub} and /u/{npub}/play profile URLs', () {
        for (final url in [
          'https://divine.video/u/$syntheticTestNpub',
          'https://divine.video/u/$syntheticTestNpub/play',
          'https://www.divine.video/u/$syntheticTestPubkey',
        ]) {
          final result = DeepLinkService.parseDeepLink(url);
          expect(result.type, equals(DeepLinkType.profile), reason: url);
          expect(result.npub, equals(syntheticTestNpub), reason: url);
        }
      });

      test('parses root /{npub} and /{nprofile} URLs on apex and www', () {
        final nprofile = NIP19Tlv.encodeNprofile(
          Nprofile(pubkey: syntheticTestPubkey),
        );
        for (final url in [
          'https://divine.video/$syntheticTestNpub',
          'https://www.divine.video/$nprofile',
        ]) {
          final result = DeepLinkService.parseDeepLink(url);
          expect(result.type, equals(DeepLinkType.profile), reason: url);
          expect(result.npub, equals(syntheticTestNpub), reason: url);
        }
      });

      test('parses root nevent URLs with a video kind', () {
        // A wire-format fixture includes kind 34236. The SDK's encodeNevent
        // currently omits the optional kind TLV.
        const ref =
            'nevent1qqsdatd7al02m0h0m6kmam774klwlh4dhmhaatd7al02m0h0m6kmamcrqsqqppduxtexun';
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/$ref',
        );
        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(ref));
      });

      test('leaves root non-video and untyped event URLs for the browser', () {
        final note = Nip19.encodeNoteId(syntheticTestPubkey);
        final kindlessNevent = NIP19Tlv.encodeNevent(
          Nevent(id: syntheticTestPubkey),
        );
        const textNevent =
            'nevent1qqsdatd7al02m0h0m6kmam774klwlh4dhmhaatd7al02m0h0m6kmamcrqsqqqqqp4q92n8';
        for (final ref in [note, kindlessNevent, textNevent]) {
          final result = DeepLinkService.parseDeepLink(
            'https://divine.video/$ref',
          );
          expect(result.type, equals(DeepLinkType.unknown), reason: ref);
        }
      });

      test('parses root /{naddr} URLs for video, list, and people list', () {
        final videoNaddr = NIP19Tlv.encodeNaddr(
          Naddr(id: 'clip-1', author: syntheticTestPubkey, kind: 34236),
        );
        final listNaddr = NIP19Tlv.encodeNaddr(
          Naddr(id: 'best-loops', author: syntheticTestPubkey, kind: 30005),
        );
        final peopleListNaddr = NIP19Tlv.encodeNaddr(
          Naddr(id: 'crew', author: syntheticTestPubkey, kind: 30000),
        );

        final videoLink = DeepLinkService.parseDeepLink(
          'https://divine.video/$videoNaddr',
        );
        expect(videoLink.type, equals(DeepLinkType.video));
        expect(videoLink.videoRef, equals(videoNaddr));

        final listLink = DeepLinkService.parseDeepLink(
          'https://divine.video/$listNaddr',
        );
        expect(listLink.type, equals(DeepLinkType.list));
        expect(listLink.listPubkey, equals(syntheticTestPubkey));
        expect(listLink.listId, equals('best-loops'));

        final peopleLink = DeepLinkService.parseDeepLink(
          'https://divine.video/$peopleListNaddr',
        );
        expect(peopleLink.type, equals(DeepLinkType.peopleList));
        expect(peopleLink.listPubkey, equals(syntheticTestPubkey));
        expect(peopleLink.listId, equals('crew'));
      });

      test('keeps root naddr links to reserved people lists unroutable', () {
        for (final id in const [
          ...Nip51PeopleListCodec.reservedDTags,
          ...Nip51PeopleListCodec.machineryDTags,
          'allow',
          'pinned',
          'bookmarks',
        ]) {
          final naddr = NIP19Tlv.encodeNaddr(
            Naddr(
              id: id,
              author: syntheticTestPubkey,
              kind: Nip51PeopleListCodec.kind,
            ),
          );
          expect(
            DeepLinkService.parseDeepLink('https://divine.video/$naddr').type,
            equals(DeepLinkType.unknown),
            reason: id,
          );
        }
      });

      test('keeps non-NIP-19 root paths like /exit unknown', () {
        expect(
          DeepLinkService.parseDeepLink('https://divine.video/exit').type,
          equals(DeepLinkType.unknown),
        );
      });

      test('parses authority-less divine:///l/{code} short links', () {
        final valid = DeepLinkService.parseDeepLink('divine:///l/Abc12345');
        expect(valid.type, equals(DeepLinkType.shortLink));
        expect(valid.shortCode, equals('Abc12345'));

        final invalid = DeepLinkService.parseDeepLink('divine:///l/short');
        expect(invalid.type, equals(DeepLinkType.unknown));
      });
    });

    group('Series URL Parsing', () {
      test('parses /series/{pubkey} with a hex creator', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/series/$syntheticTestPubkey',
        );

        expect(result.type, equals(DeepLinkType.series));
        expect(result.listPubkey, equals(syntheticTestPubkey));
        expect(result.listId, isNull);
      });

      test('normalizes an npub or uppercase hex creator to lowercase hex', () {
        for (final creator in [
          syntheticTestNpub,
          syntheticTestPubkey.toUpperCase(),
        ]) {
          final result = DeepLinkService.parseDeepLink(
            'https://divine.video/series/$creator',
          );

          expect(result.type, equals(DeepLinkType.series), reason: creator);
          expect(
            result.listPubkey,
            equals(syntheticTestPubkey),
            reason: creator,
          );
        }
      });

      test('rejects a creator that is not a key', () {
        final result = DeepLinkService.parseDeepLink(
          'https://divine.video/series/not-a-pubkey',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects a bare /series path and extra segments', () {
        for (final url in [
          'https://divine.video/series',
          'https://divine.video/series/$syntheticTestPubkey/extra',
        ]) {
          expect(
            DeepLinkService.parseDeepLink(url).type,
            equals(DeepLinkType.unknown),
            reason: url,
          );
        }
      });

      test('parses the authority-less divine:// form', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///series/$syntheticTestPubkey',
        );

        expect(result.type, equals(DeepLinkType.series));
        expect(result.listPubkey, equals(syntheticTestPubkey));
      });
    });

    group('Signer Callback Parsing', () {
      test('parses NIP-46 callback from native signer apps', () {
        final result = DeepLinkService.parseDeepLink(
          'divine://nostrconnect?x-source=aegis&relay=wss://localrelay.link:28443',
        );

        expect(result.type, equals(DeepLinkType.signerCallback));
        expect(
          result.signerCallbackRelay,
          equals('wss://localrelay.link:28443'),
        );
      });

      DeepLink parseCallback(String relay) => DeepLinkService.parseDeepLink(
        'divine://nostrconnect?x-source=aegis&relay='
        '${Uri.encodeComponent(relay)}',
      );

      // A same-device signer runs its relay on loopback and hands us that
      // address; NIP-46 puts the signer in control of the relays. These are
      // the two Aegis returns, and dropping them would break the pairing the
      // callback exists to finish.
      for (final relay in const [
        'wss://127.0.0.1:28443',
        'ws://127.0.0.1:8081',
        'wss://localrelay.link:28443',
      ]) {
        test('keeps the callback relay hint $relay', () {
          final result = parseCallback(relay);

          expect(result.type, equals(DeepLinkType.signerCallback));
          expect(result.signerCallbackRelay, equals(relay));
        });
      }

      // Anything can open a deep link, so the hint must not point the device
      // at the user's LAN, and cleartext must not leave the device. Dropping
      // a hint leaves the callback itself intact — the handoff still
      // reconnects the relays the session advertised.
      for (final relay in const [
        'wss://192.168.1.10:28443',
        'wss://10.5.0.1:28443',
        'wss://169.254.1.1:28443',
        'wss://signer.local:28443',
        'ws://localrelay.link:28443',
        'http://localrelay.link:28443',
        // The emulator's alias for the developer's laptop, not this device.
        'ws://10.0.2.2:47777',
        'wss://10.0.2.2:47777',
        // Root-anchored respellings of the same private targets.
        'wss://127.0.0.1.',
        'wss://127.0.0.1..',
        'wss://192.168.1.10.',
        'wss://192.168.1.10..',
        'wss://signer.local.',
        'wss://signer.local..',
      ]) {
        test('drops the callback relay hint $relay', () {
          final result = parseCallback(relay);

          expect(result.type, equals(DeepLinkType.signerCallback));
          expect(result.signerCallbackRelay, isNull);
        });
      }

      test('hands on the address it checked, not the raw parameter', () {
        final result = parseCallback('  wss://localrelay.link:28443  ');

        // The policy validates a trimmed URL, so returning the raw one would
        // dial and store a string that was never the one admitted.
        expect(
          result.signerCallbackRelay,
          equals('wss://localrelay.link:28443'),
        );
      });
    });

    // The divine:// scheme splits three ways on the authority: `nostrconnect`
    // is the NIP-46 callback Divine mints, an empty authority addresses an
    // internal app route, and any other authority is untrusted input. These
    // cases pin all three (#6733/#7074).
    group('Custom-Scheme App Routes', () {
      test('routes the authority-less saved-videos link', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///saved-videos',
        );

        expect(result.type, equals(DeepLinkType.savedVideos));
      });

      group('post-analytics link', () {
        const eventId =
            'c218ed9ce99db3c216ca7c70f7a289a3da56fe0b9ba1492b3179db73c8e63a4d';
        const author =
            '81acbb70475b8b715c38d072ce93769ca275783d187990117ec0c01ea849bf95';
        const coordinate = '34236:$author:ip1dd9tAlmw';
        // The activity's own encoding: `&=+?/` are escaped on top of the
        // default query-allowed set, so a d-tag cannot split the query.
        const encodedCoordinate = '34236:$author:ip1dd9tAlmw';

        test('parses the event id and the coordinate', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId?coordinate=$encodedCoordinate',
          );

          expect(result.type, equals(DeepLinkType.postAnalytics));
          expect(result.postEventId, equals(eventId));
          expect(result.postCoordinate, equals(coordinate));
        });

        test('decodes a d-tag the activity percent-encoded', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId'
            '?coordinate=34236:$author:a%26b%3Dc%2Bd%3Fe%2Ff%20g',
          );

          expect(result.type, equals(DeepLinkType.postAnalytics));
          expect(result.postCoordinate, equals('34236:$author:a&b=c+d?e/f g'));
        });

        test('opens without a coordinate when none is given', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId',
          );

          expect(result.type, equals(DeepLinkType.postAnalytics));
          expect(result.postCoordinate, isNull);
        });

        test('drops a coordinate that is not kind:pubkey:d-tag', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId?coordinate=not-a-coordinate',
          );

          expect(result.type, equals(DeepLinkType.postAnalytics));
          expect(result.postCoordinate, isNull);
        });

        test('opens by id when the coordinate has an undecodable escape', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId?coordinate=%FF',
          );

          expect(result.type, equals(DeepLinkType.postAnalytics));
          expect(result.postEventId, equals(eventId));
          expect(result.postCoordinate, isNull);
        });

        test('rejects the authority form', () {
          final result = DeepLinkService.parseDeepLink(
            'divine://post-analytics/$eventId?coordinate=$coordinate',
          );

          expect(result.type, equals(DeepLinkType.unknown));
        });

        test('rejects an id that is short, not hex or not lowercase', () {
          for (final id in [
            eventId.substring(1),
            '${eventId.substring(1)}g',
            eventId.toUpperCase(),
            '${eventId}0',
          ]) {
            final result = DeepLinkService.parseDeepLink(
              'divine:///post-analytics/$id?coordinate=$coordinate',
            );

            expect(result.type, equals(DeepLinkType.unknown), reason: id);
          }
        });

        test('rejects a link with no id', () {
          for (final url in [
            'divine:///post-analytics',
            'divine:///post-analytics/',
            'divine:///post-analytics?coordinate=$coordinate',
          ]) {
            expect(
              DeepLinkService.parseDeepLink(url).type,
              equals(DeepLinkType.unknown),
              reason: url,
            );
          }
        });

        test('rejects extra path segments', () {
          final result = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId/more?coordinate=$coordinate',
          );

          expect(result.type, equals(DeepLinkType.unknown));
        });

        test('is not reachable over https', () {
          final result = DeepLinkService.parseDeepLink(
            'https://divine.video/post-analytics/$eventId',
          );

          expect(result.type, equals(DeepLinkType.unknown));
        });

        // Custom schemes are deny-by-default (#11017): the route is opened by
        // its own exact-shape branch, never by the prefix allow-list.
        test('is not an allow-listed custom-scheme prefix', () {
          expect(
            DeepLinkService.customSchemeRoutablePrefixes,
            isNot(contains('post-analytics')),
          );
        });

        test('formats without the post it names', () {
          final link = DeepLinkService.parseDeepLink(
            'divine:///post-analytics/$eventId?coordinate=$coordinate',
          );

          expect(
            link.toString(),
            equals(
              'DeepLink(type: postAnalytics, postEventId: $eventId, '
              'postCoordinate: $coordinate)',
            ),
          );
        });
      });

      test('rejects an authority-form saved-videos link', () {
        final result = DeepLinkService.parseDeepLink('divine://saved-videos');

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects a divine.video-host link', () {
        final result = DeepLinkService.parseDeepLink(
          'divine://divine.video/saved-videos',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });

      // Regression guard for #6733: an authority Divine never mints must not
      // inherit the signer-callback side effects (relay reconnection, and the
      // attacker-supplied relay that rides along with them).
      test('rejects an unrecognised authority instead of treating it as a '
          'callback', () {
        final result = DeepLinkService.parseDeepLink(
          'divine://attacker-controlled?relay=wss://evil.example',
        );

        expect(result.type, equals(DeepLinkType.unknown));
        expect(result.signerCallbackRelay, isNull);
      });

      test('rejects an unlisted app route instead of treating it as a '
          'callback', () {
        final result = DeepLinkService.parseDeepLink('divine:///settings');

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects a multi-segment app route', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///saved-videos/extra',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects the bare authority-less scheme', () {
        final result = DeepLinkService.parseDeepLink('divine:///');

        expect(result.type, equals(DeepLinkType.unknown));
      });

      // On iOS and macOS a divine:// link reaches the app through the
      // deep-link stream, not as the router's location, so only a typed link
      // navigates. An untyped one was dropped and the app opened on Home.
      test('routes an authority-less video link like its https form', () {
        final result = DeepLinkService.parseDeepLink('divine:///video/1062');

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals('1062'));
      });

      test('keeps the author a custom-scheme video link names', () {
        final author = 'a' * 64;

        final result = DeepLinkService.parseDeepLink(
          'divine:///video/1062?author=$author',
        );

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoAuthor, equals(author));
      });

      test('routes an authority-less hashtag link like its https form', () {
        final result = DeepLinkService.parseDeepLink('divine:///hashtag/vine');

        expect(result.type, equals(DeepLinkType.hashtag));
        expect(result.hashtag, equals('vine'));
      });

      test('routes an authority-less people list link like its https form', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///people-lists/$syntheticTestPubkey/crew',
        );

        expect(result.type, equals(DeepLinkType.peopleList));
        expect(result.listPubkey, equals(syntheticTestPubkey));
        expect(result.listId, equals('crew'));
      });

      test('rejects a people list link that names two authors', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///people-lists/crew'
          '?owner=${testPubkeyFromSeed(1)}&owner=${testPubkeyFromSeed(2)}',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects a multi-segment app route outside the allow-list', () {
        final result = DeepLinkService.parseDeepLink(
          'divine:///settings/help-about',
        );

        expect(result.type, equals(DeepLinkType.unknown));
      });
    });

    group('Unknown URL Patterns', () {
      test('ignores internal app route paths', () {
        const url = '/profile/npub1abc123def456';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects non-divine.video domain', () {
        const url = 'https://example.com/video/abc123';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects wrapped URL on non-divine host', () {
        const url =
            'https://slack-redir.net/link?url=https%3A%2F%2Fdivine.video%2Fprofile%2Fnpub1abc123def456';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects invalid path structure', () {
        const url = 'https://divine.video/unknown/path';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('rejects root URL', () {
        const url = 'https://divine.video/';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('handles malformed URL gracefully', () {
        const url = 'not-a-valid-url';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });

      test('handles empty string gracefully', () {
        const url = '';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.unknown));
      });
    });

    group('URL Scheme Handling', () {
      test('accepts http scheme', () {
        const videoId = 'abc123';
        const url = 'http://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('accepts https scheme', () {
        const videoId = 'abc123';
        const url = 'https://divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('accepts www.divine.video host alias', () {
        const videoId = 'abc123';
        const url = 'https://www.divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      // Regression: an email verification link
      // (https://login.divine.video/verify-email?...) was previously
      // rejected with "Ignoring deep link from non-divine.video domain:
      // login.divine.video". Subdomains of divine.video are still part
      // of our deployment and must not be rejected at the host check.
      test('accepts login.divine.video subdomain', () {
        const videoId = 'abc123';
        const url = 'https://login.divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(
          result.type,
          equals(DeepLinkType.video),
          reason:
              'Subdomains of divine.video must be accepted as Divine '
              'hosts. login.divine.video is the OAuth host used by '
              'verification deep links.',
        );
        expect(result.videoRef, equals(videoId));
      });

      test('accepts arbitrary subdomain of divine.video', () {
        const videoId = 'abc123';
        const url = 'https://staging.divine.video/video/$videoId';

        final result = DeepLinkService.parseDeepLink(url);

        expect(result.type, equals(DeepLinkType.video));
        expect(result.videoRef, equals(videoId));
      });

      test('rejects lookalike domain (divine.video.evil.com)', () {
        const url = 'https://divine.video.evil.com/video/abc123';

        final result = DeepLinkService.parseDeepLink(url);

        expect(
          result.type,
          equals(DeepLinkType.unknown),
          reason:
              'Hosts that merely contain "divine.video" as a non-suffix '
              'must still be rejected.',
        );
      });

      test('rejects domain that ends with divine.video without separator '
          '(notdivine.video)', () {
        const url = 'https://notdivine.video/video/abc123';

        final result = DeepLinkService.parseDeepLink(url);

        expect(
          result.type,
          equals(DeepLinkType.unknown),
          reason:
              'Only divine.video and *.divine.video should be '
              'accepted; sibling domains must not match.',
        );
      });
    });

    group('DeepLink Data Class', () {
      test('creates video deep link with correct data', () {
        const deepLink = DeepLink(
          type: DeepLinkType.video,
          videoRef: 'test123',
        );

        expect(deepLink.type, equals(DeepLinkType.video));
        expect(deepLink.videoRef, equals('test123'));
        expect(deepLink.npub, isNull);
      });

      test('creates profile deep link with correct data', () {
        const deepLink = DeepLink(type: DeepLinkType.profile, npub: 'npub123');

        expect(deepLink.type, equals(DeepLinkType.profile));
        expect(deepLink.npub, equals('npub123'));
        expect(deepLink.videoRef, isNull);
      });

      test('creates unknown deep link with no data', () {
        const deepLink = DeepLink(type: DeepLinkType.unknown);

        expect(deepLink.type, equals(DeepLinkType.unknown));
        expect(deepLink.videoRef, isNull);
        expect(deepLink.npub, isNull);
      });

      test('creates hashtag deep link with index', () {
        const deepLink = DeepLink(
          type: DeepLinkType.hashtag,
          hashtag: 'art',
          index: 2,
        );

        expect(deepLink.type, equals(DeepLinkType.hashtag));
        expect(deepLink.hashtag, equals('art'));
        expect(deepLink.index, equals(2));
      });

      test('creates search deep link', () {
        const deepLink = DeepLink(
          type: DeepLinkType.search,
          searchTerm: 'test',
        );

        expect(deepLink.type, equals(DeepLinkType.search));
        expect(deepLink.searchTerm, equals('test'));
      });
    });

    group('$DeepLink toString', () {
      test('formats video deep link', () {
        const link = DeepLink(type: DeepLinkType.video, videoRef: 'abc');
        expect(link.toString(), equals('DeepLink(type: video, videoRef: abc)'));
      });

      test('formats list deep link with both full pubkey encodings', () {
        // NIP-19's published pubkey test vector.
        const hex =
            '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e';
        const npub =
            'npub10elfcs4fr0l0r8af98jlmgdh9c8tcxjvz9qkw038js35mp4dma8qzvjptg';
        const link = DeepLink(
          type: DeepLinkType.list,
          listPubkey: hex,
          listId: 'my-vines',
        );
        expect(
          link.toString(),
          equals(
            'DeepLink(type: list, listPubkey: $npub ($hex), listId: my-vines)',
          ),
        );
      });

      test('formats profile deep link with index', () {
        const link = DeepLink(
          type: DeepLinkType.profile,
          npub: 'npub1x',
          index: 2,
        );
        expect(
          link.toString(),
          equals('DeepLink(type: profile, npub: npub1x, index: 2)'),
        );
      });

      test('formats saved videos deep link', () {
        const link = DeepLink(type: DeepLinkType.savedVideos);
        expect(link.toString(), equals('DeepLink(type: savedVideos)'));
      });

      test('formats hashtag deep link', () {
        const link = DeepLink(type: DeepLinkType.hashtag, hashtag: 'art');
        expect(
          link.toString(),
          equals('DeepLink(type: hashtag, hashtag: art)'),
        );
      });

      test('formats search deep link', () {
        const link = DeepLink(type: DeepLinkType.search, searchTerm: 'q');
        expect(
          link.toString(),
          equals('DeepLink(type: search, searchTerm: q)'),
        );
      });

      test('formats unknown deep link', () {
        const link = DeepLink(type: DeepLinkType.unknown);
        expect(link.toString(), equals('DeepLink(type: unknown)'));
      });
    });
  });
}
