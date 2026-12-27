// ABOUTME: Tests the series steps the publish flow is handed: creating a new
// ABOUTME: series, adding an episode, and reading the tags episodes start with.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/published_series_episode.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _ListsState extends CuratedListsState {
  _ListsState(this.currentService, {this.buildGate, this.buildError});

  final CuratedListService? currentService;
  final Completer<void>? buildGate;
  final Object? buildError;

  @override
  CuratedListService? get service => currentService;

  @override
  Future<List<CuratedList>> build() async {
    await buildGate?.future;
    if (buildError case final error?) throw error;
    return const [];
  }
}

void main() {
  final creator = testPubkeyFromSeed(1);
  final seriesId = '$creator:9c1d4e2a-series';
  final episode = '34236:$creator:episode-d-tag';

  late _MockCuratedListService service;

  setUp(() {
    service = _MockCuratedListService();
    when(
      () => service.appendToSeries(any(), any()),
    ).thenAnswer((_) async => const SeriesAppendFailed());
  });

  ProviderContainer containerWith(
    _ListsState lists, {
    bool seriesEnabled = true,
    bool seriesPlayerEnabled = true,
    bool episodeTagsEnabled = true,
  }) {
    final container = ProviderContainer(
      overrides: [
        curatedListsStateProvider.overrideWith(() => lists),
        isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags)
            .overrideWithValue(episodeTagsEnabled),
        isFeatureEnabledProvider(
          FeatureFlag.videoSeries,
        ).overrideWithValue(seriesEnabled),
        isFeatureEnabledProvider(
          FeatureFlag.seriesPlayer,
        ).overrideWithValue(seriesPlayerEnabled),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  group('while episode tags are off', () {
    test('series posting stays available', () {
      final container = containerWith(
        _ListsState(service),
        episodeTagsEnabled: false,
      );

      expect(container.read(seriesTagsForPostProvider), isNull);
      expect(container.read(createSeriesForPublishProvider), isNotNull);
    });
  });

  group('while series are off', () {
    test('reads no tags for a new episode', () {
      final container = containerWith(
        _ListsState(service),
        seriesEnabled: false,
      );

      expect(container.read(seriesTagsForPostProvider), isNull);
    });

    test('creates no series', () {
      final container = containerWith(
        _ListsState(service),
        seriesEnabled: false,
      );

      expect(container.read(createSeriesForPublishProvider), isNull);
    });

    test('adds no episode', () {
      final container = containerWith(
        _ListsState(service),
        seriesEnabled: false,
      );

      expect(container.read(appendSeriesEpisodeProvider), isNull);
    });
  });

  group('while series playback is off', () {
    test('creates no series, even with posting into series on', () {
      final container = containerWith(
        _ListsState(service),
        seriesPlayerEnabled: false,
      );

      expect(container.read(createSeriesForPublishProvider), isNull);
    });

    test('adds no episode, even with posting into series on', () {
      final container = containerWith(
        _ListsState(service),
        seriesPlayerEnabled: false,
      );

      expect(container.read(appendSeriesEpisodeProvider), isNull);
    });
  });

  group('canPostIntoSeriesProvider', () {
    for (final (videoSeries, seriesPlayer, expected) in [
      (true, true, true),
      (true, false, false),
      (false, true, false),
      (false, false, false),
    ]) {
      test(
        'is $expected with videoSeries $videoSeries and seriesPlayer '
        '$seriesPlayer',
        () {
          final container = containerWith(
            _ListsState(service),
            seriesEnabled: videoSeries,
            seriesPlayerEnabled: seriesPlayer,
          );

          expect(container.read(canPostIntoSeriesProvider), expected);
        },
      );
    }
  });

  group('appendSeriesEpisodeProvider', () {
    test('adds the episode through the signed-in list service', () async {
      final container = containerWith(_ListsState(service));

      await container.read(appendSeriesEpisodeProvider)!(seriesId, episode);

      verify(() => service.appendToSeries(seriesId, episode)).called(1);
    });

    test('waits for the lists to load before appending', () async {
      final gate = Completer<void>();
      final container = containerWith(_ListsState(service, buildGate: gate));

      final appending = container.read(appendSeriesEpisodeProvider)!(
        seriesId,
        episode,
      );
      await pumpEventQueue();

      verifyNever(() => service.appendToSeries(any(), any()));

      gate.complete();
      await appending;

      verify(() => service.appendToSeries(seriesId, episode)).called(1);
    });

    test('asks for a retry without a list service to append through', () async {
      final container = containerWith(_ListsState(null));

      expect(
        await container.read(appendSeriesEpisodeProvider)!(seriesId, episode),
        SeriesEpisodeOutcome.retryLater,
      );
    });

    group('reports', () {
      final series = CuratedList(
        id: 'series-d-tag',
        name: 'Kitchen',
        pubkey: creator,
        videoEventIds: [episode],
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

      for (final (result, outcome, label) in [
        (
          SeriesEpisodeAppended(series),
          SeriesEpisodeOutcome.settled,
          'an appended episode as settled',
        ),
        (
          SeriesEpisodeAppendedLocally(series),
          SeriesEpisodeOutcome.settled,
          'an episode saved for the next sync as settled',
        ),
        (
          SeriesEpisodeAlreadyInSeries(series),
          SeriesEpisodeOutcome.settled,
          'an episode the series holds as settled',
        ),
        (
          const SeriesAppendInvalidEpisode(),
          SeriesEpisodeOutcome.unavailable,
          'an invalid episode as unavailable',
        ),
        (
          const SeriesAppendSeriesUnavailable(),
          SeriesEpisodeOutcome.unavailable,
          'a series that is gone as unavailable',
        ),
        (
          const SeriesAppendSeriesUnavailable(mayStillArrive: true),
          SeriesEpisodeOutcome.retryLater,
          'a series not read from the relays yet as to retry',
        ),
        (
          const SeriesAppendUnauthenticated(),
          SeriesEpisodeOutcome.retryLater,
          'a signed-out append as to retry',
        ),
        (
          const SeriesAppendFailed(relayBlocked: true),
          SeriesEpisodeOutcome.unavailable,
          'a blocked revision as unavailable without a video retry',
        ),
        (
          const SeriesAppendFailed(),
          SeriesEpisodeOutcome.retryLater,
          'a failed append as to retry',
        ),
      ]) {
        test(label, () async {
          when(
            () => service.appendToSeries(any(), any()),
          ).thenAnswer((_) async => result);
          final container = containerWith(_ListsState(service));

          expect(
            await container.read(appendSeriesEpisodeProvider)!(
              seriesId,
              episode,
            ),
            outcome,
          );
        });
      }
    });

    group('logs an append the list service refused', () {
      late LogCaptureService logCapture;

      setUp(() async {
        logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
      });

      List<LogEntry> refusals() => logCapture
          .getRecentLogs()
          .where((entry) => entry.message.startsWith('Episode $episode'))
          .toList();

      for (final (refusal, label) in [
        (const SeriesAppendSeriesUnavailable(), 'series unavailable'),
        (const SeriesAppendInvalidEpisode(), 'invalid episode'),
        (const SeriesAppendUnauthenticated(), 'signed out'),
      ]) {
        test('when the result is $label', () async {
          when(
            () => service.appendToSeries(any(), any()),
          ).thenAnswer((_) async => refusal);
          final container = containerWith(_ListsState(service));

          await container.read(appendSeriesEpisodeProvider)!(seriesId, episode);

          final logged = refusals();
          expect(logged, hasLength(1));
          expect(logged.single.level, equals(LogLevel.warning));
          expect(
            logged.single.message,
            equals(
              'Episode $episode was not added to series $seriesId '
              '(${refusal.runtimeType})',
            ),
          );
        });
      }

      test('not when the episode was appended', () async {
        final series = CuratedList(
          id: 'series-d-tag',
          name: 'Kitchen',
          pubkey: creator,
          videoEventIds: [episode],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        );
        when(
          () => service.appendToSeries(any(), any()),
        ).thenAnswer((_) async => SeriesEpisodeAppended(series));
        final container = containerWith(_ListsState(service));

        await container.read(appendSeriesEpisodeProvider)!(seriesId, episode);

        expect(refusals(), isEmpty);
      });
    });
  });

  group('createSeriesForPublishProvider', () {
    const request = NewVideoSeries(
      name: 'Kitchen diaries',
      description: 'One recipe a week',
      tags: ['cooking', 'recipes'],
    );

    CuratedList createdSeries({String? pubkey}) => CuratedList(
      id: 'series-d-tag',
      name: request.name,
      description: request.description,
      pubkey: pubkey,
      videoEventIds: const [],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    void stubCreation(SeriesCreationResult result) {
      when(
        () => service.createSeries(
          any(),
          description: any(named: 'description'),
          tags: any(named: 'tags'),
          address: any(named: 'address'),
          freshAddress: any(named: 'freshAddress'),
        ),
      ).thenAnswer((_) async => result);
    }

    test('returns the created series by its full address', () async {
      stubCreation(SeriesCreated(createdSeries(pubkey: creator)));
      final container = containerWith(_ListsState(service));

      final created = await container.read(createSeriesForPublishProvider)!(
        request,
      );

      expect(
        created,
        equals(
          ExistingVideoSeries(
            '30005:$creator:series-d-tag',
            name: request.name,
          ),
        ),
      );
    });

    test('logs the address of the series it created', () async {
      final logCapture = LogCaptureService();
      await logCapture.clearAllLogs();
      addTearDown(logCapture.clearAllLogs);
      stubCreation(SeriesCreated(createdSeries(pubkey: creator)));
      final container = containerWith(_ListsState(service));

      await container.read(createSeriesForPublishProvider)!(request);

      expect(
        logCapture.getRecentLogs().map((entry) => entry.message),
        contains(
          'Created series 30005:$creator:series-d-tag for a new episode',
        ),
      );
    });

    test('creates the series with the name, description and tags', () async {
      stubCreation(SeriesCreated(createdSeries(pubkey: creator)));
      final container = containerWith(_ListsState(service));

      await container.read(createSeriesForPublishProvider)!(request);

      verify(
        () => service.createSeries(
          request.name,
          description: request.description,
          tags: request.tags,
        ),
      ).called(1);
    });

    test('only the first send skips reading the saved address', () async {
      stubCreation(SeriesCreated(createdSeries(pubkey: creator)));
      final container = containerWith(_ListsState(service));
      final create = container.read(createSeriesForPublishProvider)!;
      const request = NewVideoSeries(name: 'Kitchen diaries');
      final first = request.addressedAfter(null);

      await create(first);
      await create(request.addressedAfter(first));

      verifyInOrder([
        () => service.createSeries(
          request.name,
          address: first.address,
          freshAddress: true,
        ),
        () => service.createSeries(request.name, address: first.address),
      ]);
    });

    test('creates the series at the address the post saved', () async {
      const address = (listId: 'series-d-tag', createdAt: 1798156800);
      stubCreation(SeriesCreated(createdSeries(pubkey: creator)));
      final container = containerWith(_ListsState(service));

      await container.read(createSeriesForPublishProvider)!(
        const NewVideoSeries(name: 'Kitchen diaries', address: address),
      );

      verify(
        () => service.createSeries('Kitchen diaries', address: address),
      ).called(1);
    });

    for (final (refusal, label) in [
      (const SeriesCreationRejected(), 'no relay accepted it'),
      (const SeriesCreationFailed(), 'it could not be saved'),
      (const SeriesCreationUnauthenticated(), 'no account is signed in'),
    ]) {
      test('returns null when $label', () async {
        stubCreation(refusal);
        final container = containerWith(_ListsState(service));

        final created = await container.read(createSeriesForPublishProvider)!(
          request,
        );

        expect(created, isNull);
      });
    }

    test('returns null for a created series with no owner', () async {
      stubCreation(SeriesCreated(createdSeries()));
      final container = containerWith(_ListsState(service));

      final created = await container.read(createSeriesForPublishProvider)!(
        request,
      );

      expect(created, isNull);
    });

    test('returns null without a list service to create through', () async {
      final container = containerWith(_ListsState(null));

      final created = await container.read(createSeriesForPublishProvider)!(
        request,
      );

      expect(created, isNull);
    });

    test('returns null when the lists fail to load', () async {
      final container = containerWith(
        _ListsState(service, buildError: StateError('lists unavailable')),
      );

      final created = await container.read(createSeriesForPublishProvider)!(
        request,
      );

      expect(created, isNull);
      verifyNever(
        () => service.createSeries(
          any(),
          description: any(named: 'description'),
          tags: any(named: 'tags'),
        ),
      );
    });
  });
  group('seriesTagsForPostProvider', () {
    final picked = ExistingVideoSeries('30005:$creator:9c1d4e2a-series');

    test('reads the tags the series gives its episodes', () async {
      when(() => service.getListById(seriesId)).thenReturn(
        CuratedList(
          id: '9c1d4e2a-series',
          name: 'Kitchen diaries',
          pubkey: creator,
          videoEventIds: const [],
          tags: const ['cooking', 'recipes'],
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          preservedTags: const [
            ['series', 'true'],
          ],
        ),
      );
      final container = containerWith(_ListsState(service));

      final tags = await container.read(seriesTagsForPostProvider)!(picked);

      expect(tags, ['cooking', 'recipes']);
    });

    test('reads nothing for a series the lists do not hold', () async {
      when(() => service.getListById(seriesId)).thenReturn(null);
      final container = containerWith(_ListsState(service));

      final tags = await container.read(seriesTagsForPostProvider)!(picked);

      expect(tags, isEmpty);
    });

    test('reads nothing when the lists fail to load', () async {
      final container = containerWith(
        _ListsState(service, buildError: StateError('relay closed')),
      );

      final tags = await container.read(seriesTagsForPostProvider)!(picked);

      expect(tags, isEmpty);
    });
  });
}
