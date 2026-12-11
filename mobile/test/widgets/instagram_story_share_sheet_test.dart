// ABOUTME: Widget tests for the share-to-Instagram-Stories progress sheet.
// ABOUTME: Covers each stage's copy, the failure message, and when it closes.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/instagram_story_share/instagram_story_share_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/instagram_story_share_sheet.dart';

import '../helpers/test_provider_overrides.dart';

class _MockInstagramStoryShareCubit extends MockCubit<InstagramStoryShareState>
    implements InstagramStoryShareCubit {}

void main() {
  group(InstagramStoryShareView, () {
    late _MockInstagramStoryShareCubit cubit;
    final l10n = lookupAppLocalizations(const Locale('en'));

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
      await tester.pumpWidget(
        testMaterialApp(
          home: Builder(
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
        ),
      );
      await tester.tap(find.text('open'));
      // The spinner never settles: pump through the route transition.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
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
}
