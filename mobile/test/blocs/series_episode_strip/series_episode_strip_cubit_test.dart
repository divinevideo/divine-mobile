// ABOUTME: Tests for SeriesEpisodeStripCubit: episode slots in series order,
// ABOUTME: watched and playing episodes, which count as new, and the start nudge.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_strip/series_episode_strip_cubit.dart';
import 'package:openvine/services/series_start_nudge_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

SeriesStartNudges nudgesOf(SeriesStartNudgeStore store) =>
    (wasShown: store.wasShown, markShown: store.markShown);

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

      test("numbers the episodes in the series order, not the player's", () {
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3']);
        addTearDown(cubit.close);
        final first = _episode('ep-1');
        final third = _episode('ep-3');

        cubit.playerChanged(
          series: series,
          videos: [third, first],
          currentIndex: 0,
        );

        final slots = cubit.state.slots;
        expect([for (final slot in slots) slot.video], [first, null, third]);
        expect([for (final slot in slots) slot.playerIndex], [1, null, 0]);
        expect(cubit.state.currentSlotIndex, equals(2));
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

      test('marks the episode just left as watched immediately before watch '
          'history flushes', () {
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3', 'ep-4']);
        addTearDown(cubit.close);
        final videos = [
          _episode('ep-1'),
          _episode('ep-2'),
          _episode('ep-3'),
          _episode('ep-4'),
        ];

        cubit.playerChanged(series: series, videos: videos, currentIndex: 0);
        expect(
          [for (final slot in cubit.state.slots) slot.progress],
          equals([
            SeriesEpisodeProgress.playing,
            SeriesEpisodeProgress.unwatched,
            SeriesEpisodeProgress.unwatched,
            SeriesEpisodeProgress.unwatched,
          ]),
        );

        // Skipping to episode 2 marks episode 1 watched immediately, even
        // though lastSeenAt has not been updated by the outgoing page yet.
        cubit.playerChanged(series: series, videos: videos, currentIndex: 1);
        expect(
          [for (final slot in cubit.state.slots) slot.progress],
          equals([
            SeriesEpisodeProgress.watched,
            SeriesEpisodeProgress.playing,
            SeriesEpisodeProgress.unwatched,
            SeriesEpisodeProgress.unwatched,
          ]),
        );

        // Skipping to episode 4 marks episode 2 watched without marking
        // skipped-over episode 3 watched.
        cubit.playerChanged(series: series, videos: videos, currentIndex: 3);
        expect(
          [for (final slot in cubit.state.slots) slot.progress],
          equals([
            SeriesEpisodeProgress.watched,
            SeriesEpisodeProgress.watched,
            SeriesEpisodeProgress.unwatched,
            SeriesEpisodeProgress.playing,
          ]),
        );
      });

      test('preserves watched episodes in the session when dismissing the '
          'start nudge', () {
        final cubit = buildCubit(['ep-1', 'ep-2', 'ep-3']);
        addTearDown(cubit.close);
        final videos = [_episode('ep-1'), _episode('ep-2'), _episode('ep-3')];

        cubit.playerChanged(series: series, videos: videos, currentIndex: 0);
        cubit.dismissStartNudge();
        cubit.playerChanged(series: series, videos: videos, currentIndex: 1);

        expect(cubit.state.slots[0].progress, SeriesEpisodeProgress.watched);
        expect(cubit.state.slots[1].progress, SeriesEpisodeProgress.playing);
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

    group('start nudge', () {
      late SharedPreferences preferences;
      late SeriesStartNudgeStore store;
      final dTags = ['ep-1', 'ep-2', 'ep-3'];
      final videos = [for (final dTag in dTags) _episode(dTag)];

      setUp(() async {
        SharedPreferences.setMockInitialValues({});
        preferences = await SharedPreferences.getInstance();
        store = SeriesStartNudgeStore(
          preferences,
          owner: testPubkeyFromSeed(2),
        );
      });

      SeriesEpisodeStripCubit buildNudgingCubit({
        SeriesStartNudges? startNudges,
      }) {
        series = _series(dTags);
        return SeriesEpisodeStripCubit(
          lastSeenAt: (videoId) => lastSeen[videoId],
          startNudges: startNudges ?? nudgesOf(store),
        );
      }

      test('offers the first episode to a viewer landing on a later one '
          'with nothing earlier watched, and remembers it', () async {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        await pumpEventQueue();

        expect(cubit.state.startNudgeEpisode, 3);
        expect(store.wasShown(series.authorScopedId), isTrue);
      });

      test('does not offer it on the first episode', () {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 0);
        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);

        expect(cubit.state.slots[2].progress, SeriesEpisodeProgress.playing);
        expect(cubit.state.startNudgeEpisode, isNull);
        expect(store.wasShown(series.authorScopedId), isFalse);
      });

      test('does not offer it when an earlier episode was watched', () {
        lastSeen = {'ep-2-event': _at(_visit)};
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);

        expect(cubit.state.slots[1].progress, SeriesEpisodeProgress.watched);
        expect(cubit.state.startNudgeEpisode, isNull);
      });

      group('whatever order the earlier episodes arrive in', () {
        test('waits for an earlier episode that has not loaded, then does '
            'not offer it when that one was watched', () async {
          lastSeen = {'ep-2-event': _at(_visit)};
          final cubit = buildNudgingCubit();
          addTearDown(cubit.close);

          cubit.playerChanged(
            series: series,
            videos: [videos[0], videos[2]],
            currentIndex: 1,
          );
          await pumpEventQueue();
          final partial = (
            cubit.state.startNudgeEpisode,
            store.wasShown(series.authorScopedId),
          );

          cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
          await pumpEventQueue();

          expect(cubit.state.slots[1].progress, SeriesEpisodeProgress.watched);
          expect(partial, equals((null, false)));
          expect(cubit.state.startNudgeEpisode, isNull);
          expect(store.wasShown(series.authorScopedId), isFalse);
        });

        test('decides the same when every episode arrives at once', () async {
          lastSeen = {'ep-2-event': _at(_visit)};
          final cubit = buildNudgingCubit();
          addTearDown(cubit.close);

          cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
          await pumpEventQueue();

          expect(cubit.state.slots[1].progress, SeriesEpisodeProgress.watched);
          expect(cubit.state.startNudgeEpisode, isNull);
          expect(store.wasShown(series.authorScopedId), isFalse);
        });

        test(
          'offers it once the last earlier episode arrives unwatched',
          () async {
            final cubit = buildNudgingCubit();
            addTearDown(cubit.close);

            cubit.playerChanged(
              series: series,
              videos: [videos[0], videos[2]],
              currentIndex: 1,
            );
            await pumpEventQueue();
            expect(cubit.state.startNudgeEpisode, isNull);
            expect(store.wasShown(series.authorScopedId), isFalse);

            cubit.playerChanged(
              series: series,
              videos: videos,
              currentIndex: 2,
            );
            await pumpEventQueue();

            expect(cubit.state.startNudgeEpisode, 3);
            expect(store.wasShown(series.authorScopedId), isTrue);
          },
        );
      });

      test('does not offer it again for a series that offered it', () async {
        await store.markShown(_series(dTags).authorScopedId);
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);

        expect(cubit.state.slots[2].progress, SeriesEpisodeProgress.playing);
        expect(cubit.state.startNudgeEpisode, isNull);
      });

      test('does not offer it when the first episode has not loaded', () {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(
          series: series,
          videos: videos.sublist(1),
          currentIndex: 1,
        );

        expect(cubit.state.slots[2].progress, SeriesEpisodeProgress.playing);
        expect(cubit.state.startNudgeEpisode, isNull);
      });

      test(
        'offers it once the first episode arrives while still on the landing '
        'episode',
        () async {
          final cubit = buildNudgingCubit();
          addTearDown(cubit.close);

          cubit.playerChanged(
            series: series,
            videos: videos.sublist(1),
            currentIndex: 1,
          );
          expect(cubit.state.startNudgeEpisode, isNull);

          cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
          await pumpEventQueue();

          expect(cubit.state.startNudgeEpisode, 3);
          expect(store.wasShown(series.authorScopedId), isTrue);
        },
      );

      test(
        'does not offer it if the viewer leaves the landing episode before '
        'episode 1 arrives',
        () async {
          final cubit = buildNudgingCubit();
          addTearDown(cubit.close);

          cubit.playerChanged(
            series: series,
            videos: videos.sublist(1),
            currentIndex: 1,
          );
          cubit.playerChanged(
            series: series,
            videos: videos.sublist(1),
            currentIndex: 0,
          );
          cubit.playerChanged(series: series, videos: videos, currentIndex: 1);
          await pumpEventQueue();

          expect(cubit.state.startNudgeEpisode, isNull);
          expect(store.wasShown(series.authorScopedId), isFalse);
        },
      );

      test('gives it up when dismissed before episode 1 arrives', () async {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);
        cubit.playerChanged(
          series: series,
          videos: videos.sublist(1),
          currentIndex: 1,
        );

        // The viewer opens the episodes sheet, which would cover the offer.
        cubit.dismissStartNudge();
        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        await pumpEventQueue();

        expect(cubit.state.slots.first.playerIndex, equals(0));
        expect(cubit.state.startNudgeEpisode, isNull);
        expect(store.wasShown(series.authorScopedId), isFalse);
      });

      test('does not offer it without a store to remember it in', () {
        series = _series(dTags);
        final cubit = SeriesEpisodeStripCubit(
          lastSeenAt: (videoId) => lastSeen[videoId],
        );
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);

        expect(cubit.state.slots[2].progress, SeriesEpisodeProgress.playing);
        expect(cubit.state.startNudgeEpisode, isNull);
      });

      test('takes it down when the viewer leaves the episode, and does not '
          'bring it back', () {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);
        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        expect(cubit.state.startNudgeEpisode, 3);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 1);
        expect(cubit.state.startNudgeEpisode, isNull);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        expect(cubit.state.startNudgeEpisode, isNull);
      });

      test('keeps it up while the same episode plays', () {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);

        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);

        expect(cubit.state.startNudgeEpisode, 3);
      });

      test('takes it down after its duration', () {
        fakeAsync((async) {
          final cubit = buildNudgingCubit();
          cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
          expect(cubit.state.startNudgeEpisode, 3);

          async.elapse(
            SeriesEpisodeStripCubit.defaultStartNudgeDuration -
                const Duration(milliseconds: 1),
          );
          expect(cubit.state.startNudgeEpisode, 3);

          async.elapse(const Duration(milliseconds: 1));
          expect(cubit.state.startNudgeEpisode, isNull);

          unawaited(cubit.close());
          async.flushMicrotasks();
        });
      });

      test('takes it down when dismissed', () {
        final cubit = buildNudgingCubit();
        addTearDown(cubit.close);
        cubit.playerChanged(series: series, videos: videos, currentIndex: 2);
        expect(cubit.state.startNudgeEpisode, 3);

        cubit.dismissStartNudge();

        expect(cubit.state.startNudgeEpisode, isNull);
        expect(cubit.state.slots, hasLength(3));
      });
    });
  });
}
