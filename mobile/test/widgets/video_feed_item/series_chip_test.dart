// ABOUTME: Widget tests for SeriesChip: what it shows for an episode, when it
// ABOUTME: shows nothing, and that a tap opens the series at this episode.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/video_feed_item/series_chip.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockCuratedListService extends Mock implements CuratedListService {}

class _TestCuratedListsState extends CuratedListsState {
  _TestCuratedListsState(this.service, this.initialList);

  @override
  final CuratedListService service;
  final CuratedList initialList;

  @override
  Future<List<CuratedList>> build() async => [initialList];

  void updateList(CuratedList list) => state = AsyncData([list]);

  void removeList() => state = const AsyncData([]);
}

final String _author = testPubkeyFromSeed(1);
final String _seriesCoordinate = '30005:$_author:road-trip';

String _episode(String dTag) => '34236:$_author:$dTag';

final _series = CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: _author,
  videoEventIds: [_episode('day-1'), _episode('day-2'), _episode('day-3')],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  playOrder: PlayOrder.manual,
  preservedTags: const [
    ['series', 'true'],
  ],
);

VideoEvent _video({String? seriesCoordinate}) => VideoEvent(
  id: 'f' * 64,
  pubkey: _author,
  createdAt: 1757385263,
  content: 'Day two',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
  videoUrl: 'https://example.com/day-2.mp4',
  addressableDTag: 'day-2',
  seriesCoordinate: seriesCoordinate,
);

