// ABOUTME: Tests which series can play as one video: every episode can stream,
// ABOUTME: all share one shape, and none must be warned about first.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/utils/continuous_series_playback.dart';

import '../test_data/video_test_data.dart';

final List<VideoEvent> _episodes = [
  for (var part = 1; part <= 3; part++)
    createTestVideoEvent(
      id: 'part-$part',
      videoUrl: 'https://media.example.test/part-$part.mp4',
      dimensions: '720x1280',
    ),
];

void main() {
  group('canPlaySeriesContinuously', () {
    bool neverWarned(VideoEvent _) => false;

    test('plays episodes that can all stream and need no warning', () {
      expect(
        canPlaySeriesContinuously(_episodes, isWarned: neverWarned),
        isTrue,
      );
    });

    test('plays a series one episode at a time when one is warned', () {
      expect(
        canPlaySeriesContinuously(
          _episodes,
          isWarned: (episode) => episode.id == 'part-2',
        ),
        isFalse,
      );
    });

    test('plays a series one episode at a time when one has no video', () {
      expect(
        canPlaySeriesContinuously([
          ..._episodes,
          createTestVideoEvent(id: 'part-4', videoUrl: null),
        ], isWarned: neverWarned),
        isFalse,
      );
    });

    test('plays episodes of one shape at different sizes', () {
      expect(
        canPlaySeriesContinuously([
          ..._episodes,
          createTestVideoEvent(
            id: 'part-4',
            videoUrl: 'https://media.example.test/part-4.mp4',
            dimensions: '1080x1920',
          ),
        ], isWarned: neverWarned),
        isTrue,
      );
    });

    test('plays a series one episode at a time when its shapes differ', () {
      expect(
        canPlaySeriesContinuously([
          ..._episodes,
          createTestVideoEvent(
            id: 'part-4',
            videoUrl: 'https://media.example.test/part-4.mp4',
            dimensions: '480x480',
          ),
        ], isWarned: neverWarned),
        isFalse,
      );
    });

    test('plays a series one episode at a time when a shape is unknown', () {
      expect(
        canPlaySeriesContinuously([
          ..._episodes,
          createTestVideoEvent(
            id: 'part-4',
            videoUrl: 'https://media.example.test/part-4.mp4',
          ),
        ], isWarned: neverWarned),
        isFalse,
      );
    });

    test('has nothing to play for a series without episodes', () {
      expect(
        canPlaySeriesContinuously(const [], isWarned: neverWarned),
        isFalse,
      );
    });
  });
}
