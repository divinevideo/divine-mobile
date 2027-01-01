// ABOUTME: Tests for downloading the episodes of a series: their order, how
// ABOUTME: many load at a time, and that a failure stops the rest.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/video_file_fetcher.dart';

import '../helpers/test_pubkeys.dart';

class _MockVideoFileFetcher extends Mock implements VideoFileFetcher {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

void main() {
  group('downloadSeriesEpisodes', () {
    late _MockVideoFileFetcher videoFiles;

    /// The downloads under way, by episode, in the order they started.
    late Map<VideoEvent, Completer<File?>> running;

    final episodes = [
      for (var number = 1; number <= 5; number++)
        VideoEvent(
          id: '$number' * 64,
          pubkey: syntheticTestPubkey,
          createdAt: 1767225600,
          content: '',
          timestamp: DateTime(2026),
        ),
    ];

    File fileOf(VideoEvent episode) => File('/cache/${episode.id}.mp4');

    setUpAll(() => registerFallbackValue(_FakeVideoEvent()));

    setUp(() {
      videoFiles = _MockVideoFileFetcher();
      running = {};
      when(() => videoFiles.fetch(any())).thenAnswer((invocation) {
        final episode = invocation.positionalArguments.single as VideoEvent;
        return (running[episode] = Completer<File?>()).future;
      });
    });

    Future<List<File>> download({void Function(int count)? onDownloaded}) =>
        downloadSeriesEpisodes(
          episodes,
          videoFiles: videoFiles,
          onDownloaded: onDownloaded ?? (_) {},
          throwIfCancelled: () {},
        );

    test('loads three at a time and returns them in the order of the '
        'series', () async {
      final counts = <int>[];
      final files = download(onDownloaded: counts.add);
      await pumpEventQueue();
      expect(running.keys, episodes.take(3));

      // The last one started finishes first, and makes room for the next.
      running[episodes[2]]!.complete(fileOf(episodes[2]));
      await pumpEventQueue();
      expect(running.keys, episodes.take(4));

      for (final episode in episodes) {
        await pumpEventQueue();
        final pending = running[episode];
        if (pending?.isCompleted == false) pending?.complete(fileOf(episode));
      }

      expect(
        [for (final file in await files) file.path],
        [for (final episode in episodes) fileOf(episode).path],
      );
      expect(counts, [1, 2, 3, 4, 5]);
    });

    test('names the episode that failed and starts no further one', () async {
      final failure = expectLater(
        download(),
        throwsA(
          isA<SeriesEpisodeUnavailableException>().having(
            (error) => error.videoId,
            'videoId',
            episodes[1].id,
          ),
        ),
      );
      await pumpEventQueue();

      running[episodes[1]]!.complete(null);
      // The two others under way are left to finish.
      running[episodes[0]]!.complete(fileOf(episodes[0]));
      running[episodes[2]]!.complete(fileOf(episodes[2]));
      await failure;
      await pumpEventQueue();

      expect(running.keys, episodes.take(3));
    });
  });
}
