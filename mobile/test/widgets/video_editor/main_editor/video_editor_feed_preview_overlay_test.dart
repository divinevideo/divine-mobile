// ABOUTME: Tests for VideoEditorFeedPreviewOverlay: that it frames the feed
// ABOUTME: overlay like the feed and reserves the tallest caption block.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/timeline_overlay/timeline_overlay_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/timeline_overlay_item.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/widgets/caption_pill.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_feed_preview_overlay.dart';
import 'package:openvine/widgets/video_feed_item/audio_attribution_row.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';
import 'package:openvine/widgets/vine_bottom_nav.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockTimelineOverlayBloc
    extends MockBloc<TimelineOverlayEvent, TimelineOverlayState>
    implements TimelineOverlayBloc {}

/// A 6.1" iPhone: 390 x 844 logical pixels at 3x, 34 px home indicator.
const double _devicePixelRatio = 3;
const Size _screenSize = Size(390, 844);
const double _bottomInset = 34;

TimelineOverlayItem _captionCue(String id, String text) => TimelineOverlayItem(
  id: id,
  type: TimelineOverlayType.captions,
  startTime: Duration.zero,
  endTime: const Duration(seconds: 1),
  label: text,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VideoEditorFeedPreviewOverlay, () {
    late _MockTimelineOverlayBloc timelineOverlayBloc;

    setUp(() {
      timelineOverlayBloc = _MockTimelineOverlayBloc();
      when(
        () => timelineOverlayBloc.state,
      ).thenReturn(const TimelineOverlayState());
    });

    Widget buildOverlay({
      NostrSessionReadiness? nostrSession,
      bool isFeedPreviewVisible = true,
      double targetAspectRatio = 9 / 16,
      double? canvasAspectRatio,
    }) => testProviderScope(
      nostrSession: nostrSession,
      mockProfileRepository: createMockProfileRepository(),
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => AdaptiveLayoutScope(child: child!),
        home: Scaffold(
          body: BlocProvider<TimelineOverlayBloc>.value(
            value: timelineOverlayBloc,
            // The source canvas can be taller than the final crop.
            child: Center(
              child: AspectRatio(
                aspectRatio: canvasAspectRatio ?? targetAspectRatio,
                child: VideoEditorFeedPreviewOverlay(
                  targetAspectRatio: targetAspectRatio,
                  isFeedPreviewVisible: isFeedPreviewVisible,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Future<void> pumpOverlay(
      WidgetTester tester, {
      Size screenSize = _screenSize,
      NostrSessionReadiness? nostrSession,
      bool isFeedPreviewVisible = true,
      double targetAspectRatio = 9 / 16,
      double? canvasAspectRatio,
    }) async {
      tester.view
        ..devicePixelRatio = _devicePixelRatio
        ..physicalSize = screenSize * _devicePixelRatio
        ..viewPadding = const FakeViewPadding(
          bottom: _bottomInset * _devicePixelRatio,
        );
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        buildOverlay(
          targetAspectRatio: targetAspectRatio,
          canvasAspectRatio: canvasAspectRatio,
          nostrSession: nostrSession,
          isFeedPreviewVisible: isFeedPreviewVisible,
        ),
      );
      await tester.pump();
    }

    group('visibility', () {
      testWidgets('builds no feed while the preview is hidden', (tester) async {
        await pumpOverlay(tester, isFeedPreviewVisible: false);

        expect(find.byType(VideoOverlayActions), findsNothing);
      });

      testWidgets('shows the feed once a layer is moved', (tester) async {
        await pumpOverlay(tester, isFeedPreviewVisible: false);

        await tester.pumpWidget(buildOverlay());
        await tester.pump();

        expect(find.byType(VideoOverlayActions), findsOneWidget);
      });

      testWidgets('keeps the feed while it fades out and drops it after', (
        tester,
      ) async {
        await pumpOverlay(tester);

        await tester.pumpWidget(buildOverlay(isFeedPreviewVisible: false));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byType(VideoOverlayActions), findsOneWidget);

        await tester.pumpAndSettle();
        expect(find.byType(VideoOverlayActions), findsNothing);
      });

      testWidgets('keeps the feed when a layer is moved again mid fade', (
        tester,
      ) async {
        await pumpOverlay(tester);

        await tester.pumpWidget(buildOverlay(isFeedPreviewVisible: false));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpWidget(buildOverlay());
        await tester.pumpAndSettle();

        expect(find.byType(VideoOverlayActions), findsOneWidget);
      });
    });

    testWidgets('uses the session owner for the feed preview as soon as '
        'the identity is known', (tester) async {
      await pumpOverlay(
        tester,
        nostrSession: const NostrSessionReadiness.signedOut(),
      );

      final preview = find.byType(VideoOverlayActions);
      expect(
        tester.widget<VideoOverlayActions>(preview).video?.pubkey,
        isEmpty,
      );

      final owner = testPubkeyFromSeed(1);
      ProviderScope.containerOf(tester.element(preview))
          .read(nostrSessionProvider.notifier)
          .update(NostrSessionReadiness.identityKnown(pubkey: owner));
      await tester.pump();

      expect(tester.widget<VideoOverlayActions>(preview).video?.pubkey, owner);
    });

    group('frame', () {
      Finder feedFrame() => find
          .descendant(
            of: find.byType(FittedBox),
            matching: find.byType(Stack),
          )
          .first;

      testWidgets('is the size the feed gives the video', (tester) async {
        await pumpOverlay(tester);

        expect(
          tester.getSize(feedFrame()),
          equals(
            Size(
              _screenSize.width,
              _screenSize.height - vineBottomNavBarHeight - _bottomInset,
            ),
          ),
        );
      });

      testWidgets('keeps the phone feed centered on a portrait video', (
        tester,
      ) async {
        await pumpOverlay(tester);
        final canvas = tester.getRect(
          find.byType(VideoEditorFeedPreviewOverlay),
        );
        final frame = tester.getRect(feedFrame());
        expect(frame.center, offsetMoreOrLessEquals(canvas.center));
        expect(frame.height, closeTo(canvas.height, 0.001));
      });

      for (final sourceRatio in [1.0, 9 / 16]) {
        testWidgets('maps the letterboxed square onto the visible crop '
            'for a $sourceRatio source', (tester) async {
          await pumpOverlay(
            tester,
            targetAspectRatio: 1,
            canvasAspectRatio: sourceRatio,
          );

          final canvas = tester.getRect(
            find.byType(VideoEditorFeedPreviewOverlay),
          );
          final frame = tester.getRect(feedFrame());
          final square = Rect.fromCenter(
            center: canvas.center,
            width: canvas.shortestSide,
            height: canvas.shortestSide,
          );

          // The feed leaves 37.5% of the spare height above the video.
          expect(frame.left, closeTo(square.left, 0.001));
          expect(frame.width, closeTo(square.width, 0.001));
          expect(
            frame.top + (frame.height - frame.width) * 0.375,
            closeTo(square.top, 0.001),
          );
        });
      }

      testWidgets('shows the feed of a phone held upright in a landscape '
          'window with the large-screen layouts', (tester) async {
        await pumpOverlay(tester, screenSize: const Size(951, 669));

        // A landscape frame would shrink to a strip across the 9:16 video.
        expect(
          tester.getSize(feedFrame()),
          equals(const Size(402, 874 - vineBottomNavBarHeight - _bottomInset)),
        );
      });

      testWidgets('gives the feed overlay no bottom inset, as the feed does', (
        tester,
      ) async {
        await pumpOverlay(tester);

        final overlayContext = tester.element(find.byType(VideoOverlayActions));

        expect(
          MediaQuery.viewPaddingOf(tester.element(find.byType(Scaffold))),
          isNot(EdgeInsets.zero),
        );
        expect(MediaQuery.viewPaddingOf(overlayContext).bottom, isZero);
      });
    });

    group('caption block', () {
      testWidgets('shows a title line', (tester) async {
        await pumpOverlay(tester);

        expect(find.text(l10n.videoMetadataTitleLabel), findsOneWidget);
      });

      testWidgets('shows a description on both of its lines', (tester) async {
        await pumpOverlay(tester);

        expect(
          find.textContaining(
            '${l10n.videoMetadataDescriptionLabel}\n'
            '${l10n.videoEditorFeedPreviewContent}',
            findRichText: true,
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows a sound row', (tester) async {
        await pumpOverlay(tester);

        expect(find.byType(AudioAttributionPlaceholder), findsOneWidget);
        expect(
          find.textContaining(l10n.audioAttributionOriginalSound),
          findsOneWidget,
        );
      });

      testWidgets('shows a caption pill when the edit has no captions', (
        tester,
      ) async {
        await pumpOverlay(tester);

        expect(
          find.widgetWithText(CaptionPill, l10n.videoEditorCaptionsLabel),
          findsOneWidget,
        );
      });

      testWidgets('shows the longest of the edit caption cues in the pill', (
        tester,
      ) async {
        when(() => timelineOverlayBloc.state).thenReturn(
          TimelineOverlayState(
            items: [
              _captionCue('a', 'Hi'),
              _captionCue('b', 'Apparently this is not enough legs'),
              _captionCue('c', 'for a corgi race'),
            ],
          ),
        );

        await pumpOverlay(tester);

        expect(
          find.widgetWithText(
            CaptionPill,
            'Apparently this is not enough legs',
          ),
          findsOneWidget,
        );
      });

      testWidgets('keeps the placeholder pill when captions are burned in', (
        tester,
      ) async {
        when(() => timelineOverlayBloc.state).thenReturn(
          TimelineOverlayState(
            items: [_captionCue('a', 'Burned into the video')],
            captionsBurnIn: true,
          ),
        );

        await pumpOverlay(tester);

        expect(
          find.widgetWithText(CaptionPill, l10n.videoEditorCaptionsLabel),
          findsOneWidget,
        );
      });
    });
  });
}
