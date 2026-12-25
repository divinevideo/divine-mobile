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
