// ABOUTME: Tests the cubit behind a new post's Series field: which of the
// ABOUTME: account's lists it offers, and the pick held on its sheet.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_series_picker/video_series_picker_cubit.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/curated_list_service.dart';

import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

void main() {
  final owner = testPubkeyFromSeed(1);
  final other = testPubkeyFromSeed(2);

  CuratedList list(
    String id, {
    String? pubkey,
    bool series = true,
    bool isPublic = true,
    List<String> videos = const [],
    DateTime? updatedAt,
  }) => CuratedList(
    id: id,
    name: 'List $id',
    videoEventIds: videos,
    createdAt: DateTime(2026),
    updatedAt: updatedAt ?? DateTime(2026),
    pubkey: pubkey ?? owner,
    isPublic: isPublic,
    preservedTags: [
      if (series) ['series', 'true'],
    ],
  );

  late _MockCuratedListService service;
  late List<CuratedList> lists;
  VoidCallback? listener;

  setUp(() {
    service = _MockCuratedListService();
    lists = [];
    listener = null;
    when(() => service.isCurrentSession).thenReturn(true);
    when(() => service.myLists).thenAnswer((_) => lists);
    when(() => service.addListener(any())).thenAnswer((invocation) {
      listener = invocation.positionalArguments.single as VoidCallback;
    });
    when(() => service.removeListener(any())).thenAnswer((_) {});
  });

  group(VideoSeriesPickerCubit, () {
    group('series', () {
      test("offers only the creator's own public series", () {
        lists = [
          list('mine'),
          list('plain', series: false),
          list('private', isPublic: false),
          list('theirs', pubkey: other),
        ];

        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);

        expect(cubit.state.status, VideoSeriesPickerStatus.ready);
        expect(cubit.state.series.map((list) => list.id), ['mine']);
      });

      test('lists the most recently changed series first', () {
        lists = [
          list('older', updatedAt: DateTime(2026, 1, 2)),
          list('newer', updatedAt: DateTime(2026, 3, 4)),
        ];

        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);

        expect(cubit.state.series.map((list) => list.id), ['newer', 'older']);
      });

      test('follows the lists when they change', () {
        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);
        expect(cubit.state.series, isEmpty);

        lists = [list('new')];
        listener!();

        expect(cubit.state.series.map((list) => list.id), ['new']);
      });

      test("offers nothing from an ended session's lists", () {
        lists = [list('mine')];
        when(() => service.isCurrentSession).thenReturn(false);

        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);

        expect(cubit.state.series, isEmpty);
      });

      test('offers nothing from lists that failed to load', () {
        lists = [list('mine')];
        when(
          () => service.initializationError,
        ).thenReturn(StateError('lists unreadable'));

        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);

        expect(cubit.state.series, isEmpty);
      });

      test('clears the series when the lists fail to load', () {
        lists = [list('mine')];
        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);
        expect(cubit.state.series.map((list) => list.id), ['mine']);

        when(
          () => service.initializationError,
        ).thenReturn(StateError('lists unreadable'));
        listener!();

        expect(cubit.state.series, isEmpty);
      });

      test('offers nothing without the account lists', () {
        final cubit = VideoSeriesPickerCubit(service: null, ownerPubkey: owner);
        addTearDown(cubit.close);

        expect(cubit.state.status, VideoSeriesPickerStatus.unavailable);
        expect(cubit.state.series, isEmpty);
      });

      test('stops following the lists once closed', () async {
        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );

        await cubit.close();

        verify(() => service.removeListener(listener!)).called(1);
      });
    });

    group('postAs', () {
      test('names the series and the episode the post becomes', () {
        lists = [
          list(
            'mine',
            videos: [
              '34236:$owner:ep-1',
              '34236:$owner:ep-2',
              // Not an episode: another creator's video.
              '34236:$other:theirs',
            ],
          ),
        ];
        final cubit = VideoSeriesPickerCubit(
          service: service,
          ownerPubkey: owner,
        );
        addTearDown(cubit.close);

        expect(
          cubit.state.postAs(ExistingVideoSeries('30005:$owner:mine')),
          (name: 'List mine', episode: 3),
        );
      });

      test('starts a new series at its first episode', () {
        const state = VideoSeriesPickerState(
          status: VideoSeriesPickerStatus.ready,
        );

        expect(
          state.postAs(const NewVideoSeries(name: 'Shower thoughts')),
          (name: 'Shower thoughts', episode: 1),
        );
      });

      test('falls back to the chosen name of a series not listed', () {
        const state = VideoSeriesPickerState(
          status: VideoSeriesPickerStatus.unavailable,
        );

        expect(
          state.postAs(
            ExistingVideoSeries('30005:$owner:gone', name: 'Road trip'),
          ),
          (name: 'Road trip', episode: 1),
        );
      });

      test('is null for no series', () {
        const state = VideoSeriesPickerState(
          status: VideoSeriesPickerStatus.ready,
        );

        expect(state.postAs(null), isNull);
      });
    });

    group('picks', () {
      blocTest<VideoSeriesPickerCubit, VideoSeriesPickerState>(
        'starts at the current series and changes the pick',
        build: () =>
            VideoSeriesPickerCubit(service: service, ownerPubkey: owner),
        act: (cubit) => cubit
          ..sheetOpened(ExistingVideoSeries('30005:$owner:mine'))
          ..picked(const NewVideoSeries(name: 'Shower thoughts'))
          ..picked(null),
        expect: () => [
          isA<VideoSeriesPickerState>().having(
            (state) => state.pick,
            'pick',
            ExistingVideoSeries('30005:$owner:mine'),
          ),
          isA<VideoSeriesPickerState>().having(
            (state) => state.pick,
            'pick',
            const NewVideoSeries(name: 'Shower thoughts'),
          ),
          isA<VideoSeriesPickerState>().having(
            (state) => state.pick,
            'pick',
            isNull,
          ),
        ],
      );
    });

    group('pages', () {
      final mine = ExistingVideoSeries('30005:$owner:mine');

      blocTest<VideoSeriesPickerCubit, VideoSeriesPickerState>(
        'turns to the New series form and back with the pick unchanged',
        build: () =>
            VideoSeriesPickerCubit(service: service, ownerPubkey: owner),
        act: (cubit) => cubit
          ..sheetOpened(mine)
          ..newSeriesOpened()
          ..newSeriesClosed(),
        expect: () => [
          isA<VideoSeriesPickerState>()
              .having(
                (state) => state.page,
                'page',
                VideoSeriesPickerPage.series,
              )
              .having((state) => state.pick, 'pick', mine),
          isA<VideoSeriesPickerState>()
              .having(
                (state) => state.page,
                'page',
                VideoSeriesPickerPage.newSeries,
              )
              .having((state) => state.pick, 'pick', mine),
          isA<VideoSeriesPickerState>()
              .having(
                (state) => state.page,
                'page',
                VideoSeriesPickerPage.series,
              )
              .having((state) => state.pick, 'pick', mine),
        ],
      );

      blocTest<VideoSeriesPickerCubit, VideoSeriesPickerState>(
        'opens the sheet on its list even if it was left on the form',
        build: () =>
            VideoSeriesPickerCubit(service: service, ownerPubkey: owner),
        seed: () => VideoSeriesPickerState(
          status: VideoSeriesPickerStatus.ready,
          pick: mine,
          page: VideoSeriesPickerPage.newSeries,
        ),
        act: (cubit) => cubit.sheetOpened(null),
        expect: () => [
          isA<VideoSeriesPickerState>()
              .having(
                (state) => state.page,
                'page',
                VideoSeriesPickerPage.series,
              )
              .having((state) => state.pick, 'pick', isNull),
        ],
      );
    });

    group('createForPublishedEpisode', () {
      test(
        'creates the series with the tags its episodes start with',
        () async {
          final created = list('road-trip');
          when(
            () => service.createSeries(
              'Road trip',
              description: any(named: 'description'),
              continuous: any(named: 'continuous'),
              tags: any(named: 'tags'),
            ),
          ).thenAnswer((_) async => SeriesCreated(created));
          final cubit = VideoSeriesPickerCubit(
            service: service,
            ownerPubkey: owner,
            publishedEpisode: '34236:$owner:episode',
          );
          addTearDown(cubit.close);

          final series = await cubit.createForPublishedEpisode(
            const NewVideoSeries(
              name: 'Road trip',
              tags: ['travel', 'vanlife'],
            ),
          );

          expect(series, created);
          verify(
            () => service.createSeries(
              'Road trip',
              description: any(named: 'description'),
              continuous: any(named: 'continuous'),
              tags: ['travel', 'vanlife'],
            ),
          ).called(1);
        },
      );
    });
  });
}
