// ABOUTME: Tests the deletion side-channel — removeVideoCompletely fires on
// the removedVideoIds broadcast stream so subscribers (FullscreenFeedBloc,
// profileFeedProvider) can drop the id without waiting for a route change.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

VideoEvent _videoEvent({
  required String id,
  required String pubkey,
  required String dTag,
  int kind = 34236,
}) {
  final event =
      Event(
          pubkey,
          kind,
          [
            ['d', dTag],
            ['url', 'https://example.com/$id.mp4'],
          ],
          'test video',
          createdAt: 1000,
        )
        ..id = id
        ..sig = 'sig-$id';
  return VideoEvent.fromNostrEvent(event, permissive: true);
}

Event _deletionEvent({
  required String id,
  required String pubkey,
  required List<List<String>> tags,
}) {
  return Event(pubkey, 5, tags, 'delete', createdAt: 1001)
    ..id = id
    ..sig = 'sig-$id';
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService.removedVideoIds', () {
    late VideoEventService service;
    late _MockNostrClient nostrClient;

    setUp(() {
      nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(() => nostrClient.publicKey).thenReturn(
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      when(
        () => nostrClient.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());

      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
    });

    tearDown(() {
      service.dispose();
    });

    test('removeVideoCompletely emits the id on the bus', () async {
      final emitted = <String>[];
      final subscription = service.removedVideoIds.listen(emitted.add);
      addTearDown(subscription.cancel);

      service.removeVideoCompletely('vid-1');
      await pumpEventQueue();

      expect(emitted, equals(['vid-1']));
    });

    test('emits even when the video was not in any active feed', () async {
      // Mirrors the log line "Video ... marked as deleted (was not in any
      // active feeds)" — the side-channel must still fire so a fullscreen
      // bloc holding the id in its own list drops it.
      final emitted = <String>[];
      final subscription = service.removedVideoIds.listen(emitted.add);
      addTearDown(subscription.cancel);

      service.removeVideoCompletely('phantom');
      await pumpEventQueue();

      expect(emitted, equals(['phantom']));
    });

    test('notifies listeners when the video was not in any active feed', () {
      var notifyCount = 0;
      service.addListener(() => notifyCount++);

      service.removeVideoCompletely('phantom');

      expect(notifyCount, 1);
    });

    test('emits one event per call, in dispatch order', () async {
      final emitted = <String>[];
      final subscription = service.removedVideoIds.listen(emitted.add);
      addTearDown(subscription.cancel);

      service
        ..removeVideoCompletely('a')
        ..removeVideoCompletely('b')
        ..removeVideoCompletely('c');

      await pumpEventQueue();
      expect(emitted, equals(['a', 'b', 'c']));
    });

    test('broadcast: a late subscriber misses past emits but receives '
        'future emits', () async {
      final earlyEmits = <String>[];
      final lateEmits = <String>[];
      final earlySub = service.removedVideoIds.listen(earlyEmits.add);
      addTearDown(earlySub.cancel);
      service.removeVideoCompletely('past');
      await pumpEventQueue();
      expect(earlyEmits, equals(['past']));

      final lateSub = service.removedVideoIds.listen(lateEmits.add);
      addTearDown(lateSub.cancel);
      service.removeVideoCompletely('future');
      await pumpEventQueue();

      expect(earlyEmits, equals(['past', 'future']));
      expect(lateEmits, equals(['future']));
    });

    test(
      'addressable removal emits requested id when only a sibling is cached',
      () async {
        const pubkey =
            'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
        final removal = expectLater(
          service.removedVideoIds,
          emitsInAnyOrder(['held-fullscreen-id', 'cached-replacement-id']),
        );

        final deletedVideo = _videoEvent(
          id: 'held-fullscreen-id',
          pubkey: pubkey,
          dTag: 'shared-vine-id',
        );
        final cachedSibling = _videoEvent(
          id: 'cached-replacement-id',
          pubkey: pubkey,
          dTag: 'shared-vine-id',
        );

        service.addVideoEventForTesting(
          cachedSibling,
          SubscriptionType.discovery,
        );

        service.removeVideoEventCompletely(deletedVideo);
        await removal;
      },
    );

    test('isVideoEventKnownDeleted reflects the tombstone after emit', () {
      const pubkey =
          'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
      final removed = _videoEvent(id: 'vid-1', pubkey: pubkey, dTag: 'one');
      final other = _videoEvent(id: 'vid-2', pubkey: pubkey, dTag: 'two');

      service.removeVideoCompletely(removed.id);

      expect(service.isVideoEventKnownDeleted(removed), isTrue);
      expect(service.isVideoEventKnownDeleted(other), isFalse);
    });

    test(
      'observed author deletion removes a matching cached profile video',
      () async {
        const author =
            'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
        const videoId =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const deletionId =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final removal = expectLater(service.removedVideoIds, emits(videoId));

        final video = _videoEvent(
          id: videoId,
          pubkey: author,
          dTag: 'deleted-vine-id',
        );
        service.addVideoEventForTesting(
          video,
          SubscriptionType.profile,
        );

        service.handleEventForTesting(
          _deletionEvent(
            id: deletionId,
            pubkey: author,
            tags: [
              ['e', videoId],
              ['k', '34236'],
            ],
          ),
          SubscriptionType.profile,
        );
        await removal;

        expect(service.authorVideos(author), isEmpty);
        expect(service.isVideoEventKnownDeleted(video), isTrue);
      },
    );

    test('observed deletion from a different pubkey is ignored', () async {
      const author =
          'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
      const attacker =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      const videoId =
          '3333333333333333333333333333333333333333333333333333333333333333';
      const deletionId =
          '4444444444444444444444444444444444444444444444444444444444444444';
      final emitted = <String>[];
      final sub = service.removedVideoIds.listen(emitted.add);
      addTearDown(sub.cancel);

      final video = _videoEvent(
        id: videoId,
        pubkey: author,
        dTag: 'protected-vine-id',
      );
      service.addVideoEventForTesting(
        video,
        SubscriptionType.profile,
      );

      service.handleEventForTesting(
        _deletionEvent(
          id: deletionId,
          pubkey: attacker,
          tags: [
            ['e', videoId],
            ['a', '34236:$author:protected-vine-id'],
            ['k', '34236'],
          ],
        ),
        SubscriptionType.profile,
      );
      await pumpEventQueue();

      expect(service.authorVideos(author).map((v) => v.id), contains(videoId));
      expect(service.isVideoEventKnownDeleted(video), isFalse);
      expect(emitted, isEmpty);
    });

    test(
      'observed addressable deletion tombstones replacement event ids',
      () async {
        const author =
            'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
        const olderId =
            '5555555555555555555555555555555555555555555555555555555555555555';
        const replacementId =
            '6666666666666666666666666666666666666666666666666666666666666666';
        const deletionId =
            '7777777777777777777777777777777777777777777777777777777777777777';
        final removal = expectLater(
          service.removedVideoIds,
          emitsInAnyOrder([olderId, replacementId]),
        );

        final older = _videoEvent(
          id: olderId,
          pubkey: author,
          dTag: 'same-addressable-video',
        );
        final replacement = _videoEvent(
          id: replacementId,
          pubkey: author,
          dTag: 'same-addressable-video',
        );
        service
          ..addVideoEventForTesting(
            older,
            SubscriptionType.profile,
          )
          ..addVideoEventForTesting(
            replacement,
            SubscriptionType.discovery,
          );

        service.handleEventForTesting(
          _deletionEvent(
            id: deletionId,
            pubkey: author,
            tags: [
              ['a', '34236:$author:same-addressable-video'],
              ['k', '34236'],
            ],
          ),
          SubscriptionType.profile,
        );
        await removal;

        expect(service.authorVideos(author), isEmpty);
        expect(service.isVideoEventKnownDeleted(older), isTrue);
        expect(service.isVideoEventKnownDeleted(replacement), isTrue);
      },
    );

    test('observed Kind 34235 deletion tombstones its coordinate', () {
      const author =
          'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
      const deletionId =
          '8888888888888888888888888888888888888888888888888888888888888888';
      final replacement = _videoEvent(
        id: '9999999999999999999999999999999999999999999999999999999999999999',
        pubkey: author,
        dTag: 'normal-video',
        kind: 34235,
      );

      service.handleEventForTesting(
        _deletionEvent(
          id: deletionId,
          pubkey: author,
          tags: [
            ['a', '34235:$author:normal-video'],
            ['k', '34235'],
          ],
        ),
        SubscriptionType.profile,
      );

      expect(service.isVideoEventKnownDeleted(replacement), isTrue);
    });

    test('dispose closes the stream', () async {
      final closedRemoved = expectLater(service.removedVideoIds, emitsDone);
      final closedTombstones = expectLater(
        service.deletionTombstonesChanged,
        emitsDone,
      );
      service.dispose();
      // Re-create for tearDown safety — overrides the field.
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
      );
      await closedRemoved;
      await closedTombstones;
    });

    test(
      'observed remote a-tag deletion for uncached video notifies '
      'deletionTombstonesChanged once while removedVideoIds stays empty',
      () async {
        const author =
            'c3dd74d68e414f0305db9f7dc96ec32e616502e6ccf5bbf5739de19a96b67f3e';
        const dTag = 'dm-only-clip';
        const deletionId =
            '7777777777777777777777777777777777777777777777777777777777777777';
        final uncached = _videoEvent(
          id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          pubkey: author,
          dTag: dTag,
        );
        final removed = <String>[];
        var tombstoneSignals = 0;
        final removedSub = service.removedVideoIds.listen(removed.add);
        final tombstoneSub = service.deletionTombstonesChanged.listen(
          (_) => tombstoneSignals++,
        );
        addTearDown(() async {
          await removedSub.cancel();
          await tombstoneSub.cancel();
        });

        final deletion = _deletionEvent(
          id: deletionId,
          pubkey: author,
          tags: [
            ['a', '34236:$author:$dTag'],
            ['k', '34236'],
          ],
        );

        service.handleEventForTesting(deletion, SubscriptionType.profile);
        await pumpEventQueue();

        expect(removed, isEmpty);
        expect(service.isVideoEventKnownDeleted(uncached), isTrue);
        expect(tombstoneSignals, 1);

        // A duplicate or older deletion for the same coordinate is a no-op.
        service.handleEventForTesting(deletion, SubscriptionType.profile);
        await pumpEventQueue();
        expect(tombstoneSignals, 1);
      },
    );

    group('observed e-tag deletion of an uncached video', () {
      const author = syntheticTestPubkey;
      const otherAuthor = syntheticOtherTestPubkey;
      const videoId =
          'bbbb000000000000000000000000000000000000000000000000000000000001';
      const deletionId =
          'bbbb000000000000000000000000000000000000000000000000000000000002';

      // A profile grid fed by REST holds videos the service never cached, so
      // an author's deletion can arrive before, or without, its video.
      Event eOnlyDeletion() => _deletionEvent(
        id: deletionId,
        pubkey: author,
        tags: [
          ['e', videoId],
          ['k', '34236'],
        ],
      );

      test('tombstones the video once it is seen', () async {
        var tombstoneSignals = 0;
        final sub = service.deletionTombstonesChanged.listen(
          (_) => tombstoneSignals++,
        );
        addTearDown(sub.cancel);

        service.handleEventForTesting(
          eOnlyDeletion(),
          SubscriptionType.profile,
        );
        await pumpEventQueue();

        final video = _videoEvent(
          id: videoId,
          pubkey: author,
          dTag: 'rest-only',
        );
        expect(service.isVideoEventKnownDeleted(video), isTrue);
        expect(tombstoneSignals, 1);
      });

      test('does not tombstone the same id signed by another author', () {
        service.handleEventForTesting(
          eOnlyDeletion(),
          SubscriptionType.profile,
        );

        final own = _videoEvent(id: videoId, pubkey: author, dTag: 'rest-only');
        final forged = _videoEvent(
          id: videoId,
          pubkey: otherAuthor,
          dTag: 'rest-only',
        );
        expect(service.isVideoEventKnownDeleted(own), isTrue);
        expect(service.isVideoEventKnownDeleted(forged), isFalse);
      });

      test('notifies listeners, so an open profile grid drops the video', () {
        var notified = 0;
        void listener() => notified++;
        service.addListener(listener);
        addTearDown(() => service.removeListener(listener));

        service.handleEventForTesting(
          eOnlyDeletion(),
          SubscriptionType.profile,
        );

        expect(notified, greaterThan(0));
      });

      test('keeps the video out when it arrives after the deletion', () {
        Event rawVideo(String id, String dTag) =>
            Event(
                author,
                34236,
                [
                  ['d', dTag],
                  ['url', 'https://example.com/$id.mp4'],
                ],
                'test video',
                createdAt: 1000,
              )
              ..id = id
              ..sig = 'sig-$id';
        const keptId =
            'bbbb000000000000000000000000000000000000000000000000000000000003';

        service
          ..handleEventForTesting(eOnlyDeletion(), SubscriptionType.profile)
          ..handleEventForTesting(
            rawVideo(videoId, 'rest-only'),
            SubscriptionType.profile,
          )
          ..handleEventForTesting(
            rawVideo(keptId, 'kept'),
            SubscriptionType.profile,
          );

        expect(service.authorVideos(author).map((v) => v.id), [keptId]);
      });
    });

    test(
      'seedKnownDeletionTombstones notifies once per newly added event id',
      () async {
        var signals = 0;
        final sub = service.deletionTombstonesChanged.listen((_) => signals++);
        addTearDown(sub.cancel);

        service.seedKnownDeletionTombstones(eventIds: const ['vid-a', 'vid-b']);
        await pumpEventQueue();
        expect(signals, 1);

        // Seeding already-known ids does not re-emit.
        service.seedKnownDeletionTombstones(eventIds: const ['vid-a', 'vid-b']);
        await pumpEventQueue();
        expect(signals, 1);

        // Adding a new id notifies again.
        service.seedKnownDeletionTombstones(eventIds: const ['vid-b', 'vid-c']);
        await pumpEventQueue();
        expect(signals, 2);
      },
    );
  });
}
