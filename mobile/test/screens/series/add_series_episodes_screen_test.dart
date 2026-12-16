// ABOUTME: Widget tests for picking published videos to add to a series: the
// ABOUTME: episode numbers, the add button, moves, failures and leaving.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/series/add_series_episodes_screen.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/profile/profile_videos_load_failed.dart';

import '../../helpers/large_screen_layout.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockProfileFeedCubit extends MockBloc<ProfileFeedEvent, ProfileFeedState>
    implements ProfileFeedCubit {}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _MockTagPublisher extends Mock implements VideoSeriesTagPublisher {}

class _ListsState extends CuratedListsState {
  _ListsState(this._service, {this.loadError});

  final CuratedListService _service;
  final Object? Function()? loadError;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() async {
    if (loadError?.call() case final failure?) throw failure;
    return _service.lists;
  }
}

final String _owner = testPubkeyFromSeed(1);
final String _seriesId = '$_owner:road-trip';

VideoEvent _video(String dTag) => VideoEvent(
  id: 'id-$dTag',
  pubkey: _owner,
  eventKind: 34236,
  addressableDTag: dTag,
  title: 'Video $dTag',
  content: '',
  videoUrl: 'https://example.com/$dTag.mp4',
  createdAt: 1704067200,
  timestamp: DateTime.utc(2024),
);

