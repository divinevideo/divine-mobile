// ABOUTME: Tests the series part of a video publish: which series address is
// ABOUTME: signed into the video, and the append that follows its publish.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';

import '../../helpers/test_pubkeys.dart';

void main() {
  final creator = testPubkeyFromSeed(1);
  final series = '30005:$creator:9c1d4e2a-series';

  DivineVideoDraft draft([VideoSeriesSelection? selection]) =>
      DivineVideoDraft.create(
        clips: const [],
        title: 'Episode',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        seriesSelection: selection,
      );

  group(PublishedSeriesEpisode, () {
    group('coordinateFor', () {
      final episode = PublishedSeriesEpisode(
        append: (_, _) async => SeriesEpisodeOutcome.settled,
      );

      test('returns null for a video outside any series', () {
        expect(episode.coordinateFor(draft(), creator), isNull);
      });

      test('returns the address of a series the publisher owns', () {
        expect(
          episode.coordinateFor(draft(ExistingVideoSeries(series)), creator),
          series,
        );
      });

      test('throws for a series another account owns', () {
        expect(
          () => episode.coordinateFor(
            draft(ExistingVideoSeries(series)),
            testPubkeyFromSeed(2),
          ),
          throwsStateError,
        );
      });

      test('throws for a new series that was not created yet', () {
        expect(
          () => episode.coordinateFor(
            draft(const NewVideoSeries(name: 'Shower thoughts')),
            creator,
          ),
          throwsStateError,
        );
      });
    });

    group('append', () {
      late List<(String, String)> appended;
      late SeriesEpisodeOutcome outcome;
      late PublishedSeriesEpisode episode;

      setUp(() {
        appended = [];
        outcome = SeriesEpisodeOutcome.settled;
        episode = PublishedSeriesEpisode(
          append: (seriesId, coordinate) async {
            appended.add((seriesId, coordinate));
            return outcome;
          },
        );
      });

      test('appends the published event by its full address', () async {
        final event = Event(creator, 34236, [
          ['d', 'episode-d-tag'],
        ], 'Episode');

        final notAdded = await episode.append(
          draft(ExistingVideoSeries(series)),
          event,
          creator,
          'upload-video-id',
        );

        expect(appended, [
          ('$creator:9c1d4e2a-series', '34236:$creator:episode-d-tag'),
        ]);
        expect(notAdded, isNull);
      });

      for (final missed in [
        SeriesEpisodeOutcome.unavailable,
        SeriesEpisodeOutcome.retryLater,
      ]) {
        test('returns the address of an episode the series does not hold '
            '(${missed.name})', () async {
          outcome = missed;

          final notAdded = await episode.append(
            draft(ExistingVideoSeries(series)),
            null,
            creator,
            'upload-video-id',
          );

          expect(notAdded, '34236:$creator:upload-video-id');
        });
      }

      group('when the series is gone for good', () {
        PublishedSeriesEpisode signedIn(
          String pubkey,
          SeriesEpisodeOutcome outcome,
        ) => PublishedSeriesEpisode(
          append: (_, _) async => outcome,
          currentPubkey: () => pubkey,
        );

        test('returns null for the account that published the episode, '
            'so the next episodes go out', () async {
          final notAdded = await signedIn(
            creator,
            SeriesEpisodeOutcome.unavailable,
          ).append(draft(ExistingVideoSeries(series)), null, creator, 'vid');

          expect(notAdded, isNull);
        });

        test('returns the address after an account switch', () async {
          final notAdded =
              await signedIn(
                testPubkeyFromSeed(2),
                SeriesEpisodeOutcome.unavailable,
              ).append(
                draft(ExistingVideoSeries(series)),
                null,
                creator,
                'vid',
              );

          expect(notAdded, '34236:$creator:vid');
        });

        test(
          'returns the address for a series that may still take it',
          () async {
            final notAdded = await signedIn(
              creator,
              SeriesEpisodeOutcome.retryLater,
            ).append(draft(ExistingVideoSeries(series)), null, creator, 'vid');

            expect(notAdded, '34236:$creator:vid');
          },
        );
      });

      test('falls back to the upload when no event came back', () async {
        await episode.append(
          draft(ExistingVideoSeries(series)),
          null,
          creator,
          'upload-video-id',
        );

        expect(appended, [
          ('$creator:9c1d4e2a-series', '34236:$creator:upload-video-id'),
        ]);
      });

      test('appends nothing for a video with no address', () async {
        await episode.append(
          draft(ExistingVideoSeries(series)),
          null,
          creator,
          '',
        );

        expect(appended, isEmpty);
      });

      test('appends nothing for a video outside any series', () async {
        await episode.append(draft(), null, creator, 'upload-video-id');

        expect(appended, isEmpty);
      });

      test('swallows a failed append, since the video is out', () async {
        final failing = PublishedSeriesEpisode(
          append: (seriesId, coordinate) async => throw StateError('offline'),
        );

        final notAdded = await failing.append(
          draft(ExistingVideoSeries(series)),
          null,
          creator,
          'upload-video-id',
        );

        expect(notAdded, '34236:$creator:upload-video-id');
      });
    });

    group('addAgain', () {
      const published = '34236:abc:episode-d-tag';

      test('adds an episode published before to its series', () async {
        final appended = <(String, String)>[];
        final episode = PublishedSeriesEpisode(
          append: (seriesId, coordinate) async {
            appended.add((seriesId, coordinate));
            return SeriesEpisodeOutcome.settled;
          },
        );

        final added = await episode.addAgain(
          draft(ExistingVideoSeries(series)),
          published,
        );

        expect(added, isTrue);
        expect(appended, [('$creator:9c1d4e2a-series', published)]);
      });

      for (final missed in [
        SeriesEpisodeOutcome.unavailable,
        SeriesEpisodeOutcome.retryLater,
      ]) {
        test('reports an episode the series still does not hold '
            '(${missed.name})', () async {
          final episode = PublishedSeriesEpisode(
            append: (_, _) async => missed,
          );

          expect(
            await episode.addAgain(
              draft(ExistingVideoSeries(series)),
              published,
            ),
            isFalse,
          );
        });
      }

      test('reports nothing left to add once the series is gone for good, '
          'for the account that published the episode', () async {
        final episode = PublishedSeriesEpisode(
          append: (_, _) async => SeriesEpisodeOutcome.unavailable,
          currentPubkey: () => creator,
        );

        expect(
          await episode.addAgain(
            draft(ExistingVideoSeries(series)),
            '34236:$creator:episode-d-tag',
          ),
          isTrue,
        );
      });

      test('keeps reporting an episode by another account as not added, '
          'since only the account changed', () async {
        final episode = PublishedSeriesEpisode(
          append: (_, _) async => SeriesEpisodeOutcome.unavailable,
          currentPubkey: () => testPubkeyFromSeed(2),
        );

        expect(
          await episode.addAgain(
            draft(ExistingVideoSeries(series)),
            '34236:$creator:episode-d-tag',
          ),
          isFalse,
        );
      });

      test('reports a failed append without throwing', () async {
        final episode = PublishedSeriesEpisode(
          append: (_, _) async => throw StateError('offline'),
        );

        expect(
          await episode.addAgain(draft(ExistingVideoSeries(series)), published),
          isFalse,
        );
      });

      test('adds nothing while series are off', () async {
        const off = PublishedSeriesEpisode();

        expect(
          await off.addAgain(draft(ExistingVideoSeries(series)), published),
          isFalse,
        );
      });
    });

    group('appendScheduled', () {
      late List<(String, String)> appended;
      late PublishedSeriesEpisode episode;

      Event scheduledEvent(List<List<String>> extraTags) =>
          Event(creator, 34236, [
            ['d', 'episode-d-tag'],
            ...extraTags,
          ], 'Episode');

      setUp(() {
        appended = [];
        episode = PublishedSeriesEpisode(
          append: (seriesId, coordinate) async {
            appended.add((seriesId, coordinate));
            return SeriesEpisodeOutcome.settled;
          },
        );
      });

      test('appends the event to the series it was signed into', () async {
        final outcome = await episode.appendScheduled(
          scheduledEvent([
            ['a', '34236:$creator:inspiring-video'],
            ['a', series, '', 'series'],
          ]),
        );

        expect(outcome, SeriesEpisodeOutcome.settled);
        expect(appended, [
          ('$creator:9c1d4e2a-series', '34236:$creator:episode-d-tag'),
        ]);
      });

      test('settles an event outside any series without appending', () async {
        final outcome = await episode.appendScheduled(
          scheduledEvent([
            ['a', '34236:$creator:inspiring-video'],
          ]),
        );

        expect(outcome, SeriesEpisodeOutcome.settled);
        expect(appended, isEmpty);
      });

      test('settles a series another account owns without appending', () async {
        final outcome = await episode.appendScheduled(
          scheduledEvent([
            ['a', '30005:${testPubkeyFromSeed(2)}:theirs', '', 'series'],
          ]),
        );

        expect(outcome, SeriesEpisodeOutcome.settled);
        expect(appended, isEmpty);
      });

      test('passes on that the append is to be retried', () async {
        final refusing = PublishedSeriesEpisode(
          append: (_, _) async => SeriesEpisodeOutcome.retryLater,
        );

        expect(
          await refusing.appendScheduled(
            scheduledEvent([
              ['a', series, '', 'series'],
            ]),
          ),
          SeriesEpisodeOutcome.retryLater,
        );
      });

      test('asks for a retry when the append throws', () async {
        final failing = PublishedSeriesEpisode(
          append: (_, _) async => throw StateError('offline'),
        );

        expect(
          await failing.appendScheduled(
            scheduledEvent([
              ['a', series, '', 'series'],
            ]),
          ),
          SeriesEpisodeOutcome.retryLater,
        );
      });
    });

    group('while series are off', () {
      const off = PublishedSeriesEpisode();

      test('includes no video in a series', () {
        expect(off.includes(draft(ExistingVideoSeries(series))), isFalse);
      });

      test('signs no series, not even a new one never created', () {
        expect(
          off.coordinateFor(draft(ExistingVideoSeries(series)), creator),
          isNull,
        );
        expect(
          off.coordinateFor(
            draft(const NewVideoSeries(name: 'Shower thoughts')),
            creator,
          ),
          isNull,
        );
      });

      test('completes without an append to call', () async {
        await expectLater(
          off.append(
            draft(ExistingVideoSeries(series)),
            null,
            creator,
            'upload-video-id',
          ),
          completes,
        );
      });
    });

    group('includes', () {
      final episode = PublishedSeriesEpisode(
        append: (_, _) async => SeriesEpisodeOutcome.settled,
      );

      test('includes a video in a series', () {
        expect(episode.includes(draft(ExistingVideoSeries(series))), isTrue);
        expect(
          episode.includes(draft(const NewVideoSeries(name: 'Road trip'))),
          isTrue,
        );
      });

      test('does not include a video outside any series', () {
        expect(episode.includes(draft()), isFalse);
      });
    });
  });
}
