// ABOUTME: Widget tests for the share-to-Instagram-Stories progress sheet.
// ABOUTME: Covers each stage's copy, when it closes, and what dismissing it cancels.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/instagram_story_share/instagram_story_share_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/instagram_story_share_providers.dart';
import 'package:openvine/providers/watermark_download_provider.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:openvine/widgets/instagram_story_share_sheet.dart';
import 'package:riverpod/misc.dart' show Override;

import '../helpers/test_provider_overrides.dart';

class _MockInstagramStoryShareCubit extends MockCubit<InstagramStoryShareState>
    implements InstagramStoryShareCubit {}

class _MockWatermarkDownloadService extends Mock
    implements WatermarkDownloadService {}

class _MockInstagramStoryShareService extends Mock
    implements InstagramStoryShareService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

/// Pumps a root page with [page] pushed over it.
///
/// The sheet under test then sits two routes up, so a pop that takes the
/// wrong route removes [page], which the test can see.
Future<void> _pumpPageAboveRoot(
  WidgetTester tester, {
  required Widget page,
  List<Override>? overrides,
}) async {
  await tester.pumpWidget(
    testMaterialApp(
      home: const Scaffold(body: Text('root')),
      additionalOverrides: overrides,
    ),
  );
  Navigator.of(
    tester.element(find.text('root')),
  ).push(MaterialPageRoute<void>(builder: (_) => page));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(InstagramStoryShareView, () {
    late _MockInstagramStoryShareCubit cubit;

    setUp(() {
      cubit = _MockInstagramStoryShareCubit();
    });

    /// Pumps a page with a button that pushes the view on its own route, the
    /// way the sheet sits above the feed, so a pop is observable.
    Future<void> pumpOpenedView(
      WidgetTester tester, {
      required InstagramStoryShareState initialState,
      Stream<InstagramStoryShareState> states = const Stream.empty(),
    }) async {
      whenListen(cubit, states, initialState: initialState);
      await _pumpPageAboveRoot(
        tester,
        page: Builder(
          builder: (context) => Scaffold(
            body: GestureDetector(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    body: BlocProvider<InstagramStoryShareCubit>.value(
                      value: cubit,
                      child: const InstagramStoryShareView(),
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      // The spinner never settles: pump through the route transition.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    /// Starts closing the view's route the way a swipe or a tap on the scrim
    /// does, and stops while it is still on its way out.
    Future<void> startDismissing(WidgetTester tester) async {
      Navigator.of(tester.element(find.byType(InstagramStoryShareView))).pop();
      await tester.pump();
      // Still mounted: what follows lands inside the exit transition.
      expect(find.byType(InstagramStoryShareView), findsOneWidget);
    }

    group('renders', () {
      testWidgets('the download stage', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(),
        );

        expect(
          find.text(l10n.watermarkDownloadStageDownloading),
          findsOneWidget,
        );
        expect(
          find.text(l10n.watermarkDownloadStageDownloadingDesc),
          findsOneWidget,
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });

      testWidgets('the watermark stage', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.watermarking,
          ),
        );

        expect(
          find.text(l10n.watermarkDownloadStageWatermarking),
          findsOneWidget,
        );
        expect(
          find.text(l10n.watermarkDownloadStageWatermarkingDesc),
          findsOneWidget,
        );
      });

      testWidgets('the handoff to Instagram', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.opening,
          ),
        );

        expect(find.text(l10n.instagramStoryShareOpening), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });

      testWidgets('the failure message without a spinner', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.failure,
          ),
        );

        expect(find.text(l10n.instagramStoryShareFailed), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      });

      testWidgets('nothing for a share that was already cancelled', (
        tester,
      ) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.cancelled,
          ),
        );

        expect(find.byType(InstagramStoryShareView), findsOneWidget);
        expect(find.byType(DivineCircularProgressIndicator), findsNothing);
        expect(find.text(l10n.instagramStoryShareOpening), findsNothing);
        expect(find.text(l10n.instagramStoryShareFailed), findsNothing);
      });

      testWidgets('the stage it was at while a cancelled sheet closes', (
        tester,
      ) async {
        final states = StreamController<InstagramStoryShareState>();
        addTearDown(states.close);
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.watermarking,
          ),
          states: states.stream,
        );

        states.add(
          const InstagramStoryShareState(
            status: InstagramStoryShareStatus.cancelled,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.text(l10n.watermarkDownloadStageWatermarking),
          findsOneWidget,
        );
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('Dismiss closes the sheet after a failure', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.failure,
          ),
        );
        expect(find.byType(InstagramStoryShareView), findsOneWidget);

        await tester.tap(find.text(l10n.watermarkDownloadDismiss));
        await tester.pumpAndSettle();

        expect(find.byType(InstagramStoryShareView), findsNothing);
        expect(find.text('open'), findsOneWidget);
      });

      testWidgets('a second Dismiss while the sheet closes leaves the page '
          'underneath alone', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.failure,
          ),
        );
        final dismiss = tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.watermarkDownloadDismiss),
        );

        dismiss.onPressed!();
        await tester.pump();
        expect(find.byType(InstagramStoryShareView), findsOneWidget);
        // A tap that was already in flight when the sheet began to close.
        dismiss.onPressed!();
        await tester.pumpAndSettle();

        expect(find.byType(InstagramStoryShareView), findsNothing);
        expect(find.text('open'), findsOneWidget);
      });

      testWidgets('dismissing the sheet cancels the share', (tester) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(),
        );
        // Opening the sheet alone cancels nothing.
        verifyNever(() => cubit.cancel());

        await startDismissing(tester);

        verify(() => cubit.cancel()).called(1);
      });
    });

    group('navigation', () {
      testWidgets('closes itself once Instagram has been asked to open', (
        tester,
      ) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.opening,
          ),
          states: Stream.value(
            const InstagramStoryShareState(
              status: InstagramStoryShareStatus.opened,
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(InstagramStoryShareView), findsNothing);
        expect(find.text('open'), findsOneWidget);
      });

      testWidgets('leaves the page underneath alone when Instagram opens '
          'while the sheet is already closing', (tester) async {
        final states = StreamController<InstagramStoryShareState>();
        addTearDown(states.close);
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(
            status: InstagramStoryShareStatus.opening,
          ),
          states: states.stream,
        );

        await startDismissing(tester);
        states.add(
          const InstagramStoryShareState(
            status: InstagramStoryShareStatus.opened,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(InstagramStoryShareView), findsNothing);
        expect(find.text('open'), findsOneWidget);
      });

      testWidgets('stays open while the video is still being prepared', (
        tester,
      ) async {
        await pumpOpenedView(
          tester,
          initialState: const InstagramStoryShareState(),
          states: Stream.value(
            const InstagramStoryShareState(
              status: InstagramStoryShareStatus.watermarking,
            ),
          ),
        );
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(InstagramStoryShareView), findsOneWidget);
        expect(
          find.text(l10n.watermarkDownloadStageWatermarking),
          findsOneWidget,
        );
      });
    });
  });

  // The sheet as the share button opens it, on the services it reads itself.
  group('showInstagramStoryShareSheet', () {
    const watermarkedPath = '/tmp/watermarked.mp4';

    late _MockWatermarkDownloadService watermarkDownloadService;
    late _MockInstagramStoryShareService instagramStoryShareService;
    late Completer<WatermarkDownloadResult> render;

    setUpAll(() {
      registerFallbackValue(_FakeVideoEvent());
    });

    setUp(() {
      watermarkDownloadService = _MockWatermarkDownloadService();
      instagramStoryShareService = _MockInstagramStoryShareService();
    });

    /// Opens the sheet from a page above the root, on a render that stays
    /// pending until the test completes [render].
    Future<void> pumpOpenedSheet(WidgetTester tester) async {
      // Created here, inside the test's own zone: a completer made in `setUp`
      // would resolve outside it, and no pump would ever deliver the result.
      render = Completer<WatermarkDownloadResult>();
      when(
        () => watermarkDownloadService.renderWatermarkedCopy(
          video: any(named: 'video'),
          watermarkText: any(named: 'watermarkText'),
          onProgress: any(named: 'onProgress'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).thenAnswer((_) => render.future);
      when(
        () => watermarkDownloadService.cancelWatermarkedCopy(any()),
      ).thenAnswer((_) async {});
      when(
        () => instagramStoryShareService.shareVideo(any()),
      ).thenAnswer((_) async {});

      await _pumpPageAboveRoot(
        tester,
        overrides: [
          watermarkDownloadServiceProvider.overrideWithValue(
            watermarkDownloadService,
          ),
          instagramStoryShareServiceProvider.overrideWithValue(
            instagramStoryShareService,
          ),
        ],
        page: Builder(
          builder: (context) => Scaffold(
            body: GestureDetector(
              onTap: () => unawaited(
                showInstagramStoryShareSheet(
                  context: context,
                  video: _FakeVideoEvent(),
                  watermarkText: '@user',
                ),
              ),
              child: const Text('share'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('share'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(InstagramStoryShareView), findsOneWidget);
    }

    testWidgets('hands the prepared video to Instagram, then closes', (
      tester,
    ) async {
      await pumpOpenedSheet(tester);

      render.complete(const WatermarkDownloadSuccess(watermarkedPath));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verify(
        () => instagramStoryShareService.shareVideo(watermarkedPath),
      ).called(1);
      expect(find.byType(InstagramStoryShareView), findsNothing);
      expect(find.text('share'), findsOneWidget);
    });

    testWidgets('leaves Instagram shut when the video is ready only after '
        'the sheet was dismissed', (tester) async {
      await pumpOpenedSheet(tester);

      // A tap on the scrim above the sheet.
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      // The sheet is on its way out but still mounted, and so is its cubit.
      expect(find.byType(InstagramStoryShareView), findsOneWidget);
      render.complete(const WatermarkDownloadSuccess(watermarkedPath));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      verifyNever(() => instagramStoryShareService.shareVideo(any()));
      verify(
        () => watermarkDownloadService.cancelWatermarkedCopy(any()),
      ).called(1);
      expect(find.byType(InstagramStoryShareView), findsNothing);
      expect(find.text('share'), findsOneWidget);
    });
  });
}
