// ABOUTME: Tests the block/mute bus bridge — VideoEventService listens to the
// blocklist changes it is given and emits removedVideoIds for every
// cached video by the affected author when an "addition" event fires.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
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

VideoEvent _video({required String id, required String pubkey}) {
  final now = DateTime.now();
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: now.millisecondsSinceEpoch ~/ 1000,
    content: '',
    timestamp: now,
    title: id,
    videoUrl: 'https://example.com/$id.mp4',
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
  });

  group('VideoEventService blocklist sweep', () {
    late VideoEventService service;
    late ContentBlocklistRepository blocklistRepo;
    late _MockNostrClient nostrClient;

    setUp(() {
      nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => nostrClient.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());

      // No prefs — in-memory blocklist for the test.
      blocklistRepo = ContentBlocklistRepository();
      service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
        blocklistChanges: blocklistRepo.changes,
      );
    });

    tearDown(() {
      service.dispose();
      blocklistRepo.dispose();
    });

    test('blockUser triggers a sweep — removedVideoIds emits every cached id '
        'for the blocked author', () async {
      const author = 'author-pubkey';
      service.debugSeedAuthorBucket(author, [
        _video(id: 'v1', pubkey: author),
        _video(id: 'v2', pubkey: author),
        _video(id: 'v3', pubkey: author),
      ]);

      final emitted = <String>[];
      final sub = service.removedVideoIds.listen(emitted.add);
      addTearDown(sub.cancel);

      await blocklistRepo.blockUser(author);
      await pumpEventQueue();

      expect(emitted, containsAll(['v1', 'v2', 'v3']));
      expect(emitted.length, 3);
    });

    test('unblockUser does NOT trigger a sweep (no-op for removals)', () async {
      const author = 'author-pubkey';
      await blocklistRepo.blockUser(author); // pre-block so unblock fires
      service.debugSeedAuthorBucket(author, [_video(id: 'v1', pubkey: author)]);

      // Listener after pre-block so the initial blocked emit isn't counted.
      final emitted = <String>[];
      final sub = service.removedVideoIds.listen(emitted.add);
      addTearDown(sub.cancel);

      await blocklistRepo.unblockUser(author);
      await pumpEventQueue();

      expect(emitted, isEmpty);
    });

    test(
      'sweep does NOT mark videos as deleted (block is reversible)',
      () async {
        const author = 'author-pubkey';
        final video = _video(id: 'v1', pubkey: author);
        service.debugSeedAuthorBucket(author, [video]);

        await blocklistRepo.blockUser(author);
        await pumpEventQueue();

        // The session-tombstone set is reserved for irrevocable
        // user-initiated deletions. Unblocking should restore visibility,
        // which would be impossible if we polluted the tombstone set.
        expect(service.isVideoEventKnownDeleted(video), isFalse);
      },
    );

    test('block on author with no cached videos is a silent no-op', () async {
      final emitted = <String>[];
      final sub = service.removedVideoIds.listen(emitted.add);
      addTearDown(sub.cancel);

      await blocklistRepo.blockUser('unknown-author');
      await pumpEventQueue();

      expect(emitted, isEmpty);
    });

    test('re-blocking the same author is dedupe at the repository level — no '
        'duplicate sweep', () async {
      const author = 'author-pubkey';
      service.debugSeedAuthorBucket(author, [_video(id: 'v1', pubkey: author)]);

      await blocklistRepo.blockUser(author);
      await pumpEventQueue();

      final emitted = <String>[];
      final sub = service.removedVideoIds.listen(emitted.add);
      addTearDown(sub.cancel);

      await blocklistRepo.blockUser(author); // already blocked → no-op
      await pumpEventQueue();

      expect(emitted, isEmpty);
    });

    test('dispose cancels the blocklist subscription', () async {
      // Build a separate service so the global tearDown does not double-
      // dispose. Pre-existing helpers (`service`, `blocklistRepo`) stay
      // owned by the outer setUp/tearDown.
      final localNostr = _MockNostrClient();
      when(() => localNostr.isInitialized).thenReturn(true);
      when(() => localNostr.connectedRelayCount).thenReturn(1);
      when(
        () => localNostr.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());
      final changes = StreamController<BlocklistChange>.broadcast();
      addTearDown(changes.close);
      final localService = VideoEventService(
        localNostr,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
        blocklistChanges: changes.stream,
      );

      expect(
        changes.hasListener,
        isTrue,
        reason: 'an attached service listens',
      );

      localService.dispose();
      await pumpEventQueue();

      // dispose closes removedVideoIds first, so a missed cancel would not
      // show up in the emitted ids; watch the listener itself.
      expect(changes.hasListener, isFalse);
    });
  });

  // Regression for #4782: sound pages, lists and notifications read a loaded
  // video by its id, after the check on arrival.
  group('VideoEventService getVideoById', () {
    final author = testPubkeyFromSeed(1);
    final reposter = testPubkeyFromSeed(2);
    var hidden = false;

    for (final (name, policy) in [
      (
        'by an account that is now hidden',
        VideoVisibilityPolicy(
          isAuthorBlocked: (pubkey) => hidden && pubkey == author,
        ),
      ),
      (
        'whose reposter is now blocked',
        VideoVisibilityPolicy(
          isReposterBlocked: (pubkey) => hidden && pubkey == reposter,
        ),
      ),
      (
        'from a source that is now turned off',
        VideoVisibilityPolicy(isSourceHidden: (_) => hidden),
      ),
    ]) {
      test('leaves out a loaded video $name', () {
        hidden = false;
        final nostrClient = _MockNostrClient();
        when(() => nostrClient.publicKey).thenReturn('');
        final service = VideoEventService(
          nostrClient,
          crashReporter: const SilentCrashReporter(),
          visibilityPolicy: policy,
        );
        addTearDown(service.dispose);
        final video = _video(id: 'v1', pubkey: author).copyWith(
          isRepost: true,
          reposterPubkey: reposter,
          reposterPubkeys: [reposter],
        );
        service.addVideoEvent(video);
        expect(service.getVideoById(video.id), equals(video));

        hidden = true;

        expect(service.getVideoById(video.id), isNull);
      });
    }
  });
}
