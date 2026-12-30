// ABOUTME: Tests how VideoEventService fills one author's videos: the backfill
// ABOUTME: from other feeds (dedup included) and the query for older videos.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _MockNostrClient extends Mock implements NostrClient {}

const _authorA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _authorB =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

Event _videoEvent(
  String id, {
  required String pubkey,
  int createdAt = 1000,
  String? dTag,
}) {
  // Kind 34236 = addressable short video, the only kind the app accepts.
  final event = Event(
    pubkey,
    34236,
    [
      ['d', dTag ?? id],
      ['url', 'https://example.com/$id.mp4'],
      ['title', 'Video $id'],
    ],
    'content',
    createdAt: createdAt,
  );
  event.id = id;
  return event;
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Duration.zero);
  });

  group('VideoEventService.subscribeToUserVideos backfill', () {
    late VideoEventService service;
    late _MockNostrClient nostr;
    late StreamController<Event> eventStream;

    setUp(() {
      nostr = _MockNostrClient();
      eventStream = StreamController<Event>.broadcast();

      when(() => nostr.isInitialized).thenReturn(true);
      when(() => nostr.connectedRelayCount).thenReturn(1);
      when(() => nostr.connectedRelays).thenReturn(['wss://relay.example.com']);
      when(() => nostr.subscribe(any())).thenAnswer((_) => eventStream.stream);
      when(
        () => nostr.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer((_) => eventStream.stream);

      service = VideoEventService(
        nostr,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    tearDown(() async {
      service.dispose();
      await eventStream.close();
    });

    test("asks for the author's deletions before their videos", () async {
      await service.subscribeToUserVideos(_authorA);

      final filters =
          verify(
                () => nostr.subscribe(
                  captureAny(),
                  onEose: any(named: 'onEose'),
                ),
              ).captured.single
              as List<Filter>;
      expect(filters.map((filter) => filter.kinds), [
        [EventKind.eventDeletion],
        NIP71VideoKinds.getAllVideoKinds(),
        [EventKind.genericRepost],
      ]);
      expect(filters.map((filter) => filter.limit), [50, 50, 10]);
      for (final filter in filters) {
        expect(filter.authors, [_authorA]);
      }
    });

    test('backfills only this author across feeds, newest first', () async {
      service
        ..handleEventForTesting(
          _videoEvent('a-old', pubkey: _authorA, createdAt: 500),
          SubscriptionType.discovery,
        )
        ..handleEventForTesting(
          _videoEvent('a-new', pubkey: _authorA, createdAt: 3000),
          SubscriptionType.homeFeed,
        )
        ..handleEventForTesting(
          _videoEvent('b-1', pubkey: _authorB, createdAt: 2000),
          SubscriptionType.discovery,
        );

      expect(service.discoveryVideos.length, 2, reason: 'discovery seeded');
      expect(service.homeFeedVideos.length, 1, reason: 'home seeded');

      await service.subscribeToUserVideos(_authorA);

      final authored = service.authorVideos(_authorA);
      expect(authored.map((v) => v.id), ['a-new', 'a-old']);
    });

    test('dedupes the same video present in multiple feeds', () async {
      // Same event id (case-insensitive) seeded into two feeds under
      // distinct d-tags, so both feeds retain it and the backfill must
      // collapse them to a single bucket entry.
      service
        ..handleEventForTesting(
          _videoEvent('dup', pubkey: _authorA, dTag: 'd1'),
          SubscriptionType.discovery,
        )
        ..handleEventForTesting(
          _videoEvent('DUP', pubkey: _authorA, dTag: 'd2'),
          SubscriptionType.homeFeed,
        );

      await service.subscribeToUserVideos(_authorA);

      final authored = service.authorVideos(_authorA);
      expect(authored, hasLength(1));
      expect(authored.single.id.toLowerCase(), 'dup');
    });

    test(
      'keeps the request for each author open until that one is ended',
      () async {
        final authorAStream = StreamController<Event>.broadcast();
        final authorBStream = StreamController<Event>.broadcast();

        when(
          () => nostr.subscribe(
            any(),
            subscriptionId: any(named: 'subscriptionId'),
            onEose: any(named: 'onEose'),
          ),
        ).thenAnswer((invocation) {
          final filters = invocation.positionalArguments.single as List<Filter>;
          final authors = filters.first.authors;
          if (authors?.contains(_authorA) ?? false) {
            return authorAStream.stream;
          }
          return authorBStream.stream;
        });

        await service.subscribeToUserVideos(_authorA);
        await service.subscribeToUserVideos(_authorB);
        expect(authorAStream.hasListener, isTrue);
        expect(authorBStream.hasListener, isTrue);

        await service.unsubscribeFromUserVideos(_authorA);

        expect(authorAStream.hasListener, isFalse);
        expect(authorBStream.hasListener, isTrue);

        await authorAStream.close();
        await authorBStream.close();
      },
    );
  });

  group('VideoEventService.queryHistoricalUserVideos', () {
    late VideoEventService service;
    late _MockNostrClient nostr;

    setUp(() {
      nostr = _MockNostrClient();
      when(() => nostr.isInitialized).thenReturn(true);
      when(() => nostr.publicKey).thenReturn('');

      service = VideoEventService(
        nostr,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    tearDown(() => service.dispose());

    Future<QueryResult> relayRead() => nostr.readEvents(
      captureAny(),
      useCache: any(named: 'useCache'),
      requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
      timeout: any(named: 'timeout'),
      silentRelayTimeout: any(named: 'silentRelayTimeout'),
    );

    void stubPage({
      List<Event> events = const [],
      QueryEnd endedBy = QueryEnd.complete,
    }) => when(relayRead).thenAnswer(
      (_) async => QueryResult(
        events: events,
        endedBy: endedBy,
        answeredNetworkRelayCount: 1,
      ),
    );

    test("adds the older videos to the author's list", () async {
      stubPage(
        events: [
          _videoEvent('older', pubkey: _authorA, createdAt: 500),
          _videoEvent('oldest', pubkey: _authorA, createdAt: 100),
        ],
      );

      final finished = await service.queryHistoricalUserVideos(
        _authorA,
        until: 1000,
      );

      expect(finished, isTrue);
      expect(service.authorVideos(_authorA).map((v) => v.id), [
        'older',
        'oldest',
      ]);
    });

    test('keeps the videos of a page a relay did not finish', () async {
      stubPage(
        events: [_videoEvent('older', pubkey: _authorA, createdAt: 500)],
        endedBy: QueryEnd.deadline,
      );

      final finished = await service.queryHistoricalUserVideos(_authorA);

      expect(finished, isFalse);
      expect(service.authorVideos(_authorA).map((v) => v.id), ['older']);
    });

    test(
      'leaves out a video whose deletion request is on the same page',
      () async {
        final deleted = _videoEvent(
          'deleted',
          pubkey: _authorA,
          createdAt: 500,
        );
        stubPage(
          events: [
            deleted,
            _videoEvent('older', pubkey: _authorA, createdAt: 400),
            Event(
              _authorA,
              EventKind.eventDeletion,
              [
                ['e', deleted.id],
              ],
              '',
              createdAt: 600,
            ),
          ],
        );

        await service.queryHistoricalUserVideos(_authorA);

        expect(service.authorVideos(_authorA).map((v) => v.id), ['older']);
      },
    );

    test('asks for the page the caller names', () async {
      stubPage();

      await service.queryHistoricalUserVideos(_authorA, until: 1000, limit: 7);

      final filters = verify(relayRead).captured.single as List<Filter>;
      expect(filters.map((filter) => filter.until), everyElement(1000));
      expect(filters.first.limit, equals(7));
    });
  });
}
