// ABOUTME: Tests for the /list/:pubkey/:listId deep-link resolver screen.
// ABOUTME: Verifies loading, resolved-list, and unavailable states.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/curated_list_feed_screen.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:openvine/widgets/list_video_player_mode.dart';

import '../helpers/finders.dart';
import '../helpers/go_router.dart';
import '../helpers/test_provider_overrides.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _TestCuratedListsState extends CuratedListsState {
  _TestCuratedListsState(this._mockService);

  final CuratedListService? _mockService;

  @override
  CuratedListService? get service => _mockService;

  @override
  Future<List<CuratedList>> build() async => [];
}

class _SettledVideoEventsByIds extends VideoEventsByIdsSettled {
  @override
  bool build(List<String> videoIds) => true;
}

const _authorPubkey =
    'a1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f0a1b2';

void main() {
  group(CuratedListByAuthorScreen, () {
    late _MockCuratedListService mockService;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      mockService = _MockCuratedListService();
      when(() => mockService.isOwnedList(any())).thenReturn(false);
      when(() => mockService.isSubscribedToList(any())).thenReturn(false);
    });

    Widget buildSubject({
      MockGoRouter? goRouter,
      CuratedList? discoveredList,
      int? initialListIndex,
      List<Override> extraOverrides = const [],
    }) {
      final screen = CuratedListByAuthorScreen(
        authorPubkey: _authorPubkey,
        listId: 'my-vines',
        discoveredList: discoveredList,
        initialListIndex: initialListIndex,
      );
      return ProviderScope(
        overrides: [
          ...getStandardTestOverrides(),
          curatedListsStateProvider.overrideWith(
            () => _TestCuratedListsState(mockService),
          ),
          ...extraOverrides,
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: goRouter == null
              ? screen
              : MockGoRouterProvider(goRouter: goRouter, child: screen),
        ),
      );
    }

    testWidgets('opens matching discovery data without a second relay read', (
      tester,
    ) async {
      final list = CuratedList(
        id: 'my-vines',
        name: 'Warm Vines',
        pubkey: _authorPubkey,
        // Relay discovery supplies the event ID used by reporting.
        nostrEventId: 'e' * 64,
        videoEventIds: const [],
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      await tester.pumpWidget(buildSubject(discoveredList: list));
      await tester.pumpAndSettle();
      final feed = tester.widget<CuratedListFeedScreen>(
        find.byType(CuratedListFeedScreen),
      );
      expect(feed.discoveredList, list);
      expect(feed.authorPubkey, _authorPubkey);
      verifyNever(
        () => mockService.fetchPublicList(
          authorPubkey: any(named: 'authorPubkey'),
          listId: any(named: 'listId'),
        ),
      );
    });

    for (final wrongAuthor in [true, false]) {
      testWidgets(
        'rejects discovery data with a different ${wrongAuthor ? 'author' : 'ID'}',
        (tester) async {
          when(
            () => mockService.fetchPublicList(
              authorPubkey: _authorPubkey,
              listId: 'my-vines',
            ),
          ).thenAnswer((_) async => null);
          final wrongList = CuratedList(
            id: wrongAuthor ? 'my-vines' : 'other-list',
            name: 'Wrong list',
            pubkey: wrongAuthor ? 'b' * 64 : _authorPubkey,
            videoEventIds: const [],
            createdAt: DateTime.utc(2026),
            updatedAt: DateTime.utc(2026),
          );
          await tester.pumpWidget(buildSubject(discoveredList: wrongList));
          await tester.pumpAndSettle();
          expect(find.text('Wrong list'), findsNothing);
          expect(find.byType(RouteErrorScreen), findsOneWidget);
          verify(
            () => mockService.fetchPublicList(
              authorPubkey: _authorPubkey,
              listId: 'my-vines',
            ),
          ).called(1);
        },
      );
    }

    group('requested position', () {
      final list = CuratedList(
        id: 'my-vines',
        name: 'My Vines',
        videoEventIds: const [],
        pubkey: _authorPubkey,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

      int? requestedPosition(WidgetTester tester) => tester
          .widget<CuratedListFeedScreen>(find.byType(CuratedListFeedScreen))
          .initialListIndex;

      testWidgets('reaches the list warmed from discovery', (tester) async {
        await tester.pumpWidget(
          buildSubject(discoveredList: list, initialListIndex: 2),
        );
        await tester.pumpAndSettle();

        expect(requestedPosition(tester), equals(2));
      });

      testWidgets('plays the episode selected in the navigation snapshot '
          'when the stored series order differs', (tester) async {
        VideoEvent part(int number) => VideoEvent(
          id: '$number' * 64,
          pubkey: _authorPubkey,
          createdAt: 1767225600,
          timestamp: DateTime.utc(2026),
          content: '',
          videoUrl: 'https://example.com/part-$number.mp4',
          addressableDTag: 'part-$number',
          eventKind: 34236,
        );

        final first = part(1);
        final second = part(2);
        final stored = list.copyWith(
          videoEventIds: [first.addressableId!, second.addressableId!],
          preservedTags: const [
            ['series', 'true'],
          ],
        );
        final opened = stored.copyWith(
          videoEventIds: stored.videoEventIds.reversed.toList(),
        );
        when(() => mockService.getListById(stored.id)).thenReturn(stored);
        when(
          () => mockService.getOrderedVideoIds(stored.id),
        ).thenReturn(stored.videoEventIds);
        await tester.pumpWidget(
          buildSubject(
            discoveredList: opened,
            initialListIndex: 0,
            extraOverrides: [
              curatedListVideoEventsProvider(stored.id).overrideWith(
                (_) => Stream.value([first, second]),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        final player = tester.widget<ListVideoPlayerMode>(
          find.byType(ListVideoPlayerMode),
        );
        expect(player.videos[player.activeIndex].id, second.id);
      });

      for (final openedIsNewer in [true, false]) {
        testWidgets(
          'plays the ${openedIsNewer ? 'opened' : 'stored'} episodes when the '
          'opened revision is ${openedIsNewer ? 'newer' : 'older'}',
          (tester) async {
            VideoEvent part(int number) => VideoEvent(
              id: '$number' * 64,
              pubkey: _authorPubkey,
              createdAt: 1767225600,
              timestamp: DateTime.utc(2026),
              content: '',
              videoUrl: 'https://example.com/part-$number.mp4',
              addressableDTag: 'part-$number',
              eventKind: 34236,
            );

            final [b, c, d] = [part(2), part(3), part(4)];
            CuratedList revision(List<VideoEvent> videos, {required int day}) =>
                list.copyWith(
                  nostrEventId: '$day' * 64,
                  updatedAt: DateTime.utc(2026, 1, day),
                  videoEventIds: [
                    for (final video in videos) video.addressableId!,
                  ],
                  preservedTags: const [
                    ['series', 'true'],
                  ],
                );
            final edited = revision([b, c], day: 2);
            // A queued edit is dated when it was made, after both revisions.
            final stored = edited.copyWith(
              updatedAt: DateTime.utc(2026, 1, 9),
              localEditDraft: CuratedListEditDraft(
                baseline: revision([part(1), b, c], day: 2),
                desired: edited,
              ),
            );
            final opened = revision([d, c, b], day: openedIsNewer ? 3 : 1);
            when(() => mockService.getListById(stored.id)).thenReturn(stored);
            when(
              () => mockService.getOrderedVideoIds(stored.id),
            ).thenReturn(stored.videoEventIds);
            await tester.pumpWidget(
              buildSubject(
                discoveredList: opened,
                initialListIndex: openedIsNewer ? 0 : 1,
                extraOverrides: [
                  curatedListVideoEventsProvider(
                    stored.id,
                  ).overrideWith((_) => Stream.value([b, c])),
                  videoEventsByIdsProvider.overrideWith(
                    (_, _) => Stream.value([d, c, b]),
                  ),
                ],
              ),
            );
            await tester.pump();
            await tester.pump();

            final player = tester.widget<ListVideoPlayerMode>(
              find.byType(ListVideoPlayerMode),
            );
            expect(
              player.videos.map((video) => video.id),
              equals(
                openedIsNewer ? [d.id, c.id, b.id] : [b.id, c.id],
              ),
            );
            expect(
              player.videos[player.activeIndex].id,
              equals(openedIsNewer ? d.id : c.id),
            );
          },
        );
      }

      for (final (:play, :opens) in [
        (play: 0, opens: null),
        (play: 1, opens: 'part-2'),
      ]) {
        testWidgets(
          'a link to position $play opens ${opens ?? 'the grid'} when the first '
          'episode was removed on this device',
          (tester) async {
            VideoEvent part(int number) => VideoEvent(
              id: '$number' * 64,
              pubkey: _authorPubkey,
              createdAt: 1767225600,
              timestamp: DateTime.utc(2026),
              content: '',
              videoUrl: 'https://example.com/part-$number.mp4',
              addressableDTag: 'part-$number',
              eventKind: 34236,
            );
            final published = list.copyWith(
              nostrEventId: '2' * 64,
              videoEventIds: [part(1).addressableId!, part(2).addressableId!],
              preservedTags: const [
                ['series', 'true'],
              ],
            );
            final edited = published.copyWith(
              updatedAt: DateTime.utc(2026, 1, 9),
              videoEventIds: [part(2).addressableId!],
            );
            final stored = edited.copyWith(
              localEditDraft: CuratedListEditDraft(
                baseline: published,
                desired: edited,
              ),
            );
            when(
              () => mockService.fetchPublicList(
                authorPubkey: _authorPubkey,
                listId: stored.id,
              ),
            ).thenAnswer((_) async => published);
            when(() => mockService.getListById(stored.id)).thenReturn(stored);
            when(
              () => mockService.getOrderedVideoIds(stored.id),
            ).thenReturn(stored.videoEventIds);
            await tester.pumpWidget(
              buildSubject(
                initialListIndex: play,
                extraOverrides: [
                  curatedListVideoEventsProvider(
                    stored.id,
                  ).overrideWith((_) => Stream.value([part(2)])),
                ],
              ),
            );
            await tester.pump();
            await tester.pump();
            await tester.pump();

            expect(find.byType(CuratedListFeedScreen), findsOneWidget);
            final players = tester.widgetList<ListVideoPlayerMode>(
              find.byType(ListVideoPlayerMode),
            );
            expect(
              [
                for (final player in players)
                  player.videos[player.activeIndex].addressableDTag,
              ],
              equals([?opens]),
            );
          },
        );
      }

      group('with a newer opened revision', () {
        VideoEvent part(int number) => VideoEvent(
          id: '$number' * 64,
          pubkey: _authorPubkey,
          createdAt: 1767225600,
          timestamp: DateTime.utc(2026),
          content: '',
          videoUrl: 'https://example.com/part-$number.mp4',
          addressableDTag: 'part-$number',
          eventKind: 34236,
        );
        final [a, b] = [part(1), part(2)];
        CuratedList revision(List<VideoEvent> videos, {required int day}) =>
            list.copyWith(
              nostrEventId: '$day' * 64,
              updatedAt: DateTime.utc(2026, 1, day),
              videoEventIds: [for (final video in videos) video.addressableId!],
              preservedTags: const [
                ['series', 'true'],
              ],
            );
        // Manage took the first episode out; another device published a newer
        // revision that still has it.
        final stored = revision([b], day: 2);
        final opened = revision([a, b], day: 3);

        Future<void> pumpOpened(
          WidgetTester tester, {
          required int play,
          required Stream<List<VideoEvent>> openedVideos,
          List<VideoEvent>? storedVideos,
          CuratedList? openedList,
          bool settled = false,
        }) async {
          final local = revision(storedVideos ?? [b], day: 2);
          when(() => mockService.getListById(stored.id)).thenReturn(local);
          when(
            () => mockService.getOrderedVideoIds(stored.id),
          ).thenReturn(local.videoEventIds);
          await tester.pumpWidget(
            buildSubject(
              discoveredList: openedList ?? opened,
              initialListIndex: play,
              extraOverrides: [
                curatedListVideoEventsProvider(
                  stored.id,
                ).overrideWith((_) => Stream.value(storedVideos ?? [b])),
                videoEventsByIdsProvider.overrideWith((_, _) => openedVideos),
                if (settled)
                  videoEventsByIdsSettledProvider.overrideWith2(
                    (_) => _SettledVideoEventsByIds(),
                  ),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        List<String> gridVideos(WidgetTester tester) => [
          for (final video
              in tester
                  .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
                  .videos)
            video.id,
        ];

        for (final play in [-1, 2]) {
          testWidgets('shows the stored grid for position $play, which it '
              'does not have', (tester) async {
            await pumpOpened(
              tester,
              play: play,
              openedVideos: Stream.value([a, b]),
            );

            expect(find.byType(ListVideoPlayerMode), findsNothing);
            expect(gridVideos(tester), equals([b.id]));
          });
        }

        testWidgets('does not play the stored video at a position the opened '
            'revision no longer has', (tester) async {
          await pumpOpened(
            tester,
            play: 1,
            storedVideos: [a, b],
            openedList: revision([a], day: 3),
            openedVideos: Stream.value([a]),
            settled: true,
          );

          expect(find.byType(ListVideoPlayerMode), findsNothing);
          expect(gridVideos(tester), equals([a.id, b.id]));
        });

        for (final play in [-1, 2]) {
          testWidgets('shows the stored grid once the store loads, after '
              'opening at position $play', (tester) async {
            when(() => mockService.getListById(stored.id)).thenReturn(null);
            await tester.pumpWidget(
              buildSubject(
                discoveredList: opened,
                initialListIndex: play,
                extraOverrides: [
                  curatedListVideoEventsProvider(
                    stored.id,
                  ).overrideWith((_) => Stream.value([b])),
                  videoEventsByIdsProvider.overrideWith(
                    (_, _) => Stream.value([a, b]),
                  ),
                ],
              ),
            );
            await tester.pump();
            await tester.pump();
            expect(gridVideos(tester), equals([a.id, b.id]));

            when(() => mockService.getListById(stored.id)).thenReturn(stored);
            when(
              () => mockService.getOrderedVideoIds(stored.id),
            ).thenReturn(stored.videoEventIds);
            ProviderScope.containerOf(
              tester.element(find.byType(CuratedListFeedScreen)),
            ).invalidate(curatedListsStateProvider);
            await tester.pump();
            await tester.pump();

            expect(find.byType(ListVideoPlayerMode), findsNothing);
            expect(gridVideos(tester), equals([b.id]));
          });
        }

        testWidgets('shows the stored grid until the requested video '
            'resolves', (tester) async {
          final openedVideos = StreamController<List<VideoEvent>>();
          addTearDown(openedVideos.close);
          await pumpOpened(
            tester,
            play: 0,
            openedVideos: openedVideos.stream,
          );
          openedVideos.add([b]);
          await tester.pump();
          await tester.pump();

          expect(find.byType(ListVideoPlayerMode), findsNothing);
          expect(gridVideos(tester), equals([b.id]));

          openedVideos.add([a, b]);
          await tester.pump();
          await tester.pump();

          final player = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(player.videos[player.activeIndex].id, equals(a.id));

          player.onExit();
          await tester.pump();
          await tester.pump();

          expect(gridVideos(tester), equals([b.id]));
        });

        testWidgets('counts a position in the stored order of a regular list, '
            'which shows its newest video first', (tester) async {
          final c = part(3);
          CuratedList regular(List<VideoEvent> videos, {required int day}) =>
              revision(videos, day: day).copyWith(preservedTags: const []);
          final newer = regular([a, b, c], day: 3);
          when(() => mockService.getListById(newer.id)).thenReturn(newer);
          when(
            () => mockService.getOrderedVideoIds(newer.id),
          ).thenReturn(newer.inPlayOrder(newer.videoEventIds));
          await tester.pumpWidget(
            buildSubject(
              discoveredList: regular([a, b], day: 2),
              initialListIndex: 2,
              extraOverrides: [
                curatedListVideoEventsProvider(
                  newer.id,
                ).overrideWith((_) => Stream.value([c, b, a])),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          final player = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(player.videos[player.activeIndex].id, equals(c.id));
        });

        testWidgets('waits for the opened revision instead of playing the '
            'stored neighbours', (tester) async {
          final openedVideos = StreamController<List<VideoEvent>>();
          addTearDown(openedVideos.close);
          await pumpOpened(
            tester,
            play: 1,
            openedVideos: openedVideos.stream,
          );
          expect(find.byType(ListVideoPlayerMode), findsNothing);

          openedVideos.add([a, b]);
          await tester.pump();
          await tester.pump();

          final player = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(
            player.videos.map((video) => video.id),
            equals([a.id, b.id]),
          );
          expect(player.videos[player.activeIndex].id, equals(b.id));
        });

        for (final settled in [false, true]) {
          testWidgets(
            '${settled ? 'plays the stored video' : 'stays on the grid'} when '
            'a read that ${settled ? 'is over' : 'goes on'} has not found the '
            'requested one',
            (tester) async {
              await pumpOpened(
                tester,
                play: 1,
                openedVideos: Stream.value([a]),
                settled: settled,
              );

              final players = tester.widgetList<ListVideoPlayerMode>(
                find.byType(ListVideoPlayerMode),
              );
              expect(
                [
                  for (final player in players)
                    player.videos[player.activeIndex].id,
                ],
                equals([if (settled) b.id]),
              );
            },
          );
        }

        testWidgets('plays the stored video at a position an older, shorter '
            'opened revision lacks', (tester) async {
          await pumpOpened(
            tester,
            play: 1,
            storedVideos: [a, b],
            openedList: revision([a], day: 1),
            openedVideos: Stream.value([a]),
          );

          final player = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(player.videos[player.activeIndex].id, equals(b.id));
        });

        testWidgets('plays the stored video when the opened revision cannot '
            'be loaded', (tester) async {
          await pumpOpened(
            tester,
            play: 1,
            openedVideos: Stream.error(Exception('offline')),
          );

          final player = tester.widget<ListVideoPlayerMode>(
            find.byType(ListVideoPlayerMode),
          );
          expect(player.videos.map((video) => video.id), equals([b.id]));
        });
      });

      testWidgets('opens playback when navigation changes the play position', (
        tester,
      ) async {
        final video = VideoEvent(
          id: 'c' * 64,
          pubkey: _authorPubkey,
          createdAt: 1767225600,
          timestamp: DateTime.utc(2026),
          content: '',
          videoUrl: 'https://example.com/clip.mp4',
        );
        final warmed = list.copyWith(videoEventIds: [video.id]);
        final overrides = [
          videoEventsByIdsProvider.overrideWith(
            (_, _) => Stream.value([video]),
          ),
        ];
        await tester.pumpWidget(
          buildSubject(discoveredList: warmed, extraOverrides: overrides),
        );
        await tester.pump();
        expect(find.byType(ListVideoPlayerMode), findsNothing);

        await tester.pumpWidget(
          buildSubject(
            discoveredList: warmed,
            initialListIndex: 0,
            extraOverrides: overrides,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(ListVideoPlayerMode), findsOneWidget);
      });

      testWidgets('opens the new entry when navigation keeps the position '
          'but the list at it changed', (tester) async {
        VideoEvent clip(String id) => VideoEvent(
          id: id * 64,
          pubkey: _authorPubkey,
          createdAt: 1767225600,
          timestamp: DateTime.utc(2026),
          content: '',
          videoUrl: 'https://example.com/$id.mp4',
        );
        final [first, second] = [clip('c'), clip('d')];
        final byId = {first.id: first, second.id: second};
        final overrides = [
          videoEventsByIdsProvider.overrideWith(
            (_, ids) => Stream.value([for (final id in ids) byId[id]!]),
          ),
        ];
        Future<void> navigate(List<VideoEvent> videos) async {
          await tester.pumpWidget(
            buildSubject(
              discoveredList: list.copyWith(
                videoEventIds: [for (final video in videos) video.id],
              ),
              initialListIndex: 0,
              extraOverrides: overrides,
            ),
          );
          await tester.pump();
          await tester.pump();
        }

        String? playing() {
          final players = find.byType(ListVideoPlayerMode);
          if (players.evaluate().isEmpty) return null;
          final player = tester.widget<ListVideoPlayerMode>(players);
          return player.videos[player.activeIndex].id;
        }

        await navigate([first, second]);
        expect(playing(), equals(first.id));
        tester
            .widget<ListVideoPlayerMode>(find.byType(ListVideoPlayerMode))
            .onExit();
        await tester.pump();
        expect(playing(), isNull);

        await navigate([second, first]);

        expect(playing(), equals(second.id));
      });

      testWidgets('reaches the list read from relays', (tester) async {
        when(
          () => mockService.fetchPublicList(
            authorPubkey: _authorPubkey,
            listId: 'my-vines',
          ),
        ).thenAnswer((_) async => list);

        await tester.pumpWidget(buildSubject(initialListIndex: 2));
        await tester.pumpAndSettle();

        expect(requestedPosition(tester), equals(2));
      });
    });

    testWidgets('renders $CuratedListFeedScreen when the list resolves', (
      tester,
    ) async {
      when(
        () => mockService.fetchPublicList(
          authorPubkey: _authorPubkey,
          listId: 'my-vines',
        ),
      ).thenAnswer(
        (_) async => CuratedList(
          id: 'my-vines',
          name: 'My Vines',
          videoEventIds: const [],
          pubkey: _authorPubkey,
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.byType(CuratedListFeedScreen), findsOneWidget);
      expect(find.text('My Vines'), findsOneWidget);
    });

    testWidgets('shows the unavailable state when no list is found', (
      tester,
    ) async {
      when(
        () => mockService.fetchPublicList(
          authorPubkey: _authorPubkey,
          listId: 'my-vines',
        ),
      ).thenAnswer((_) async => null);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.byType(RouteErrorScreen), findsOneWidget);
      expect(find.text(l10n.curatedListFailedToLoad), findsOneWidget);
    });

    testWidgets('shows the unavailable state when the fetch fails', (
      tester,
    ) async {
      when(
        () => mockService.fetchPublicList(
          authorPubkey: _authorPubkey,
          listId: 'my-vines',
        ),
      ).thenAnswer((_) async => throw Exception('relay unavailable'));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.byType(RouteErrorScreen), findsOneWidget);
      expect(find.text(l10n.curatedListFailedToLoad), findsOneWidget);
    });

    testWidgets(
      'unavailable-state back button falls back to the home feed when there '
      'is nothing to pop (cold-start deep link)',
      (tester) async {
        when(
          () => mockService.fetchPublicList(
            authorPubkey: _authorPubkey,
            listId: 'my-vines',
          ),
        ).thenAnswer((_) async => null);

        final goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(false);
        when(() => goRouter.go(any())).thenReturn(null);

        await tester.pumpWidget(buildSubject(goRouter: goRouter));
        await tester.pumpAndSettle();

        await tester.tap(findByTooltip('Back'));

        verify(() => goRouter.go(defaultSafePopFallback)).called(1);
        verifyNever(() => goRouter.pop<Object?>());
      },
    );

    testWidgets('shows a loading spinner while the list resolves', (
      tester,
    ) async {
      final completer = Completer<CuratedList?>();
      when(
        () => mockService.fetchPublicList(
          authorPubkey: _authorPubkey,
          listId: 'my-vines',
        ),
      ).thenAnswer((_) => completer.future);

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(null);
      await tester.pump();
      await tester.pump();

      expect(find.byType(RouteErrorScreen), findsOneWidget);
    });
  });
}
