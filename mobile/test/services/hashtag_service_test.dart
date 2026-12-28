// ABOUTME: Verifies event-driven hashtag statistics and listener ownership.
// ABOUTME: Idle or unchanged feeds must not repeat aggregation work.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/hashtag_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

class _NostrClient extends Mock implements NostrClient {}

class _VideoSource extends Mock implements VideoEventService {
  List<VideoEvent> videos = [];
  final listeners = <VoidCallback>{};
  int reads = 0;
  @override
  List<VideoEvent> get discoveryVideos {
    reads++;
    return videos;
  }

  @override
  List<VideoEvent> get homeFeedVideos => const [];
  @override
  int getEventCount(SubscriptionType type) =>
      type == SubscriptionType.discovery ? videos.length : 0;
  @override
  void addListener(VoidCallback listener) => listeners.add(listener);
  @override
  void removeListener(VoidCallback listener) => listeners.remove(listener);
  void notifyVideoUpdate() {
    for (final listener in listeners.toList()) {
      listener();
    }
  }
}

VideoEvent _video(int index, List<String> tags) {
  final now = clock.now();
  return VideoEvent(
    id: index.toRadixString(16).padLeft(64, '0'),
    pubkey: (index + 1).toRadixString(16).padLeft(64, '0'),
    createdAt: now.millisecondsSinceEpoch ~/ 1000,
    timestamp: now,
    content: 'Synthetic video',
    videoUrl: 'https://example.com/video.mp4',
    hashtags: tags,
  );
}

