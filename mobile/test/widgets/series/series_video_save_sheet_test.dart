// ABOUTME: Widget tests for the sheets that save a series as one video: the
// ABOUTME: choice of watermark or editor, the progress, and how a save ends.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_video_save/series_video_save_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/series_video_save_provider.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_edit_service.dart';
import 'package:openvine/services/series_video_save_service.dart';
import 'package:openvine/widgets/series/series_video_edit_sheet.dart';
import 'package:openvine/widgets/series/series_video_save_sheet.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockSeriesVideoSaveCubit extends MockCubit<SeriesVideoSaveState>
    implements SeriesVideoSaveCubit {}

class _MockSeriesVideoSaveService extends Mock
    implements SeriesVideoSaveService {}

class _MockSeriesVideoEditService extends Mock
    implements SeriesVideoEditService {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(SeriesVideoSaveView, () {
    late _MockSeriesVideoSaveCubit cubit;

    setUp(() {
      cubit = _MockSeriesVideoSaveCubit();
      when(cubit.start).thenAnswer((_) async {});
    });

    Future<void> pumpView(
      WidgetTester tester,
      SeriesVideoSaveState state,
    ) async {
      whenListen(
        cubit,
        const Stream<SeriesVideoSaveState>.empty(),
        initialState: state,
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: BlocProvider<SeriesVideoSaveCubit>.value(
              value: cubit,
              child: const SeriesVideoSaveView(episodeCount: 4),
            ),
          ),
        ),
      );
    }

    double? shownProgress(WidgetTester tester) => tester
        .widget<DivineLinearProgressIndicator>(
          find.byType(DivineLinearProgressIndicator),
        )
        .value;

    bool canCancel(WidgetTester tester) =>
        tester
            .widget<DivineButton>(
              find.widgetWithText(DivineButton, l10n.commonCancel),
            )
            .onPressed !=
        null;

    group('renders', () {
      testWidgets('how many episodes are downloaded', (tester) async {
        await pumpView(tester, const SeriesVideoSaveState(downloadedCount: 1));

        expect(
          find.text(l10n.seriesSaveVideoDownloading('1', '4')),
          findsOneWidget,
        );
        expect(find.text(l10n.seriesSaveVideoKeepOpen), findsOneWidget);
        expect(shownProgress(tester), 0.25);
        expect(canCancel(tester), isTrue);
      });

      testWidgets('how far the episodes are joined', (tester) async {
        await pumpView(
          tester,
          const SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.joining,
            joinProgress: 0.6,
          ),
        );

        expect(find.text(l10n.seriesSaveVideoJoining), findsOneWidget);
        expect(shownProgress(tester), 0.6);
        expect(canCancel(tester), isTrue);
      });

      testWidgets('no way to cancel while the gallery takes the video', (
        tester,
      ) async {
        await pumpView(
          tester,
          const SeriesVideoSaveState(status: SeriesVideoSaveStatus.saving),
        );

        expect(
          find.text(l10n.saveOriginalSavingToCameraRoll),
          findsOneWidget,
        );
        expect(canCancel(tester), isFalse);
      });

      testWidgets('that the video is saved, and offers to share it', (
        tester,
      ) async {
        await pumpView(
          tester,
          const SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.saved,
            filePath: '/tmp/joined.mp4',
          ),
        );

        expect(find.text(l10n.saveOriginalSavedToCameraRoll), findsOneWidget);
        expect(find.text(l10n.saveOriginalShare), findsOneWidget);
        expect(find.text(l10n.saveOriginalDone), findsOneWidget);
      });

      testWidgets('where to allow access when the gallery refuses', (
        tester,
      ) async {
        await pumpView(
          tester,
          const SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.permissionDenied,
          ),
        );

        expect(find.text(l10n.saveOriginalPhotosAccessNeeded), findsOneWidget);
        expect(find.text(l10n.saveOriginalOpenSettings), findsOneWidget);
      });
    });

    group('interactions', () {
      for (final (status, message) in [
        (
          SeriesVideoSaveStatus.downloadFailed,
          l10n.seriesSaveVideoDownloadFailed,
        ),
        (SeriesVideoSaveStatus.failed, l10n.seriesSaveVideoFailed),
      ]) {
        testWidgets('Retry runs the save again after ${status.name}', (
          tester,
        ) async {
          await pumpView(tester, SeriesVideoSaveState(status: status));
          expect(find.text(message), findsOneWidget);

          await tester.tap(find.text(l10n.commonRetry));

          verify(cubit.start).called(1);
        });
      }
    });
  });

  group('showSeriesVideoSaveSheet', () {
    const listId = 'series-id';

    late _MockSeriesVideoSaveService service;
    late _MockSeriesVideoEditService editService;

    VideoEvent episode(int number) => VideoEvent(
      id: '$number' * 64,
      pubkey: syntheticTestPubkey,
      createdAt: 1767225600,
      content: '',
      timestamp: DateTime(2026),
      authorName: 'Creator',
    );

    final series = CuratedList(
      id: listId,
      name: 'Road trip',
      pubkey: syntheticTestPubkey,
      videoEventIds: [
        for (var part = 1; part <= 3; part++)
          '34236:$syntheticTestPubkey:part-$part',
      ],
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
      preservedTags: const [
        ['series', 'true'],
      ],
    );

    setUp(() {
      service = _MockSeriesVideoSaveService();
      editService = _MockSeriesVideoEditService();
      when(() => service.cancel(any())).thenAnswer((_) async {});
      when(
        () => service.saveToGallery(any()),
      ).thenAnswer((_) async => const GallerySaveSuccess());
    });

    When<Future<String>> whenJoining() => when(
      () => service.join(
        episodes: any(named: 'episodes'),
        taskId: any(named: 'taskId'),
        watermarkText: any(named: 'watermarkText'),
        onDownloaded: any(named: 'onDownloaded'),
        onJoined: any(named: 'onJoined'),
        isCancelled: any(named: 'isCancelled'),
      ),
    );

    Future<void> openSheet(
      WidgetTester tester, {
      required Stream<List<VideoEvent>> episodes,
    }) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            curatedListVideoEventsProvider(
              listId,
            ).overrideWith((ref) => episodes),
            seriesVideoSaveServiceProvider.overrideWithValue(service),
            seriesVideoEditServiceProvider.overrideWithValue(editService),
          ],
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: GestureDetector(
                onTap: () => unawaited(
                  showSeriesVideoSaveSheet(
                    context,
                    ref,
                    series: series,
                    listId: listId,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    final all = [for (var number = 1; number <= 3; number++) episode(number)];

    testWidgets('saves all episodes without a watermark', (tester) async {
      whenJoining().thenAnswer((_) async => '/tmp/joined.mp4');
      await openSheet(tester, episodes: Stream.value(all));
      expect(find.text(l10n.seriesSaveVideoBody), findsOneWidget);

      await tester.tap(find.text(l10n.shareSheetSaveToGallery));
      await tester.pumpAndSettle();

      expect(find.text(l10n.saveOriginalSavedToCameraRoll), findsOneWidget);
      verify(
        () => service.join(
          episodes: all,
          taskId: any(named: 'taskId'),
          onDownloaded: any(named: 'onDownloaded'),
          onJoined: any(named: 'onJoined'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).called(1);

      await tester.tap(find.text(l10n.saveOriginalDone));
      await tester.pumpAndSettle();

      expect(find.byType(SeriesVideoSaveView), findsNothing);
    });

    testWidgets("saves them with the creator's watermark", (tester) async {
      whenJoining().thenAnswer((_) async => '/tmp/joined.mp4');
      await openSheet(tester, episodes: Stream.value(all));

      await tester.tap(find.text(l10n.shareSheetSaveWithWatermark));
      await tester.pumpAndSettle();

      final watermarkText = verify(
        () => service.join(
          episodes: all,
          taskId: any(named: 'taskId'),
          watermarkText: captureAny(named: 'watermarkText'),
          onDownloaded: any(named: 'onDownloaded'),
          onJoined: any(named: 'onJoined'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).captured.single;
      expect(watermarkText, contains('Creator'));
    });

    testWidgets('prepares them for the editor under the name of the series, '
        'and Cancel stops that', (tester) async {
      final created = Completer<String>();
      when(
        () => editService.createDraft(
          episodes: any(named: 'episodes'),
          title: any(named: 'title'),
          watermarkText: any(named: 'watermarkText'),
          taskId: any(named: 'taskId'),
          onDownloaded: any(named: 'onDownloaded'),
          onPrepared: any(named: 'onPrepared'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).thenAnswer((_) => created.future);
      when(() => editService.cancel(any())).thenAnswer((_) async {});
      await openSheet(tester, episodes: Stream.value(all));

      await tester.tap(find.text(l10n.seriesEditVideoAction));
      await tester.pumpAndSettle();

      final watermarkText = verify(
        () => editService.createDraft(
          episodes: all,
          title: 'Road trip',
          watermarkText: captureAny(named: 'watermarkText'),
          taskId: any(named: 'taskId'),
          onDownloaded: any(named: 'onDownloaded'),
          onPrepared: any(named: 'onPrepared'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).captured.single;
      expect(watermarkText, contains('Creator'));
      expect(
        find.text(l10n.seriesSaveVideoDownloading('0', '3')),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();
      created.completeError(const SeriesVideoCancelledException());
      await tester.pump();

      expect(find.byType(SeriesVideoEditView), findsNothing);
      verify(() => editService.cancel(any())).called(1);
      verifyNever(() => editService.discardIfUntouched(any()));
    });

    testWidgets('says which episodes the video leaves out', (tester) async {
      await openSheet(tester, episodes: Stream.value(all.sublist(1)));

      expect(
        find.text(l10n.seriesSaveVideoMissingEpisodes('2', '3')),
        findsOneWidget,
      );
      expect(find.text(l10n.seriesSaveVideoBody), findsNothing);
    });

    testWidgets('offers nothing to save before the episodes are there', (
      tester,
    ) async {
      final episodes = StreamController<List<VideoEvent>>();
      addTearDown(episodes.close);
      await openSheet(tester, episodes: episodes.stream);

      expect(find.text(l10n.commonLoading), findsOneWidget);
      await tester.tap(find.text(l10n.shareSheetSaveToGallery));
      await tester.pumpAndSettle();

      expect(find.byType(SeriesVideoSaveView), findsNothing);
      expect(find.text(l10n.seriesSaveVideoAction), findsOneWidget);
    });

    testWidgets('a running save ignores a tap beside the sheet, and Cancel '
        'stops it', (tester) async {
      final join = Completer<String>();
      whenJoining().thenAnswer((_) => join.future);
      await openSheet(tester, episodes: Stream.value(all));
      await tester.tap(find.text(l10n.shareSheetSaveToGallery));
      await tester.pumpAndSettle();
      expect(find.byType(SeriesVideoSaveView), findsOneWidget);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.byType(SeriesVideoSaveView), findsOneWidget);
      verifyNever(() => service.cancel(any()));

      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();
      join.completeError(const SeriesVideoCancelledException());
      await tester.pump();

      expect(find.byType(SeriesVideoSaveView), findsNothing);
      verify(() => service.cancel(any())).called(1);
      verifyNever(() => service.saveToGallery(any()));
    });
  });
}
