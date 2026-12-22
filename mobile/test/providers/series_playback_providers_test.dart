// ABOUTME: Tests where each episode of a series playing as one video plays
// ABOUTME: from: the feed's saved copy first, its URL otherwise.

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/providers/series_playback_providers.dart';
import 'package:openvine/services/openvine_media_cache.dart';

import '../test_data/video_test_data.dart';

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

void main() {
  group('continuousEpisodeClipProvider', () {
    late _MockMediaCacheManager cache;
    late ContinuousEpisodeClip clipFor;

    setUp(() {
      cache = _MockMediaCacheManager();
      when(() => cache.getCachedFileSync(any())).thenReturn(null);
      final container = ProviderContainer(
        overrides: [mediaCacheProvider.overrideWithValue(cache)],
      );
      addTearDown(container.dispose);
      clipFor = container.read(continuousEpisodeClipProvider);
    });

    test('plays an episode the feed saved from disk', () {
      when(
        () => cache.getCachedFileSync('part-1'),
      ).thenReturn(File('/cache/part-1.mp4'));

      final clip = clipFor(createTestVideoEvent(id: 'part-1'))!;

      expect(clip.uri, '/cache/part-1.mp4');
      expect(clip.trimToCommonTrackEnd, isTrue);
      expect(clip.end, AppConstants.maxFeedPlaybackDuration);
    });

    test('streams an episode that is not saved from its URL', () {
      final clip = clipFor(
        createTestVideoEvent(
          id: 'part-2',
          videoUrl: 'https://media.example.test/part-2.mp4',
        ),
      )!;

      expect(clip.uri, 'https://media.example.test/part-2.mp4');
      expect(clip.trimToCommonTrackEnd, isTrue);
      expect(clip.end, AppConstants.maxFeedPlaybackDuration);
    });

    test('has no clip for an episode without a video', () {
      expect(
        clipFor(createTestVideoEvent(id: 'part-3', videoUrl: null)),
        isNull,
      );
    });
  });
}
