// ABOUTME: Exercises the two Library entry points for saving draft series.
// ABOUTME: Covers picking, cancellation, account changes and series gating.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/drafts_library/drafts_library_bloc.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/models/video_publish/video_publish_state.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/scheduled_posts_providers.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/widgets/library/drafts_tab.dart';
import 'package:openvine/widgets/library/series_tab.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _Lists extends Mock implements CuratedListService {}

class _Storage extends Mock implements DraftStorageService {}

class _LoadedLists extends CuratedListsState {
  _LoadedLists(this.service);
  @override
  final CuratedListService service;
  @override
  Future<List<CuratedList>> build() async => service.myLists;
}

class _Publisher extends VideoPublishNotifier {
  _Publisher([this.publishState = .idle]);
  final VideoPublishState publishState;
  @override
  VideoPublishProviderState build() =>
      VideoPublishProviderState(publishState: publishState);
}

void main() {
  final owner = testPubkeyFromSeed(1);
  final l10n = lookupAppLocalizations(const Locale('en'));
  final series = CuratedList(
    id: 'trip',
    name: 'Travel',
    pubkey: owner,
    videoEventIds: const [],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    playOrder: PlayOrder.manual,
    preservedTags: const [
      ['series', 'true'],
    ],
  );
  final choice = ExistingVideoSeries('30005:$owner:trip', name: 'Travel');

  DraftSummary draft(
    String name, {
    String? seriesName,
    bool hasPostTime = false,
  }) => DraftSummary(
    id: name,
    title: name,
    lastModified: DateTime(2026),
    publishStatus: PublishStatus.draft,
    clipCount: 1,
    seriesName: seriesName,
    hasPostTime: hasPostTime,
  );

  group('Library draft series', () {
    late _Storage storage;
    late _Lists lists;
    late String currentOwner;
    setUp(() {
      currentOwner = owner;
      lists = _Lists();
      when(() => lists.myLists).thenReturn([series]);
      when(() => lists.isCurrentSession).thenReturn(true);
      storage = _Storage();
      when(() => storage.ownerPubkey).thenReturn(owner);
      when(() => storage.getDraftSummaries()).thenAnswer(
        (_) async => [
          draft('First'),
          draft('Second'),
          draft('Assigned', seriesName: 'Home'),
        ],
      );
      when(() => storage.addToSeries(any(), choice))
          .thenAnswer((_) async => true);
    });

    Future<void> pumpLibrary(
      WidgetTester tester, {
      bool seriesTab = false,
      bool enabled = true,
      bool episodeTagsEnabled = false,
      VideoPublishState publishState = .idle,
    }) async {
      final auth = createMockAuthService();
      when(() => auth.currentPublicKeyHex).thenAnswer((_) => currentOwner);
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        testMaterialApp(
          mockAuthService: auth,
          additionalOverrides: [
            curatedListsStateProvider.overrideWith(() => _LoadedLists(lists)),
            myListsWithThumbnailsProvider.overrideWith(
              (_) async => const <CuratedList>[],
            ),
            canPostIntoSeriesProvider.overrideWithValue(enabled),
            isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags)
                .overrideWithValue(episodeTagsEnabled),
            draftStorageServiceProvider.overrideWithValue(storage),
            scheduledPostsRepositoryProvider.overrideWithValue(null),
            videoPublishProvider.overrideWith(() => _Publisher(publishState)),
          ],
          home: Scaffold(
            body: BlocProvider(
              create: (_) =>
                  DraftsLibraryBloc(draftStorageService: storage)
                    ..add(const DraftsLibraryLoadRequested()),
              child: seriesTab
                  ? const SeriesTab()
                  : const DraftsTab(
                      showRecordButton: false,
                      showScheduledSection: true,
                    ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('selects a series from draft actions without posting', (
      tester,
    ) async {
      await pumpLibrary(tester);
      expect(find.textContaining('Home · '), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionMoreOptions).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.videoSeriesPickerTitle));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Travel'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.listDone));
      await tester.pumpAndSettle();
      verify(() => storage.addToSeries({'First'}, choice)).called(1);
      expect(
        find.text(l10n.uploadFailureSheetSavedToDraftsSnackbar),
        findsOneWidget,
      );
    });

    for (final (hasPostTime, line) in [
      (
        false,
        '${l10n.videoSeriesPickerEpisodeCount(0)} · '
            '${l10n.videoSeriesPickerWouldBeEpisode('1')}',
      ),
      (true, l10n.videoSeriesPickerEpisodeCount(0)),
    ]) {
      testWidgets('offers a series ${hasPostTime ? 'without' : 'with'} the '
          'episode number to a draft ${hasPostTime ? 'with' : 'without'} a '
          'post time', (tester) async {
        when(() => storage.getDraftSummaries()).thenAnswer(
          (_) async => [draft('First', hasPostTime: hasPostTime)],
        );
        await pumpLibrary(tester);
        await tester.tap(find.bySemanticsLabel(l10n.videoActionMoreOptions));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoSeriesPickerTitle));
        await tester.pumpAndSettle();

        expect(find.text('Travel'), findsOneWidget);
        expect(find.text(line), findsOneWidget);
      });
    }

    testWidgets('hides add to series while posting episodes is off', (
      tester,
    ) async {
      await pumpLibrary(tester, enabled: false);
      await tester.tap(
        find.bySemanticsLabel(l10n.videoActionMoreOptions).first,
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.libraryDraftActionPost), findsOneWidget);
      expect(find.text(l10n.videoSeriesPickerTitle), findsNothing);
    });

    testWidgets(
      'keeps a draft selection when its series card leaves the viewport',
      (tester) async {
        when(() => lists.myLists).thenReturn([
          series,
          for (var i = 0; i < 30; i++)
            series.copyWith(
              id: 'loop-$i',
              name: 'Loop $i',
              updatedAt: DateTime(2025),
            ),
        ]);
        await pumpLibrary(tester, seriesTab: true);
        final trigger = find.text(l10n.librarySeriesAddDrafts).first;
        final row = tester.element(trigger);
        final position = Scrollable.of(row).position;
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        await tester.tap(find.text('First'));
        await tester.pumpAndSettle();
        position.jumpTo(position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(row.mounted, isFalse);
        await tester.tap(
          find.bySemanticsLabel(l10n.librarySeriesAddDrafts).last,
        );
        await tester.pumpAndSettle();
        verify(() => storage.addToSeries({'First'}, choice)).called(1);
      },
    );

    testWidgets('adds several eligible drafts from a series in one write', (
      tester,
    ) async {
      await pumpLibrary(tester, seriesTab: true);
      await tester.tap(find.text(l10n.librarySeriesAddDrafts));
      await tester.pumpAndSettle();
      expect(find.text('Assigned'), findsNothing);
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Second'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.librarySeriesAddDrafts).last);
      await tester.pumpAndSettle();
      verify(() => storage.addToSeries({'First', 'Second'}, choice)).called(1);
    });

    group("the series' episode tags", () {
      setUp(() {
        when(
          () => lists.myLists,
        ).thenReturn([
          series.copyWith(tags: const ['vanlife']),
        ]);
        when(
          () => storage.addToSeries(
            any(),
            choice,
            episodeTags: any(named: 'episodeTags'),
          ),
        ).thenAnswer((_) async => true);
      });

      testWidgets('go to a draft that picks the series', (tester) async {
        await pumpLibrary(tester, episodeTagsEnabled: true);
        await tester.tap(
          find.bySemanticsLabel(l10n.videoActionMoreOptions).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoSeriesPickerTitle));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Travel'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.listDone));
        await tester.pumpAndSettle();

        verify(
          () => storage.addToSeries(
            {'First'},
            choice,
            episodeTags: const ['vanlife'],
          ),
        ).called(1);
      });

      testWidgets('go to every draft added from the series', (tester) async {
        await pumpLibrary(tester, seriesTab: true, episodeTagsEnabled: true);
        await tester.tap(find.text(l10n.librarySeriesAddDrafts));
        await tester.pumpAndSettle();
        await tester.tap(find.text('First'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Second'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel(l10n.librarySeriesAddDrafts).last,
        );
        await tester.pumpAndSettle();

        verify(
          () => storage.addToSeries(
            {'First', 'Second'},
            choice,
            episodeTags: const ['vanlife'],
          ),
        ).called(1);
      });
    });

    testWidgets('cancelling a selection keeps drafts unchanged', (
      tester,
    ) async {
      await pumpLibrary(tester, seriesTab: true);
      await tester.tap(find.text(l10n.librarySeriesAddDrafts));
      await tester.pumpAndSettle();
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.commonClose));
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      verifyNever(() => storage.addToSeries(any(), choice));
    });

    testWidgets('explains when every draft already belongs to a series', (
      tester,
    ) async {
      when(() => storage.getDraftSummaries())
          .thenAnswer((_) async => [draft('Assigned', seriesName: 'Travel')]);
      await pumpLibrary(tester, seriesTab: true);
      await tester.tap(find.text(l10n.librarySeriesAddDrafts));
      await tester.pumpAndSettle();
      expect(find.text(l10n.libraryNoDraftsForSeries), findsOneWidget);
      expect(find.byType(DraftListTile), findsNothing);
    });

    // While a post is preparing, its publish copy is not saved yet, so the
    // copy would go out without a series picked for its source draft.
    testWidgets('saves no series choice while a post is preparing', (
      tester,
    ) async {
      await pumpLibrary(
        tester,
        seriesTab: true,
        publishState: VideoPublishState.preparing,
      );
      await tester.tap(find.text(l10n.librarySeriesAddDrafts));
      await tester.pumpAndSettle();
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(l10n.librarySeriesAddDrafts).last);
      await tester.pumpAndSettle();
      verifyNever(() => storage.addToSeries(any(), choice));
      expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
    });

    testWidgets('discards a selection when the account changes', (
      tester,
    ) async {
      await pumpLibrary(tester, seriesTab: true);
      await tester.tap(find.text(l10n.librarySeriesAddDrafts));
      await tester.pumpAndSettle();
      await tester.tap(find.text('First'));
      await tester.pumpAndSettle();
      currentOwner = testPubkeyFromSeed(2);
      await tester.tap(find.bySemanticsLabel(l10n.librarySeriesAddDrafts).last);
      await tester.pumpAndSettle();
      expect(find.text('First'), findsNothing);
      verifyNever(() => storage.addToSeries(any(), choice));
    });
  });
}
