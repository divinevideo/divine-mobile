// ABOUTME: Widget tests for the page that saves an edited series: rendering,
// ABOUTME: a failed render, saving to the gallery, and leaving the editor.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/series_video_edit.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/router/route_error_screen.dart';
import 'package:openvine/screens/video_editor/series_video_save_screen.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _ClipManager extends ClipManagerNotifier {
  _ClipManager(this._state);

  final ClipManagerState _state;

  @override
  ClipManagerState build() => _state;
}

class _Editor extends VideoEditorNotifier {
  _Editor(this._state);

  final VideoEditorProviderState _state;
  int renders = 0;
  int cancels = 0;

  @override
  VideoEditorProviderState build() => _state;

  void finishRender(DivineVideoClip clip) =>
      state = state.copyWith(finalRenderedClip: clip);

  @override
  Future<void> startRenderVideo() async => renders++;

  @override
  Future<void> cancelRenderVideo() async => cancels++;
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(SeriesVideoSaveScreen, () {
    late _MockGallerySaveService gallery;
    late _Editor editor;

    final video = DivineVideoClip(
      id: 'render',
      video: EditorVideo.file('/tmp/series.mp4'),
      duration: const Duration(seconds: 18),
      recordedAt: DateTime(2026),
      targetAspectRatio: models.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      thumbnailPath: '/tmp/render.jpg',
    );
    final firstEpisode = DivineVideoClip(
      id: 'episode',
      video: EditorVideo.file('/tmp/episode.mp4'),
      duration: const Duration(seconds: 6),
      recordedAt: DateTime(2026),
      targetAspectRatio: models.AspectRatio.vertical,
      originalAspectRatio: 9 / 16,
      thumbnailPath: '/tmp/episode.jpg',
    );

    setUpAll(
      () => registerFallbackValue(EditorVideo.file('/tmp/fallback.mp4')),
    );

    setUp(() => gallery = _MockGallerySaveService());

    /// Opens the page the way the editor does: over a page named as the
    /// editor's route, itself over a series page.
    Future<void> openPage(
      WidgetTester tester, {
      DivineVideoClip? render,
      bool renderFailed = false,
      SeriesVideoEdit? edit = const SeriesVideoEdit(watermarkText: 'creator'),
    }) async {
      // The loading animation on the cover never settles otherwise.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      editor = _Editor(
        VideoEditorProviderState(
          finalRenderedClip: render,
          renderFailed: renderFailed,
        ),
      );
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            clipManagerProvider.overrideWith(
              () => _ClipManager(
                ClipManagerState(
                  clips: [firstEpisode],
                  seriesVideoEdit: edit,
                ),
              ),
            ),
            videoEditorProvider.overrideWith(() => editor),
            videoEditorCompositeProgressProvider.overrideWith(
              (ref) => Stream.value(
                const ProgressModel(id: 'render', progress: 0.4),
              ),
            ),
            gallerySaveServiceProvider.overrideWithValue(gallery),
          ],
          home: const Scaffold(body: Text('series page')),
        ),
      );
      final navigator = tester.state<NavigatorState>(
        find.byType(Navigator).first,
      );
      navigator.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(
            name: VideoEditorScreen.draftRouteName,
          ),
          builder: (_) => const Scaffold(body: Text('editor')),
        ),
      );
      navigator.push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(
            name: SeriesVideoSaveScreen.routeName,
          ),
          builder: (_) => const SeriesVideoSaveScreen(),
        ),
      );
      await tester.pumpAndSettle();
    }

    group('renders', () {
      String? shownCover(WidgetTester tester) => tester
          .widget<ClipThumbnailImage>(find.byType(ClipThumbnailImage))
          .path;

      testWidgets(
        'the first episode with the progress on it, and nothing to save yet',
        (tester) async {
          await openPage(tester);

          expect(shownCover(tester), '/tmp/episode.jpg');
          expect(
            tester
                .widget<PartialCircleSpinner>(find.byType(PartialCircleSpinner))
                .progress,
            0.4,
          );
          expect(find.text(l10n.seriesSaveVideoJoining), findsOneWidget);
          expect(
            find.text(l10n.shareSheetSaveToGallery).hitTestable(),
            findsNothing,
          );
          expect(
            find.bySemanticsLabel(l10n.shareSheetSaveToGallery),
            findsNothing,
          );
        },
      );

      testWidgets('the cover of the finished video at the same size', (
        tester,
      ) async {
        await openPage(tester);
        final whileRendering = tester.getSize(find.byType(ClipThumbnailImage));

        editor.finishRender(video);
        await tester.pumpAndSettle();

        expect(shownCover(tester), '/tmp/render.jpg');
        expect(find.byType(PartialCircleSpinner), findsNothing);
        expect(
          tester.getSize(find.byType(ClipThumbnailImage)),
          whileRendering,
        );
      });

      testWidgets('an error page when no series is being edited', (
        tester,
      ) async {
        await openPage(tester, edit: null);

        expect(find.byType(RouteErrorScreen), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('Retry renders again after a failed render', (tester) async {
        await openPage(tester, renderFailed: true);
        expect(find.text(l10n.videoMetadataGenerationFailed), findsOneWidget);

        await tester.tap(find.text(l10n.commonRetry));

        expect(editor.renders, 1);
      });

      testWidgets('saves the video, and Done closes the editor too', (
        tester,
      ) async {
        when(
          () => gallery.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());
        await openPage(tester, render: video);

        await tester.tap(find.text(l10n.shareSheetSaveToGallery));
        await tester.pumpAndSettle();

        final saved =
            verify(
                  () => gallery.saveVideoToGallery(captureAny()),
                ).captured.single
                as EditorVideo;
        expect(saved.file?.path, '/tmp/series.mp4');
        expect(find.text(l10n.saveOriginalSavedToCameraRoll), findsOneWidget);

        await tester.tap(find.text(l10n.saveOriginalDone));
        await tester.pumpAndSettle();

        expect(find.text('series page'), findsOneWidget);
        expect(find.text('editor'), findsNothing);
      });

      testWidgets('offers the settings when the gallery refuses', (
        tester,
      ) async {
        when(
          () => gallery.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySavePermissionDenied());
        await openPage(tester, render: video);

        await tester.tap(find.text(l10n.shareSheetSaveToGallery));
        await tester.pumpAndSettle();

        expect(find.text(l10n.saveOriginalPhotosAccessNeeded), findsOneWidget);
        expect(find.text(l10n.saveOriginalOpenSettings), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('Back stops the render and returns to the editor', (
        tester,
      ) async {
        await openPage(tester);

        await tester.tap(find.bySemanticsLabel(l10n.commonBack));
        await tester.pumpAndSettle();

        expect(find.text('editor'), findsOneWidget);
        expect(editor.cancels, 1);
      });
    });
  });
}