void main() {
  group(HashtagService, () {
    test('silent source cache clearing retires old hashtag suggestions', () {
      fakeAsync((async) {
        final nostr = _NostrClient();
        when(() => nostr.publicKey).thenReturn('');
        final source = VideoEventService(
          nostr,
          crashReporter: const SilentCrashReporter(),
          visibilityPolicy: const VideoVisibilityPolicy(),
        );
        final service = HashtagService(source);
        source.injectTestVideos([
          _video(1, ['old']),
        ]);
        expect(service.searchHashtags('old'), ['old']);
        source.clearVideoEvents();
        expect(service.searchHashtags('old'), isEmpty);
        expect(async.pendingTimers, isEmpty);
        service.dispose();
        source.dispose();
      });
    });

    test('asynchronous relay bursts share one input scan', () {
      fakeAsync((async) {
        final source = _VideoSource()
          ..videos = [
            _video(1, ['hello']),
          ];
        final service = HashtagService(source);
        final before = source.reads;
        expect(before, greaterThan(0));
        for (var i = 0; i < 20; i++) {
          Timer(Duration(milliseconds: i), source.notifyVideoUpdate);
        }
        async.elapse(const Duration(milliseconds: 50));
        expect(source.reads - before, 1);
        expect(async.pendingTimers, isEmpty);
        service.dispose();
      });
    });

    test('idle services have no periodic timer', () {
      fakeAsync((async) {
        final source = _VideoSource();
        final service = HashtagService(source);
        expect(source.listeners, hasLength(1));
        expect(async.periodicTimerCount, 0);
        async.elapse(const Duration(hours: 1));
        expect(service.allHashtags, isEmpty);
        service.dispose();
        expect(source.listeners, isEmpty);
      });
    });
    test('unchanged video notifications reuse populated statistics', () {
      fakeAsync((async) {
        final source = _VideoSource()
          ..videos = [
            _video(1, ['hello']),
          ];
        final service = HashtagService(source);
        final first = service.getHashtagStats('hello');
        expect(first?.videoCount, 1);
        for (var i = 0; i < 20; i++) {
          source.notifyVideoUpdate();
        }
        async.flushMicrotasks();
        expect(service.getHashtagStats('hello'), same(first));
        service.dispose();
      });
    });
    test('background updates wait until resume and queries reuse the scan', () {
      fakeAsync((async) {
        final source = _VideoSource()
          ..videos = [
            _video(1, ['hello']),
          ];
        final service = HashtagService(source);
        expect(service.getHashtagStats('hello')?.videoCount, 1);
        service.setForeground(foreground: false);
        final reads = source.reads;
        expect(reads, greaterThan(0));
        source.videos = [
          _video(2, ['world']),
        ];
        source.notifyVideoUpdate();
        async.elapse(const Duration(hours: 1));
        expect(source.reads, reads);
        expect(service.getHashtagStats('hello')?.videoCount, 1);
        expect(source.reads, reads);
        service.setForeground(foreground: true);
        expect(service.allHashtags, ['world']);
        final resumedReads = source.reads;
        expect(resumedReads, greaterThan(reads));
        expect(service.getHashtagStats('world')?.videoCount, 1);
        service.getTrendingHashtags();
        service.getEditorsPicks();
        expect(source.reads, resumedReads);
        expect(async.pendingTimers, isEmpty);
        service.dispose();
      });
    });

    test('aggregates unique authors and orders by video count', () {
      final source = _VideoSource()
        ..videos = [
          _video(1, ['popular', 'trending']),
          _video(2, ['popular', 'rare']),
          _video(3, ['popular', 'trending']),
        ];
      final service = HashtagService(source);
      addTearDown(service.dispose);
      expect(service.allHashtags, ['popular', 'trending', 'rare']);
      expect(service.getHashtagStats('popular')?.videoCount, 3);
      expect(service.getHashtagStats('popular')?.authorCount, 3);
      expect(service.getEditorsPicks(), ['popular']);
      expect(service.searchHashtags('Trend'), ['trending']);
      expect(service.getTrendingHashtags(limit: 1), ['popular']);
    });
    test('reads age statistics when needed without an idle timer', () {
      fakeAsync((async) {
        final source = _VideoSource()
          ..videos = [
            _video(1, ['hello']),
          ];
        final service = HashtagService(source);
        expect(service.getHashtagStats('hello')?.recentVideoCount, 1);
        async.elapse(const Duration(hours: 24, seconds: 1));
        expect(service.getHashtagStats('hello')?.recentVideoCount, 0);
        expect(async.pendingTimers, isEmpty);
        service.dispose();
      });
    });
    test('delegates hashtag subscription through the service', () async {
      final source = _VideoSource();
      when(
        () => source.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.hashtag,
          hashtags: ['hello'],
          limit: 25,
          replace: false,
        ),
      ).thenAnswer((_) async {});
      final service = HashtagService(source);
      addTearDown(service.dispose);
      await service.subscribeToHashtagVideos(['hello'], limit: 25);
      verify(
        () => source.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.hashtag,
          hashtags: ['hello'],
          limit: 25,
          replace: false,
        ),
      ).called(1);
    });
    test('a refresh forces a new request for that hashtag alone', () async {
      final source = _VideoSource();
      Future<void> forced() => source.subscribeToVideoFeed(
        subscriptionType: SubscriptionType.hashtag,
        hashtags: ['hello'],
        limit: 50,
        replace: false,
        force: true,
      );
      when(forced).thenAnswer((_) async {});
      final service = HashtagService(source);
      addTearDown(service.dispose);

      await service.subscribeToHashtagVideos(['hello'], refresh: true);

      verify(forced).called(1);
    });
    test('ends a hashtag request only when its last viewer leaves', () {
      final source = _VideoSource();
      final service = HashtagService(source);
      addTearDown(service.dispose);
      final first = Object();
      final second = Object();
      service
        ..addViewer('cats', first)
        ..addViewer('cats', first)
        ..addViewer('cats', second)
        ..addViewer('dogs', second)
        ..removeViewer('cats', second);
      verifyNever(() => source.unsubscribeFromHashtagVideos(any()));

      service.removeViewer('cats', first);

      verify(() => source.unsubscribeFromHashtagVideos('cats')).called(1);
      verifyNever(() => source.unsubscribeFromHashtagVideos('dogs'));
    });
    test('ignores a viewer that never opened the hashtag', () {
      final source = _VideoSource();
      final service = HashtagService(source);
      addTearDown(service.dispose);
      service
        ..addViewer('cats', Object())
        ..removeViewer('cats', Object())
        ..removeViewer('dogs', Object());

      verifyNever(() => source.unsubscribeFromHashtagVideos(any()));
    });
  });
}