CuratedList _series(String id, List<String> dTags, {bool isPublic = true}) =>
    CuratedList(
      id: id,
      name: id,
      pubkey: _owner,
      videoEventIds: [for (final dTag in dTags) '34236:$_owner:$dTag'],
      createdAt: DateTime.utc(2024),
      updatedAt: DateTime.utc(2024),
      isPublic: isPublic,
      preservedTags: const [
        ['series', 'true'],
      ],
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(_video('fallback'));
    registerFallbackValue(const ProfileFeedLoadMoreRequested());
  });

  late _MockProfileFeedCubit feed;
  late _MockCuratedListService service;
  late _MockTagPublisher publisher;
  late List<CuratedList> lists;

  setUp(() {
    feed = _MockProfileFeedCubit();
    service = _MockCuratedListService();
    publisher = _MockTagPublisher();
    lists = [
      _series('road-trip', ['one', 'two']),
    ];
    when(() => service.lists).thenAnswer((_) => lists);
    when(() => service.getListById(_seriesId)).thenAnswer((_) => lists.first);
    when(() => service.isOwnedList(_seriesId)).thenReturn(true);
    when(
      () => publisher.publish(any(), any(), allowMove: any(named: 'allowMove')),
    ).thenAnswer((_) async => true);
    when(
      () => service.refreshSeriesForEpisodes(_seriesId),
    ).thenAnswer((_) async => true);
    when(
      () => service.appendAllToSeries(any(), any()),
    ).thenAnswer((_) async => SeriesEpisodeAppended(lists.first));
    when(
      () => service.removeEpisodeFromSeries(any(), any()),
    ).thenAnswer((_) async => true);
  });

  void stubFeed(
    ProfileFeedState state, {
    Stream<ProfileFeedState> updates = const Stream.empty(),
  }) => whenListen(feed, updates, initialState: state);

  ProfileFeedState ready(List<String> dTags, {bool hasMore = false}) =>
      ProfileFeedState(
        status: ProfileFeedStatus.ready,
        videos: dTags.map(_video).toList(),
        hasMoreContent: hasMore,
      );

  /// Opens the picker over a page that records what it was popped with.
  Future<List<Object?>> pumpPicker(WidgetTester tester) async {
    setTestWindowSize(tester, 402, height: 874);
    final results = <Object?>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => TextButton(
            onPressed: () async =>
                results.add(await context.push<int>('/picker')),
            child: const Text('open'),
          ),
        ),
        GoRoute(
          path: '/picker',
          builder: (_, _) => MultiBlocProvider(
            providers: [
              BlocProvider<ProfileFeedCubit>.value(value: feed),
              BlocProvider(
                create: (_) => SeriesEpisodePickerCubit(
                  service: service,
                  tagPublisher: publisher,
                  seriesId: _seriesId,
                ),
              ),
            ],
            child: const AddSeriesEpisodesView(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testProviderScope(
        additionalOverrides: [
          subscribedListVideoCacheProvider.overrideWithValue(null),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return results;
  }

  Finder addButton(String label) => find.widgetWithText(DivineButton, label);

  group(AddSeriesEpisodesView, () {
    group('renders', () {
      testWidgets('only the videos the series does not hold, with nothing to '
          'confirm yet', (tester) async {
        stubFeed(ready(['one', 'three', 'four']));

        await pumpPicker(tester);

        expect(find.text('Video three'), findsOneWidget);
        expect(find.text('Video four'), findsOneWidget);
        expect(find.text('Video one'), findsNothing);
        expect(find.text(l10n.seriesAddEpisodesHint), findsOneWidget);
        expect(
          tester
              .widget<DivineButton>(addButton(l10n.seriesAddEpisodesAction))
              .onPressed,
          isNull,
        );
      });

      testWidgets('a message when every video is in the series', (
        tester,
      ) async {
        stubFeed(ready(['one', 'two']));

        await pumpPicker(tester);

        expect(find.text(l10n.seriesAddEpisodesEmpty), findsOneWidget);
      });

      testWidgets('loading, not the message, while more videos are coming', (
        tester,
      ) async {
        stubFeed(ready(['one', 'two'], hasMore: true));

        await pumpPicker(tester);

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.seriesAddEpisodesEmpty), findsNothing);
      });

      testWidgets('a retry when the videos cannot be read', (tester) async {
        stubFeed(const ProfileFeedState(status: ProfileFeedStatus.failure));

        await pumpPicker(tester);

        expect(find.byType(ProfileVideosLoadFailed), findsOneWidget);
      });
    });

    group('pagination', () {
      testWidgets('asks for the next page when the loaded one offers too few '
          'videos to scroll', (tester) async {
        stubFeed(
          const ProfileFeedState(),
          updates: Stream.value(ready(['one', 'two'], hasMore: true)),
        );

        await pumpPicker(tester);

        verify(
          () => feed.add(const ProfileFeedLoadMoreRequested()),
        ).called(1);
      });

      testWidgets(
        'offers a manual retry when a page fails with no candidates',
        (
          tester,
        ) async {
          stubFeed(
            const ProfileFeedState(),
            updates: Stream.value(
              ready(
                ['one'],
                hasMore: true,
              ).copyWith(hasLoadMoreError: true),
            ),
          );

          await pumpPicker(tester);

          verifyNever(() => feed.add(any()));
          expect(find.text(l10n.seriesAddEpisodesEmpty), findsNothing);

          await tester.tap(addButton(l10n.profileVideosLoadFailedRetry));
          await tester.pump();

          verify(
            () => feed.add(const ProfileFeedLoadMoreRequested()),
          ).called(1);
        },
      );
    });

    group('interactions', () {
      testWidgets('numbers the videos in the order they are tapped, adds them '
          'and reports how many', (tester) async {
        stubFeed(ready(['three', 'four']));
        final results = await pumpPicker(tester);

        await tester.tap(find.text('Video four'));
        await tester.pump();
        await tester.tap(find.text('Video three'));
        await tester.pump();

        expect(find.text(l10n.videoSeriesEpisodeBadge('3')), findsOneWidget);
        expect(find.text(l10n.videoSeriesEpisodeBadge('4')), findsOneWidget);

        await tester.tap(addButton(l10n.seriesAddEpisodesButton(2)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        verify(
          () => service.appendAllToSeries(_seriesId, [
            '34236:$_owner:four',
            '34236:$_owner:three',
          ]),
        ).called(1);
        expect(results, equals([2]));
      });

      testWidgets('uses a newer visible revision when publishing a pick', (
        tester,
      ) async {
        final initial = ready(['three']);
        final replacement = initial.videos.single.copyWith(
          id: 'newer-three',
          eventCreatedAt: 1704067260,
        );
        final updates = StreamController<ProfileFeedState>();
        addTearDown(updates.close);
        stubFeed(initial, updates: updates.stream);
        await pumpPicker(tester);
        await tester.tap(find.text('Video three'));
        await tester.pump();

        updates.add(initial.copyWith(videos: [replacement]));
        await tester.pump();
        await tester.tap(addButton(l10n.seriesAddEpisodesButton(1)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        verify(
          () => publisher.publish(
            replacement,
            '30005:$_seriesId',
            allowMove: any(named: 'allowMove'),
          ),
        ).called(1);
      });

      testWidgets('keeps what failed picked, says so, and still reports what '
          'was added on leaving', (tester) async {
        stubFeed(ready(['three', 'four']));
        when(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        ).thenAnswer(
          (call) async =>
              (call.positionalArguments.first as VideoEvent).id != 'id-four',
        );
        final results = await pumpPicker(tester);
        await tester.tap(find.text('Video four'));
        await tester.tap(find.text('Video three'));
        await tester.pump();

        await tester.tap(addButton(l10n.seriesAddEpisodesButton(2)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.text(l10n.seriesAddEpisodesFailure(1)), findsOneWidget);
        expect(addButton(l10n.seriesAddEpisodesButton(1)), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(results, equals([1]));
      });

      testWidgets('leaving without adding reports nothing', (tester) async {
        stubFeed(ready(['three']));
        final results = await pumpPicker(tester);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(results, equals([null]));
      });
    });

    group('a video of another series', () {
      setUp(() {
        lists = [
          ...lists,
          _series('old-show', ['three']),
        ];
        stubFeed(ready(['three']));
      });

      Future<void> confirmAdd(WidgetTester tester) async {
        await tester.tap(find.text('Video three'));
        await tester.pump();
        await tester.tap(addButton(l10n.seriesAddEpisodesButton(1)));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(l10n.seriesMoveEpisodesBody(1)), findsOneWidget);
      }

      testWidgets('moves only after the creator agrees', (tester) async {
        final results = await pumpPicker(tester);
        await confirmAdd(tester);
        verifyNever(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        );

        await tester.tap(addButton(l10n.seriesMoveEpisodesAction));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        verify(
          () => service.removeEpisodeFromSeries(
            '$_owner:old-show',
            '34236:$_owner:three',
          ),
        ).called(1);
        expect(results, equals([1]));
      });

      testWidgets('stays put when the creator cancels', (tester) async {
        final results = await pumpPicker(tester);
        await confirmAdd(tester);

        await tester.tap(addButton(l10n.commonCancel));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        verifyNever(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        );
        expect(addButton(l10n.seriesAddEpisodesButton(1)), findsOneWidget);
        expect(results, isEmpty);
      });
    });
  });

  group(AddSeriesEpisodesScreen, () {
    testWidgets('can retry a failed series list load', (tester) async {
      var loads = 0;
      lists = [_series('road-trip', [], isPublic: false)];
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            curatedListsStateProvider.overrideWith(() {
              return _ListsState(
                service,
                loadError: () =>
                    ++loads == 1 ? StateError('list store unavailable') : null,
              );
            }),
          ],
          home: AddSeriesEpisodesScreen(
            ownerPubkey: _owner,
            listId: 'road-trip',
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text(l10n.listErrorLoading), findsOneWidget);
      expect(find.byType(BrandedLoadingIndicator), findsNothing);
      final previousLoads = loads;
      await tester.tap(addButton(l10n.commonRetry));
      await tester.pump();
      await tester.pump();

      expect(loads, greaterThan(previousLoads));
      expect(find.text(l10n.routeInvalidListId), findsOneWidget);
    });

    testWidgets('refuses a list that is not a public series', (tester) async {
      lists = [_series('road-trip', [], isPublic: false)];

      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            curatedListsStateProvider.overrideWith(() => _ListsState(service)),
          ],
          home: AddSeriesEpisodesScreen(
            ownerPubkey: _owner,
            listId: 'road-trip',
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text(l10n.routeInvalidListId), findsOneWidget);
      expect(find.byType(AddSeriesEpisodesView), findsNothing);
    });
  });
}
