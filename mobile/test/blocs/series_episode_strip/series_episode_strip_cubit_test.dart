// ABOUTME: Tests for SeriesEpisodeStripCubit: episode slots in series order,
// ABOUTME: watched and playing episodes, and which episodes count as new.

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';

import '../../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(1);

/// The time the viewer last watched the series, in seconds.
const int _visit = 1778000000;

VideoEvent _episode(String dTag, {int? createdAt, int? publishedAt}) =>
    VideoEvent(
      id: '$dTag-event',
      pubkey: _author,
      createdAt: createdAt ?? _visit - 1000,
      content: '',
      timestamp: DateTime.utc(2026, 11, 26),
      videoUrl: 'https://example.com/$dTag.mp4',
      rawTags: {'d': dTag},
      publishedAt: publishedAt?.toString(),
    );

DateTime _at(int seconds) =>
    DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);

CuratedList _series(List<String> dTags) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: _author,
  videoEventIds: [for (final dTag in dTags) '34236:$_author:$dTag'],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

void main() {
  group(SeriesEpisodeStripCubit, () {
    late Map<String, DateTime> lastSeen;

    late CuratedList series;

    SeriesEpisodeStripCubit buildCubit(List<String> dTags) {
      series = _series(dTags);
      return SeriesEpisodeStripCubit(
        lastSeenAt: (videoId) => lastSeen[videoId],
      );
    }

    setUp(() => lastSeen = {});

    group('playerChanged', () {
      test('gives every episode its number and leaves a gap for one that '
          'has not loaded', () {
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3']);
        addTearDown(cubit.close);
        final first = _episode('ep-1');
        final third = _episode('ep-3');

        cubit.playerChanged(
          series: series,
          videos: [first, third],
          currentIndex: 0,
        );

        final slots = cubit.state.slots;
        expect([for (final slot in slots) slot.number], equals([1, 2, 3]));
        expect([for (final slot in slots) slot.video], [first, null, third]);
        expect([for (final slot in slots) slot.playerIndex], [0, null, 1]);
      });

      test('marks the episode playing and the ones watched', () {
        lastSeen = {'ep-1-event': _at(_visit)};
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3']);
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: [_episode('ep-1'), _episode('ep-2'), _episode('ep-3')],
          currentIndex: 1,
        );

        expect(
          [for (final slot in cubit.state.slots) slot.progress],
          equals([
            SeriesEpisodeProgress.watched,
            SeriesEpisodeProgress.playing,
            SeriesEpisodeProgress.unwatched,
          ]),
        );
        expect(cubit.state.currentSlotIndex, equals(1));
      });

      test('has no episode playing when the player is not on one', () {
        final cubit = buildCubit(['ep-1', 'ep-2']);
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: [_episode('ep-1')],
          currentIndex: 5,
        );

        expect(cubit.state.slots, hasLength(2));
        expect(cubit.state.currentSlotIndex, isNull);
      });

      test('marks unwatched episodes that came out after the last visit as '
          'new', () {
        lastSeen = {'ep-1-event': _at(_visit)};
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3', 'ep-4']);
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: [
            _episode('ep-1'),
            _episode('ep-2'),
            _episode('ep-3', createdAt: _visit + 10),
            _episode('ep-4', createdAt: _visit + 20),
          ],
          currentIndex: 3,
        );

        expect(
          [for (final slot in cubit.state.slots) slot.isNew],
          equals([false, false, true, false]),
          reason: 'episode 2 came out before the visit, episode 4 is playing',
        );
      });

      test('marks nothing new for a viewer who never watched the series', () {
        final cubit = buildCubit(['ep-1', 'ep-2']);
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: [
            _episode('ep-1'),
            _episode('ep-2', createdAt: _visit + 10),
          ],
          currentIndex: 0,
        );

        expect(cubit.state.slots, hasLength(2));
        expect(cubit.state.slots.any((slot) => slot.isNew), isFalse);
      });

      test('keeps an episode new after another one is watched now', () {
        lastSeen = {'ep-1-event': _at(_visit)};
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3']);
        addTearDown(cubit.close);
        final videos = [
          _episode('ep-1'),
          _episode('ep-2', createdAt: _visit + 10),
          _episode('ep-3', createdAt: _visit + 20),
        ];
        cubit.playerChanged(series: series, videos: videos, currentIndex: 1);
        expect(cubit.state.slots[2].isNew, isTrue);

        lastSeen['ep-2-event'] = _at(_visit + 100);
        cubit.playerChanged(series: series, videos: videos, currentIndex: 0);

        expect(cubit.state.slots[1].progress, SeriesEpisodeProgress.watched);
        expect(cubit.state.slots[2].isNew, isTrue);
      });

      test('dates an edited episode by when it first came out', () {
        lastSeen = {'ep-1-event': _at(_visit)};
        final cubit = buildCubit(['ep-1', 'ep-2']);
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: [
            _episode('ep-1'),
            _episode('ep-2', createdAt: _visit + 10, publishedAt: _visit - 10),
          ],
          currentIndex: 0,
        );

        expect(cubit.state.slots, hasLength(2));
        expect(cubit.state.slots[1].isNew, isFalse);
      });
    });
  });
}