void main() {
  group(SeriesChip, () {
    late _MockCuratedListRepository repository;
    final l10n = lookupAppLocalizations(const Locale('en'));

    Uri? pushed;
    Object? pushedExtra;

    void answerSeries(CuratedList? series) {
      when(
        () => repository.fetchSeriesRevision(
          seriesCoordinate: any(named: 'seriesCoordinate'),
          episodeCoordinate: any(named: 'episodeCoordinate'),
        ),
      ).thenAnswer((_) async => series);
    }

    Future<void> pumpChip(
      WidgetTester tester,
      Widget chip, {
      _TestCuratedListsState? localLists,
      NostrSessionReadiness? session,
    }) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(body: Center(child: chip)),
          ),
          GoRoute(
            path: CuratedListByAuthorScreen.path,
            builder: (_, state) {
              pushed = state.uri;
              pushedExtra = state.extra;
              return const Scaffold(body: SizedBox.shrink());
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          nostrSession:
              session ??
              (localLists == null
                  ? const NostrSessionReadiness.signedOut()
                  : NostrSessionReadiness.identityKnown(pubkey: _author)),
          additionalOverrides: [
            curatedListRepositoryProvider.overrideWithValue(repository),
            if (localLists != null)
              curatedListsStateProvider.overrideWith(() => localLists),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();
    }

    setUp(() {
      repository = _MockCuratedListRepository();
      pushed = null;
      pushedExtra = null;
    });

    group('renders', () {
      for (final marked in [true, false]) {
        testWidgets('a queued removal keeps the chip hidden when the newer '
            'relay revision rules it out (series: $marked)', (tester) async {
          final service = _MockCuratedListService();
          when(() => service.isCurrentSession).thenReturn(true);
          when(() => service.isOwnedList(_series.authorScopedId))
              .thenReturn(true);
          final localLists = _TestCuratedListsState(service, _series);
          answerSeries(
            _series.copyWith(
              updatedAt: DateTime(2026, 1, 2),
              preservedTags: marked ? _series.preservedTags : const [],
              videoEventIds: marked
                  ? [_episode('day-1'), _episode('day-3')]
                  : _series.videoEventIds,
            ),
          );
          await pumpChip(
            tester,
            SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
            localLists: localLists,
          );
          await tester.pumpAndSettle();
          expect(find.text('Road trip'), findsNothing);

          final edited = _series.copyWith(
            updatedAt: DateTime(2026, 1, 3),
            videoEventIds: [_episode('day-2'), _episode('day-3')],
          );
          localLists.updateList(
            edited.copyWith(
              pendingRepublish: true,
              localEditDraft: CuratedListEditDraft(
                baseline: _series,
                desired: edited,
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Road trip'), findsNothing);
        });
      }

      testWidgets('keeps newer relay episodes and order through a queued '
          'removal', (tester) async {
        final service = _MockCuratedListService();
        when(() => service.isCurrentSession).thenReturn(true);
        when(() => service.isOwnedList(_series.authorScopedId))
            .thenReturn(true);
        final localLists = _TestCuratedListsState(service, _series);
        answerSeries(
          _series.copyWith(
            updatedAt: DateTime(2026, 1, 2),
            videoEventIds: [
              _episode('day-3'),
              _episode('day-2'),
              _episode('day-1'),
              _episode('day-4'),
            ],
          ),
        );
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
          localLists: localLists,
        );
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '4')),
          findsOneWidget,
        );

        final edited = _series.copyWith(
          updatedAt: DateTime(2026, 1, 3),
          videoEventIds: [_episode('day-2'), _episode('day-3')],
        );
        localLists.updateList(
          edited.copyWith(
            pendingRepublish: true,
            localEditDraft: CuratedListEditDraft(
              baseline: _series,
              desired: edited,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );
      });

      testWidgets("follows the owner's queued edit once the owner signs in "
          'while the chip is on screen', (tester) async {
        final service = _MockCuratedListService();
        when(() => service.isCurrentSession).thenReturn(true);
        when(() => service.isOwnedList(_series.authorScopedId))
            .thenReturn(true);
        final edited = _series.copyWith(
          updatedAt: DateTime(2026, 1, 2),
          videoEventIds: [_episode('day-2'), _episode('day-3')],
        );
        final localLists = _TestCuratedListsState(
          service,
          edited.copyWith(
            pendingRepublish: true,
            localEditDraft: CuratedListEditDraft(
              baseline: _series,
              desired: edited,
            ),
          ),
        );
        answerSeries(_series);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
          localLists: localLists,
          session: const NostrSessionReadiness.signedOut(),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );

        ProviderScope.containerOf(tester.element(find.byType(SeriesChip)))
            .read(nostrSessionProvider.notifier)
            .update(NostrSessionReadiness.identityKnown(pubkey: _author));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.videoSeriesChipEpisode('1', '2')),
          findsOneWidget,
        );
      });

      testWidgets(
        'updates an already mounted chip when Manage removes episodes',
        (
          tester,
        ) async {
          final service = _MockCuratedListService();
          when(() => service.isCurrentSession).thenReturn(true);
          when(() => service.isOwnedList(_series.authorScopedId))
              .thenReturn(true);
          final localLists = _TestCuratedListsState(service, _series);
          answerSeries(_series);
          await pumpChip(
            tester,
            SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
            localLists: localLists,
          );
          final container = ProviderScope.containerOf(
            tester.element(find.byType(SeriesChip)),
            listen: false,
          );
          final subscription = container.listen(
            curatedListsStateProvider,
            (_, _) {},
          );
          addTearDown(subscription.close);
          await container.read(curatedListsStateProvider.future);
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.videoSeriesChipEpisode('2', '3')),
            findsOneWidget,
          );

          localLists.updateList(
            _series.copyWith(
              updatedAt: DateTime(2026, 1, 2),
              videoEventIds: [_episode('day-2'), _episode('day-3')],
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.videoSeriesChipEpisode('1', '2')),
            findsOneWidget,
          );

          localLists.updateList(
            _series.copyWith(
              updatedAt: DateTime(2026, 1, 3),
              videoEventIds: [_episode('day-3')],
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Road trip'), findsNothing);
        },
      );

      testWidgets('keeps the newest relay revision through a local rollback', (
        tester,
      ) async {
        final service = _MockCuratedListService();
        when(() => service.isCurrentSession).thenReturn(true);
        when(() => service.isOwnedList(_series.authorScopedId))
            .thenReturn(true);
        final localLists = _TestCuratedListsState(service, _series);
        final earlier = _series.copyWith(
          updatedAt: DateTime(2026, 1, 2),
          videoEventIds: [_episode('day-1'), _episode('day-3')],
        );
        final newest = _series.copyWith(updatedAt: DateTime(2026, 1, 3));
        answerSeries(newest);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
          localLists: localLists,
        );
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );

        localLists.updateList(earlier);
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );

        localLists.updateList(
          earlier.copyWith(
            localEditDraft: CuratedListEditDraft(
              baseline: newest,
              desired: earlier,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Road trip'), findsNothing);

        localLists.updateList(earlier);
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );
      });

      testWidgets(
        'uses the queued removal when the relay still has the episode',
        (
          tester,
        ) async {
          final service = _MockCuratedListService();
          when(() => service.isCurrentSession).thenReturn(true);
          when(() => service.isOwnedList(_series.authorScopedId))
              .thenReturn(true);
          final updated = _series.copyWith(
            videoEventIds: [_episode('day-1'), _episode('day-3')],
          );
          final pending = updated.copyWith(
            localEditDraft: CuratedListEditDraft(
              baseline: _series,
              desired: updated,
            ),
          );
          answerSeries(_series);
          await pumpChip(
            tester,
            SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
            localLists: _TestCuratedListsState(service, pending),
          );
          await tester.pumpAndSettle();

          expect(find.text('Road trip'), findsNothing);
        },
      );

      for (final relayIsNewer in [false, true]) {
        testWidgets(
          'uses the latest dispatched revision (relay is newer: $relayIsNewer)',
          (tester) async {
            final service = _MockCuratedListService();
            when(() => service.isCurrentSession).thenReturn(true);
            when(() => service.isOwnedList(_series.authorScopedId))
                .thenReturn(true);
            final updated = _series.copyWith(
              updatedAt: DateTime(2026, 1, 2),
              videoEventIds: [_episode('day-1'), _episode('day-3')],
            );
            answerSeries(
              relayIsNewer
                  ? _series.copyWith(updatedAt: DateTime(2026, 1, 3))
                  : _series,
            );
            await pumpChip(
              tester,
              SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
              localLists: _TestCuratedListsState(service, updated),
            );
            await tester.pumpAndSettle();

            expect(
              find.text('Road trip'),
              relayIsNewer ? findsOneWidget : findsNothing,
            );
          },
        );
      }

      testWidgets(
        'keeps a surviving episode visible when an offline removal syncs',
        (
          tester,
        ) async {
          final service = _MockCuratedListService();
          when(() => service.isCurrentSession).thenReturn(true);
          when(() => service.isOwnedList(_series.authorScopedId))
              .thenReturn(true);
          final baseline = _series.copyWith(nostrEventId: 'a' * 64);
          final updated = baseline.copyWith(
            videoEventIds: [_episode('day-2'), _episode('day-3')],
          );
          final pending = updated.copyWith(
            pendingRepublish: true,
            localEditDraft: CuratedListEditDraft(
              baseline: baseline,
              desired: updated,
            ),
          );
          final localLists = _TestCuratedListsState(service, pending);
          answerSeries(null);
          await pumpChip(
            tester,
            SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
            localLists: localLists,
          );
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.videoSeriesChipEpisode('1', '2')),
            findsOneWidget,
          );

          localLists.updateList(updated.copyWith(nostrEventId: 'b' * 64));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.videoSeriesChipEpisode('1', '2')),
            findsOneWidget,
          );
        },
      );

      for (final addedElsewhere in [false, true]) {
        testWidgets(
          'keeps a surviving episode visible when the removal was already '
          'published elsewhere (with a new episode: $addedElsewhere)',
          (tester) async {
            final service = _MockCuratedListService();
            when(() => service.isCurrentSession).thenReturn(true);
            when(() => service.isOwnedList(_series.authorScopedId))
                .thenReturn(true);
            final baseline = _series.copyWith(nostrEventId: 'a' * 64);
            final updated = baseline.copyWith(
              videoEventIds: [_episode('day-2'), _episode('day-3')],
            );
            final localLists = _TestCuratedListsState(
              service,
              updated.copyWith(
                pendingRepublish: true,
                localEditDraft: CuratedListEditDraft(
                  baseline: baseline,
                  desired: updated,
                ),
              ),
            );
            final remote = updated.copyWith(
              nostrEventId: 'b' * 64,
              videoEventIds: [
                ...updated.videoEventIds,
                if (addedElsewhere) _episode('day-4'),
              ],
            );
            final place = find.text(
              l10n.videoSeriesChipEpisode('1', addedElsewhere ? '3' : '2'),
            );
            answerSeries(null);
            await pumpChip(
              tester,
              SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
              localLists: localLists,
            );
            await tester.pumpAndSettle();
            expect(
              find.text(l10n.videoSeriesChipEpisode('1', '2')),
              findsOneWidget,
            );

            // The sync first adopts the other device's revision, then sends
            // this device's edit on top of it.
            localLists.updateList(
              remote.copyWith(
                pendingRepublish: true,
                localEditDraft: CuratedListEditDraft(
                  baseline: remote,
                  desired: remote,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(place, findsOneWidget);

            localLists.updateList(remote.copyWith(nostrEventId: 'c' * 64));
            await tester.pumpAndSettle();
            expect(place, findsOneWidget);
          },
        );
      }

      for (final draftOnly in [false, true]) {
        testWidgets(
          'keeps a queued edit visible through a sync step marked only by '
          '${draftOnly ? 'its draft' : 'a pending republish'}',
          (tester) async {
            final service = _MockCuratedListService();
            when(() => service.isCurrentSession).thenReturn(true);
            when(() => service.isOwnedList(_series.authorScopedId))
                .thenReturn(true);
            final baseline = _series.copyWith(nostrEventId: 'a' * 64);
            final updated = baseline.copyWith(
              videoEventIds: [_episode('day-2'), _episode('day-3')],
            );
            final localLists = _TestCuratedListsState(
              service,
              updated.copyWith(
                pendingRepublish: true,
                localEditDraft: CuratedListEditDraft(
                  baseline: baseline,
                  desired: updated,
                ),
              ),
            );
            final remote = updated.copyWith(
              nostrEventId: 'b' * 64,
              videoEventIds: [...updated.videoEventIds, _episode('day-4')],
            );
            answerSeries(null);
            await pumpChip(
              tester,
              SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
              localLists: localLists,
            );
            await tester.pumpAndSettle();
            expect(
              find.text(l10n.videoSeriesChipEpisode('1', '2')),
              findsOneWidget,
            );

            localLists.updateList(
              draftOnly
                  ? remote.copyWith(
                      localEditDraft: CuratedListEditDraft(
                        baseline: remote,
                        desired: remote,
                      ),
                    )
                  : remote.copyWith(pendingRepublish: true),
            );
            await tester.pumpAndSettle();

            expect(
              find.text(l10n.videoSeriesChipEpisode('1', '3')),
              findsOneWidget,
            );
          },
        );
      }

      for (final deleted in [false, true]) {
        testWidgets(
          "keeps a removed episode's chip hidden when the series leaves this "
          'device (deleted by its owner: $deleted)',
          (tester) async {
            final service = _MockCuratedListService();
            when(() => service.isCurrentSession).thenReturn(true);
            when(() => service.isOwnedList(_series.authorScopedId))
                .thenReturn(true);
            when(() => service.wasListDeleted(_series.authorScopedId))
                .thenReturn(deleted);
            final localLists = _TestCuratedListsState(service, _series);
            answerSeries(_series);
            await pumpChip(
              tester,
              SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
              localLists: localLists,
            );
            await tester.pumpAndSettle();
            expect(find.text('Road trip'), findsOneWidget);
            localLists.updateList(
              _series.copyWith(
                updatedAt: DateTime(2026, 1, 2),
                videoEventIds: [_episode('day-1'), _episode('day-3')],
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Road trip'), findsNothing);

            localLists.removeList();
            await tester.pumpAndSettle();

            expect(find.text('Road trip'), findsNothing);
          },
        );
      }

      testWidgets('hides the chip of an episode once its owner deletes the '
          'series', (tester) async {
        final service = _MockCuratedListService();
        when(() => service.isCurrentSession).thenReturn(true);
        when(() => service.isOwnedList(_series.authorScopedId))
            .thenReturn(true);
        when(() => service.wasListDeleted(_series.authorScopedId))
            .thenReturn(true);
        final localLists = _TestCuratedListsState(service, _series);
        answerSeries(_series);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
          localLists: localLists,
        );
        await tester.pumpAndSettle();
        expect(find.text('Road trip'), findsOneWidget);

        localLists.removeList();
        await tester.pumpAndSettle();

        expect(find.text('Road trip'), findsNothing);
      });

      for (final relayIsNewer in [false, true]) {
        testWidgets(
          'uses a queued rename only over the revision it was made on '
          '(relay is newer: $relayIsNewer)',
          (tester) async {
            final service = _MockCuratedListService();
            when(() => service.isCurrentSession).thenReturn(true);
            when(() => service.isOwnedList(_series.authorScopedId))
                .thenReturn(true);
            final baseline = _series.copyWith(
              nostrEventId: 'a' * 64,
              updatedAt: DateTime(2026, 1, 2),
            );
            final renamed = baseline.copyWith(
              name: 'Coast days',
              updatedAt: DateTime(2026, 1, 4),
            );
            answerSeries(
              relayIsNewer
                  ? baseline.copyWith(
                      nostrEventId: 'b' * 64,
                      updatedAt: DateTime(2026, 1, 3),
                      videoEventIds: [_episode('day-2'), _episode('day-3')],
                    )
                  : baseline,
            );
            await pumpChip(
              tester,
              SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
              localLists: _TestCuratedListsState(
                service,
                renamed.copyWith(
                  localEditDraft: CuratedListEditDraft(
                    baseline: baseline,
                    desired: renamed,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();

            expect(
              find.text(relayIsNewer ? 'Road trip' : 'Coast days'),
              findsOneWidget,
            );
            expect(
              find.text(
                relayIsNewer
                    ? l10n.videoSeriesChipEpisode('1', '2')
                    : l10n.videoSeriesChipEpisode('2', '3'),
              ),
              findsOneWidget,
            );
          },
        );
      }

      testWidgets('hides the chip when a queued removal is discarded while the '
          'relays cannot be read', (tester) async {
        final service = _MockCuratedListService();
        when(() => service.isCurrentSession).thenReturn(true);
        when(() => service.isOwnedList(_series.authorScopedId))
            .thenReturn(true);
        final baseline = _series.copyWith(nostrEventId: 'a' * 64);
        final updated = baseline.copyWith(
          videoEventIds: [_episode('day-2'), _episode('day-3')],
        );
        final localLists = _TestCuratedListsState(
          service,
          updated.copyWith(
            localEditDraft: CuratedListEditDraft(
              baseline: baseline,
              desired: updated,
            ),
          ),
        );
        answerSeries(null);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
          localLists: localLists,
        );
        await tester.pumpAndSettle();
        expect(find.text('Road trip'), findsOneWidget);

        localLists.updateList(baseline);
        await tester.pumpAndSettle();

        expect(find.text('Road trip'), findsNothing);
      });

      testWidgets('the series name and the episode for an episode', (
        tester,
      ) async {
        answerSeries(_series);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
        );

        expect(find.text('Road trip'), findsOneWidget);
        expect(
          find.text(l10n.videoSeriesChipEpisode('2', '3')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            l10n.videoSeriesChipSemanticLabel('Road trip', '2', '3'),
          ),
          findsOneWidget,
        );
        verify(
          () => repository.fetchSeriesRevision(
            seriesCoordinate: _seriesCoordinate,
            episodeCoordinate: _episode('day-2'),
          ),
        ).called(1);
      });

      testWidgets('its glyphs from the cached icon raster, unshadowed', (
        tester,
      ) async {
        answerSeries(_series);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
        );

        // Over playing video, a live tinted SVG costs a saveLayer per frame.
        final glyphs = tester
            .widgetList<ShadowedDivineIcon>(find.byType(ShadowedDivineIcon))
            .toList();
        expect(
          glyphs.map((glyph) => glyph.icon),
          containsAll([DivineIconName.listNumbers, DivineIconName.caretRight]),
        );
        expect(glyphs.every((glyph) => glyph.shadows.isEmpty), isTrue);
      });

      testWidgets('nothing for a video that names no series', (tester) async {
        answerSeries(_series);
        await pumpChip(tester, SeriesChip(video: _video()));

        expect(find.byType(SeriesChipView), findsNothing);
        verifyNever(
          () => repository.fetchSeriesRevision(
            seriesCoordinate: any(named: 'seriesCoordinate'),
            episodeCoordinate: any(named: 'episodeCoordinate'),
          ),
        );
      });

      testWidgets('nothing when the series does not hold the video', (
        tester,
      ) async {
        answerSeries(null);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
        );

        expect(find.byType(SeriesChipView), findsOneWidget);
        expect(find.text('Road trip'), findsNothing);
      });

      testWidgets('nothing inside the player of its own series', (
        tester,
      ) async {
        answerSeries(_series);
        await pumpChip(
          tester,
          PlayingListScope(
            authorPubkey: _author,
            listId: 'road-trip',
            child: SeriesChip(
              video: _video(seriesCoordinate: _seriesCoordinate),
            ),
          ),
        );

        expect(find.byType(SeriesChipView), findsNothing);
        verifyNever(
          () => repository.fetchSeriesRevision(
            seriesCoordinate: any(named: 'seriesCoordinate'),
            episodeCoordinate: any(named: 'episodeCoordinate'),
          ),
        );
      });

      testWidgets('the chip inside the player of another list', (tester) async {
        answerSeries(_series);
        await pumpChip(
          tester,
          PlayingListScope(
            authorPubkey: _author,
            listId: 'favorites',
            child: SeriesChip(
              video: _video(seriesCoordinate: _seriesCoordinate),
            ),
          ),
        );

        expect(find.text('Road trip'), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('a tap opens the series at this episode', (tester) async {
        answerSeries(_series);
        await pumpChip(
          tester,
          SeriesChip(video: _video(seriesCoordinate: _seriesCoordinate)),
        );

        await tester.tap(find.text('Road trip'));
        await tester.pumpAndSettle();

        expect(pushed?.path, equals('/list/$_author/road-trip'));
        expect(pushed?.queryParameters['play'], equals('1'));
        expect(
          pushedExtra,
          isA<CuratedListRouteExtra>().having(
            (extra) => extra.list,
            'list',
            equals(_series),
          ),
        );
      });
    });
  });
}
