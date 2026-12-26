// ABOUTME: Verifies republishing a video with the series it joins: only that
// ABOUTME: tag changes, and nothing is published when it cannot be done safely.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/personal_event_cache_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockRelayPublisher extends Mock implements SignedEventRelayPublisher {}

class _MockPersonalEventCache extends Mock
    implements PersonalEventCacheService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

final String _owner = testPubkeyFromSeed(1);
final String _series = '30005:$_owner:road-trip';
final String _otherSeries = '30005:$_owner:old-show';

/// 2024-01-01, well before any replacement.
const int _createdAt = 1704067200;

/// Tags that make a video a reply to another one.
final List<List<String>> _replyTags = [
  ['E', 'a' * 64, '', _owner],
  ['K', '34236'],
  ['e', 'a' * 64, '', _owner],
  ['k', '34236'],
];

Event _event({
  List<List<String>> extraTags = const [],
  int createdAt = _createdAt,
  int kind = 34236,
}) => Event(
  _owner,
  kind,
  [
    ['d', 'clip'],
    ['title', 'A clip'],
    ['imeta', 'url https://example.com/clip.mp4', 'm video/mp4'],
    ['a', '34236:$_owner:inspiration', '', 'mention'],
    ...extraTags,
  ],
  'Caption stays',
  createdAt: createdAt,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_event());
    registerFallbackValue(VideoEvent.fromNostrEvent(_event()));
  });

  group(VideoSeriesTagPublisher, () {
    late _MockAuthService auth;
    late _MockRelayPublisher relays;
    late _MockPersonalEventCache cache;
    late _MockVideoEventService videos;
    late LatestVideoRevision latest;
    late List<Event> sent;

    setUp(() {
      auth = _MockAuthService();
      relays = _MockRelayPublisher();
      cache = _MockPersonalEventCache();
      videos = _MockVideoEventService();
      sent = [];
      when(() => auth.currentPublicKeyHex).thenReturn(_owner);
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer(
        (call) async => Event(
          _owner,
          call.namedArguments[#kind] as int,
          call.namedArguments[#tags] as List<List<String>>,
          call.namedArguments[#content] as String,
          createdAt: call.namedArguments[#createdAt] as int,
        ),
      );
      when(() => relays.publishViaWebSocket(any())).thenAnswer((call) async {
        sent.add(call.positionalArguments.single as Event);
        return EventPublishOutcome.published;
      });
    });

    Future<bool> publish(
      Event newest, {
      Event? opened,
      Future<bool> Function(Set<String>)? allowMove,
    }) {
      latest = LatestVideoRevisionFound(newest);
      return VideoSeriesTagPublisher(
        authService: auth,
        relayPublisher: relays,
        personalEventCache: cache,
        videoEventService: videos,
        readLatestRevision: (_, {notOlderThan}) async => latest,
      ).publish(
        VideoEvent.fromNostrEvent(opened ?? newest),
        _series,
        allowMove: allowMove,
      );
    }

    group('publish', () {
      test('adds the series tag and keeps everything else', () async {
        final original = _event(
          extraTags: [
            ['published_at', '1700000000'],
          ],
        );

        expect(await publish(original), isTrue);

        final event = sent.single;
        expect(event.kind, equals(34236));
        expect(event.content, equals('Caption stays'));
        expect(event.createdAt, greaterThan(_createdAt));
        expect(
          event.tags,
          equals([
            ...original.tags,
            ['a', _series, '', 'series'],
          ]),
        );
        expect(
          VideoEvent.fromNostrEvent(event).seriesCoordinate,
          equals(_series),
        );
      });

      test('keeps the post date of a video that carries none', () async {
        expect(await publish(_event()), isTrue);

        // Otherwise the replacement's own date would take its place, and an
        // old video would return to the top of every feed.
        expect(
          VideoEvent.fromNostrEvent(sent.single).createdAt,
          equals(_createdAt),
        );
      });

      test('keeps the post date when the date tag is unreadable', () async {
        final original = _event(
          extraTags: [
            ['published_at', 'unknown'],
          ],
        );

        expect(await publish(original), isTrue);

        final replacement = VideoEvent.fromNostrEvent(sent.single);
        expect(replacement.createdAt, equals(_createdAt));
        expect(replacement.publishedAt, equals('$_createdAt'));
      });

      test(
        'keeps the display date when the last date tag has no value',
        () async {
          final original = _event(
            extraTags: [
              ['published_at', '1700000000'],
              ['published_at'],
            ],
          );

          expect(await publish(original), isTrue);

          final replacement = VideoEvent.fromNostrEvent(sent.single);
          expect(replacement.createdAt, equals(_createdAt));
        },
      );

      test('replaces the series it was in before', () async {
        expect(
          await publish(
            _event(
              extraTags: [
                ['a', _otherSeries, '', 'series'],
              ],
            ),
            allowMove: (sources) async {
              expect(sources, equals({'$_owner:old-show'}));
              return true;
            },
          ),
          isTrue,
        );

        expect(
          sent.single.tags.where((tag) => tag.last == 'series'),
          equals([
            ['a', _series, '', 'series'],
          ]),
        );
      });

      test(
        'does not replace a source the signed revision alone names',
        () async {
          expect(
            await publish(
              _event(
                createdAt: _createdAt + 60,
                extraTags: [
                  ['a', _otherSeries, '', 'series'],
                ],
              ),
              opened: _event(),
            ),
            isFalse,
          );
          expect(sent, isEmpty);
        },
      );

      test('builds on the newest revision, not the one in hand', () async {
        final newest = _event(
          createdAt: _createdAt + 60,
          extraTags: [
            ['t', 'added-elsewhere'],
          ],
        );

        expect(await publish(newest, opened: _event()), isTrue);

        expect(sent.single.tags, contains(equals(['t', 'added-elsewhere'])));
      });

      test('shows the new revision on this device', () async {
        await publish(_event());

        verify(() => cache.cacheUserEvent(sent.single)).called(1);
        final shown =
            verify(() => videos.updateVideoEvent(captureAny())).captured.single
                as VideoEvent;
        expect(shown.seriesCoordinate, equals(_series));
      });

      test('publishes nothing when the video already names it', () async {
        expect(
          await publish(
            _event(
              extraTags: [
                ['a', _series, '', 'series'],
              ],
            ),
          ),
          isTrue,
        );

        expect(sent, isEmpty);
      });

      for (final (name, kind, tags) in [
        ('a video reply', 34236, _replyTags),
        (
          'a video reply that already names the series',
          34236,
          [
            ..._replyTags,
            ['a', _series, '', 'series'],
          ],
        ),
        ('a normal-length video', 34235, const <List<String>>[]),
      ]) {
        test('refuses a video whose newest revision is $name', () async {
          expect(
            await publish(
              _event(createdAt: _createdAt + 60, kind: kind, extraTags: tags),
              opened: _event(),
            ),
            isFalse,
          );
          expect(sent, isEmpty);
        });
      }

      test("refuses a video that is not the account's", () async {
        when(
          () => auth.currentPublicKeyHex,
        ).thenReturn(testPubkeyFromSeed(2));

        expect(await publish(_event()), isFalse);

        expect(sent, isEmpty);
      });

      test('publishes nothing once the account changed', () async {
        var reads = 0;
        when(() => auth.currentPublicKeyHex).thenAnswer(
          (_) => reads++ == 0 ? _owner : testPubkeyFromSeed(2),
        );

        expect(await publish(_event()), isFalse);

        expect(sent, isEmpty);
      });

      test('fails when the video is gone', () async {
        final publisher = VideoSeriesTagPublisher(
          authService: auth,
          relayPublisher: relays,
          personalEventCache: cache,
          videoEventService: videos,
          readLatestRevision: (_, {notOlderThan}) async =>
              const LatestVideoRevisionAbsent(),
        );

        expect(
          await publisher.publish(VideoEvent.fromNostrEvent(_event()), _series),
          isFalse,
        );
        expect(sent, isEmpty);
      });

      test('fails when it cannot be signed', () async {
        when(
          () => auth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer((_) async => null);

        expect(await publish(_event()), isFalse);

        expect(sent, isEmpty);
      });

      test('fails, changing nothing here, when no relay takes it', () async {
        when(
          () => relays.publishViaWebSocket(any()),
        ).thenAnswer((_) async => EventPublishOutcome.rejected);

        expect(await publish(_event()), isFalse);

        verifyNever(() => cache.cacheUserEvent(any()));
        verifyNever(() => videos.updateVideoEvent(any()));
      });
    });
  });
}
