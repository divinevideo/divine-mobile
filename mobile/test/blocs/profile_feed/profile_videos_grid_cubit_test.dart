import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_feed/profile_videos_grid_cubit.dart';

void main() {
  group(ProfileVideosGridCubit, () {
    final now = DateTime.utc(2026);
    VideoEvent video(String digit, {int age = 0, String? title = 'Draft'}) {
      final published = now.subtract(Duration(seconds: age));
      return VideoEvent(
        id: digit * 64,
        pubkey: 'a' * 64,
        createdAt: published.millisecondsSinceEpoch ~/ 1000,
        content: '',
        timestamp: published,
        title: title,
      );
    }

    test('only the first recent match per title is hidden', () {
      final cubit = ProfileVideosGridCubit(now: () => now);
      addTearDown(cubit.close);
      final videos = [
        video('1', age: 360),
        video('2'),
        video('3', age: 1),
        video('4', title: 'Another'),
      ];
      cubit.update(videos, const ['Draft', 'Draft', 'Another']);
      expect(cubit.state, [videos.first, videos[2]]);

      cubit.update(videos, const []);
      expect(cubit.state, same(videos));
    });

    group('hidden videos', () {
      VideoEvent post(String name, {required int age}) {
        final published = now.subtract(Duration(days: age));
        return VideoEvent(
          id: name,
          pubkey: 'a' * 64,
          createdAt: published.millisecondsSinceEpoch ~/ 1000,
          content: '',
          timestamp: published,
          addressableDTag: name,
        );
      }

      List<String> shown(
        List<VideoEvent> videos,
        List<VideoEvent> hidden, {
        List<VideoEvent> pinned = const [],
        bool hasMoreVideos = false,
      }) {
        final cubit = ProfileVideosGridCubit(now: () => now);
        addTearDown(cubit.close);
        cubit.update(
          videos,
          const [],
          hidden: hidden,
          pinnedCoordinates: [
            for (final video in pinned) video.divineAddress!,
          ],
          hasMoreVideos: hasMoreVideos,
        );
        return [for (final video in cubit.state) video.id];
      }

      test('stand by date among the public ones', () {
        expect(
          shown(
            [post('day2', age: 2), post('day4', age: 4)],
            [
              post('day5', age: 5),
              post('day1', age: 1),
              post('day3', age: 3),
            ],
          ),
          equals(['day1', 'day2', 'day3', 'day4', 'day5']),
        );
      });

      test('wait for their page while the feed goes on', () {
        final videos = [post('day2', age: 2)];
        final hidden = [post('day1', age: 1), post('day3', age: 3)];
        expect(
          shown(videos, hidden, hasMoreVideos: true),
          equals(['day1', 'day2']),
        );
        expect(shown(videos, hidden), equals(['day1', 'day2', 'day3']));
      });

      test('keep the place of their pin', () {
        final first = post('pin1', age: 30);
        final second = post('pin2', age: 20);
        final third = post('pin3', age: 10);
        expect(
          shown(
            [first, third, post('day1', age: 1)],
            [second],
            pinned: [first, second, third],
            hasMoreVideos: true,
          ),
          equals(['pin1', 'pin2', 'pin3', 'day1']),
        );
      });

      test('show once while the feed still holds them', () {
        expect(
          shown(
            [post('day1', age: 1), post('day2', age: 2)],
            [post('day2', age: 2)],
          ),
          equals(['day1', 'day2']),
        );
      });
    });

    test('replaces the projection when the feed changes and cancels expiry '
        'when closed', () {
      fakeAsync((async) {
        final cubit = ProfileVideosGridCubit(now: () => now.add(async.elapsed));
        final first = video('1', age: 359);
        cubit.update([first], const ['Draft']);
        expect(cubit.state, isEmpty);
        async.elapse(const Duration(seconds: 1));
        expect(cubit.state, [first]);

        final second = video('2');
        cubit.update([second, first], const ['Draft']);
        expect(cubit.state, [first]);
        expect(async.nonPeriodicTimerCount, 1);
        unawaited(cubit.close());
        async.flushMicrotasks();
        expect(async.nonPeriodicTimerCount, 0);
      });
    });
  });
}
