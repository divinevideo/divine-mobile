import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_bottom_bar.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _MockPermissionsService extends Mock implements PermissionsService {}

class _FakeEditorVideo extends Fake implements EditorVideo {}

/// Creates a test app with GoRouter for navigation tests.
Widget _createTestApp(Widget child) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(body: child),
      ),
      GoRoute(
        path: '/home/:index',
        builder: (context, state) => const Scaffold(body: Placeholder()),
      ),
      GoRoute(
        path: '/drafts',
        builder: (context, state) => const Scaffold(body: Placeholder()),
      ),
    ],
  );
  return MaterialApp.router(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEditorVideo());
  });

  group(VideoMetadataCaptureBottomBar, () {
    late _MockGallerySaveService mockGallerySaveService;
    late _MockPermissionsService mockPermissionsService;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      mockGallerySaveService = _MockGallerySaveService();
      mockPermissionsService = _MockPermissionsService();
      when(
        () => mockPermissionsService.openAppSettings(),
      ).thenAnswer((_) async => true);
      when(
        () => mockPermissionsService.checkGalleryStatus(),
      ).thenAnswer((_) async => PermissionStatus.granted);
      when(
        () => mockPermissionsService.requestGalleryPermission(),
      ).thenAnswer((_) async => PermissionStatus.granted);
      when(
        () => mockGallerySaveService.saveVideoToGallery(any()),
      ).thenAnswer((_) async => const GallerySaveSuccess());
    });

    testWidgets('renders both Save draft and Post buttons', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureBottomBar()),
          ),
        ),
      );
      expect(find.text('Save for Later'), findsOneWidget);
      expect(find.text('Post'), findsOneWidget);
    });

    testWidgets('a post time turns Post into Schedule (#3538)', (
      tester,
    ) async {
      final scheduledState = VideoEditorProviderState(
        title: 'Test Video',
        scheduledAt: DateTime(2026, 10, 1, 9, 30).toUtc(),
        finalRenderedClip: DivineVideoClip(
          id: 'test-clip',
          video: EditorVideo.file('test.mp4'),
          duration: const Duration(seconds: 10),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        ),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(scheduledState),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureBottomBar()),
          ),
        ),
      );

      expect(find.text(l10n.videoMetadataScheduleButton), findsOneWidget);
      expect(find.text(l10n.videoMetadataPostButton), findsNothing);
      final semantics = tester.getSemantics(
        find.bySemanticsIdentifier('post_button'),
      );
      // The spoken name carries the visible word, so "tap Schedule" in
      // Voice Control finds the button.
      expect(semantics.label, l10n.videoMetadataScheduleButton);
      expect(semantics.hint, contains('Oct 1'));
      expect(semantics.hint, contains('9:30'));
    });

    testWidgets('buttons are disabled when metadata is invalid', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureBottomBar()),
          ),
        ),
      );

      // Find buttons by text - they should exist but Post button should have
      // reduced opacity when invalid
      expect(find.text('Post'), findsOneWidget);

      // Post button should have reduced opacity when metadata is invalid
      // Find the AnimatedOpacity that is an ancestor of the Post button
      // Use .first to get DivineButton's AnimatedOpacity (actual disabled state)
      final animatedOpacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.text('Post'),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(animatedOpacity.opacity, lessThan(1));
    });

    testWidgets('buttons are enabled when metadata is valid', (tester) async {
      // Create valid state with title and final rendered clip
      final validState = VideoEditorProviderState(
        title: 'Test Video',
        finalRenderedClip: DivineVideoClip(
          id: 'test-clip',
          video: EditorVideo.file('test.mp4'),
          duration: const Duration(seconds: 10),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(validState),
            ),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureBottomBar()),
          ),
        ),
      );

      // Buttons should be fully opaque when valid
      // Find the AnimatedOpacity that is an ancestor of the Post button
      // Use .first to get DivineButton's AnimatedOpacity (actual disabled state)
      final animatedOpacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.text('Post'),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(animatedOpacity.opacity, equals(1.0));
    });

    testWidgets('Post and Save draft are activatable by a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final validState = VideoEditorProviderState(
        title: 'Test Video',
        finalRenderedClip: DivineVideoClip(
          id: 'test-clip',
          video: EditorVideo.file('test.mp4'),
          duration: const Duration(seconds: 10),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(validState),
            ),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureBottomBar()),
          ),
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      // Both buttons exclude their child's semantics, so the label and the
      // tap action have to meet on the wrapper node or the control is
      // announced but not operable.
      for (final label in [
        l10n.videoMetadataPostSemanticLabel,
        l10n.videoMetadataSaveForLaterSemanticLabel,
      ]) {
        final finder = find.bySemanticsLabel(label);
        expect(finder, findsOneWidget, reason: label);
        expect(
          tester
              .getSemantics(finder)
              .getSemanticsData()
              .hasAction(SemanticsAction.tap),
          isTrue,
          reason: label,
        );
      }

      handle.dispose();
    });

    testWidgets('tapping Save draft button calls saveAsDraft', (tester) async {
      var saveAsDraftCalled = false;
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onSaveAsDraft: () => saveAsDraftCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Save for Later'));
      await tester.pumpAndSettle();

      expect(saveAsDraftCalled, isTrue);
    });

    testWidgets('Only me saves without posting or making a gallery copy', (
      tester,
    ) async {
      var saveAsDraftCalled = false;
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          localOnly: true,
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onSaveAsDraft: () => saveAsDraftCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlyMeUploadsProvider.overrideWithValue(false),
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.bySemanticsIdentifier('post_button'), findsNothing);
      await tester.tap(find.text(l10n.uploadFailureSheetSaveToDraftsButton));
      await tester.pumpAndSettle();

      expect(saveAsDraftCalled, isTrue);
      verifyNever(() => mockGallerySaveService.saveVideoToGallery(any()));
    });

    testWidgets('Only me posts without a gallery copy where it uploads', (
      tester,
    ) async {
      var postVideoCalled = false;
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          localOnly: true,
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => postVideoCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlyMeUploadsProvider.overrideWithValue(true),
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );
      await tester.tap(find.bySemanticsIdentifier('post_button'));
      await tester.pumpAndSettle();

      expect(postVideoCalled, isTrue);
      verifyNever(() => mockGallerySaveService.saveVideoToGallery(any()));
    });

    testWidgets('Save draft stays enabled while the render is still running', (
      tester,
    ) async {
      var saveAsDraftCalled = false;
      var cancelRenderCalled = false;
      // No finalRenderedClip yet: the render — including its network-bound
      // C2PA signing step — has not finished. Offline that can take minutes,
      // and a draft needs none of it.
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(title: 'Test', isProcessing: true),
        onSaveAsDraft: () => saveAsDraftCalled = true,
        onCancelRenderVideo: () => cancelRenderCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Save for Later'));
      await tester.pumpAndSettle();

      expect(saveAsDraftCalled, isTrue);
      // The in-flight render is dropped, so its completion cannot rewrite the
      // autosave row that saveAsDraft just removed.
      expect(cancelRenderCalled, isTrue);
      // Nothing to copy to the gallery without a rendered file.
      verifyNever(() => mockGallerySaveService.saveVideoToGallery(any()));
    });

    testWidgets('a failed save leaves the in-flight render running', (
      tester,
    ) async {
      var cancelRenderCalled = false;
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(title: 'Test', isProcessing: true),
        onCancelRenderVideo: () => cancelRenderCalled = true,
        saveAsDraftResult: DraftSaveOutcome.failed,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Save for Later'));
      await tester.pumpAndSettle();

      // The user stays on the screen, so the render has to survive: cancelling
      // it would leave the preview waiting on a render that no longer runs.
      expect(cancelRenderCalled, isFalse);
      expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
    });

    testWidgets('Post and Save for Later cannot overlap', (tester) async {
      for (final posting in [true, false]) {
        final mockNotifier = _MockVideoEditorNotifier(
          VideoEditorProviderState(
            title: 'Test',
            isSavingDraft: !posting,
            isPosting: posting,
            finalRenderedClip: DivineVideoClip(
              id: 'ready',
              video: EditorVideo.file('/docs/ready.mp4'),
              duration: const Duration(seconds: 3),
              recordedAt: DateTime(2026),
              targetAspectRatio: .vertical,
              originalAspectRatio: 9 / 16,
            ),
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(posting),
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );
        final button = tester.widget<DivineButton>(
          find.ancestor(
            of: find.text(posting ? 'Save for Later' : 'Post'),
            matching: find.byType(DivineButton),
          ),
        );
        expect(button.onPressed, isNull);
      }
    });

    testWidgets('Save draft is disabled while a save is already in flight', (
      tester,
    ) async {
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(title: 'Test', isSavingDraft: true),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      final animatedOpacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: find.text('Save for Later'),
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(animatedOpacity.opacity, lessThan(1));

      final button = tester.widget<DivineButton>(
        find.ancestor(
          of: find.text('Save for Later'),
          matching: find.byType(DivineButton),
        ),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('Save draft hint tracks the rendered file, not isProcessing', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final l10n = lookupAppLocalizations(const Locale('en'));
      final renderedClip = DivineVideoClip(
        id: 'test-clip',
        video: EditorVideo.file('test.mp4'),
        duration: const Duration(seconds: 10),
        recordedAt: DateTime.now(),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      Future<String?> hintFor(VideoEditorProviderState state) async {
        await tester.pumpWidget(
          ProviderScope(
            // A fresh key per case: reusing the element would keep the
            // container — and the notifier — from the previous pump.
            key: UniqueKey(),
            overrides: [
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(state),
              ),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );
        return tester
            .getSemantics(
              find.bySemanticsLabel(
                l10n.videoMetadataSaveForLaterSemanticLabel,
              ),
            )
            .getSemanticsData()
            .hint;
      }

      // Mid-render there is no file to copy, so the hint must not promise one.
      expect(
        await hintFor(
          VideoEditorProviderState(title: 'Test', isProcessing: true),
        ),
        l10n.videoMetadataSaveToDraftsWithoutGalleryHint(
          GallerySaveService.destinationName,
        ),
      );

      // A C2PA re-sign (retryC2paSigning) raises isProcessing over an
      // already-rendered clip. The gallery copy does happen there, so keying
      // the hint on isProcessing would announce the opposite of what follows.
      expect(
        await hintFor(
          VideoEditorProviderState(
            title: 'Test',
            isProcessing: true,
            finalRenderedClip: renderedClip,
          ),
        ),
        l10n.videoMetadataSaveToDraftsHint(
          GallerySaveService.destinationName,
        ),
      );

      // A failed render also leaves no file — isProcessing is back to false.
      expect(
        await hintFor(
          VideoEditorProviderState(title: 'Test', renderFailed: true),
        ),
        l10n.videoMetadataSaveToDraftsWithoutGalleryHint(
          GallerySaveService.destinationName,
        ),
      );

      handle.dispose();
    });

    testWidgets('save for later shows permission sheet on gallery denial', (
      tester,
    ) async {
      var saveAsDraftCalled = false;
      when(
        () => mockGallerySaveService.saveVideoToGallery(any()),
      ).thenAnswer((_) async => const GallerySavePermissionDenied());
      when(
        () => mockPermissionsService.checkGalleryStatus(),
      ).thenAnswer((_) async => PermissionStatus.requiresSettings);

      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onSaveAsDraft: () => saveAsDraftCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
            permissionsServiceProvider.overrideWithValue(
              mockPermissionsService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Save for Later'));
      await tester.pumpAndSettle();

      // Permission sheet should be visible
      expect(find.text('Let us save your videos'), findsOneWidget);

      // Dismiss via "Not Now"
      await tester.tap(find.text('Not Now'));
      await tester.pumpAndSettle();

      // Draft still saved after sheet dismissal
      expect(saveAsDraftCalled, isTrue);
    });

    testWidgets('tapping Post button calls postVideo when valid', (
      tester,
    ) async {
      var postVideoCalled = false;
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => postVideoCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();

      expect(postVideoCalled, isTrue);
    });

    testWidgets('offers a retry when the new series was not created', (
      tester,
    ) async {
      final steps = <String>[];
      when(() => mockGallerySaveService.saveVideoToGallery(any())).thenAnswer((
        _,
      ) async {
        steps.add('gallery');
        return const GallerySaveSuccess();
      });
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => steps.add('post'),
        onCreateRequestedSeries: () => steps.add('series'),
        seriesFailures: 1,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text(l10n.videoMetadataPostButton));
      await tester.pumpAndSettle();

      // Nothing is copied or posted while the series does not exist.
      expect(steps, ['series']);
      expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(steps, ['series', 'series', 'gallery', 'post']);
      expect(find.text(l10n.videoSeriesNotCreated), findsNothing);
    });

    testWidgets('blames the storage, not the connection, when the post could '
        'not be saved', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      for (final (reason, message) in [
        (VideoSeriesNotCreatedReason.storageFull, l10n.publishErrorLowStorage),
        (
          VideoSeriesNotCreatedReason.notSaved,
          l10n.videoMetadataFailedToSaveSnackbar,
        ),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(reason),
            overrides: [
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(
                    title: 'Test',
                    finalRenderedClip: DivineVideoClip(
                      id: 'test',
                      video: EditorVideo.file('test.mp4'),
                      duration: const Duration(seconds: 5),
                      recordedAt: DateTime.now(),
                      targetAspectRatio: models.AspectRatio.square,
                      originalAspectRatio: 9 / 16,
                    ),
                  ),
                  seriesFailures: 1,
                  seriesFailure: reason,
                ),
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text(l10n.videoMetadataPostButton));
        await tester.pumpAndSettle();

        expect(find.text(message), findsOneWidget);
        expect(find.text(l10n.videoSeriesNotCreated), findsNothing);
      }
    });

    testWidgets('explains why a 60s recording cannot have a post time', (
      tester,
    ) async {
      final steps = <String>[];
      when(() => mockGallerySaveService.saveVideoToGallery(any())).thenAnswer((
        _,
      ) async {
        steps.add('gallery');
        return const GallerySaveSuccess();
      });
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => steps.add('post'),
        onCreateRequestedSeries: () => steps.add('series'),
        seriesScheduled: true,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text(l10n.videoMetadataPostButton));
      await tester.pumpAndSettle();

      // Nothing is copied or posted, and a retry would be refused again.
      expect(steps, ['series']);
      expect(find.text(l10n.videoSeriesScheduled), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsNothing);

      await tester.tap(find.text(l10n.videoMetadataPostButton));
      await tester.pumpAndSettle();

      expect(steps, ['series', 'series']);
    });

    testWidgets('Retry does nothing once the bar is gone', (tester) async {
      final steps = <String>[];
      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => steps.add('post'),
        onCreateRequestedSeries: () => steps.add('series'),
        seriesFailures: 1,
      );
      final l10n = lookupAppLocalizations(const Locale('en'));

      Widget app(Widget body) => ProviderScope(
        overrides: [
          videoEditorProvider.overrideWith(() => mockNotifier),
          gallerySaveServiceProvider.overrideWith(
            (ref) => mockGallerySaveService,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: body),
        ),
      );

      await tester.pumpWidget(app(const VideoMetadataCaptureBottomBar()));
      await tester.tap(find.text(l10n.videoMetadataPostButton));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);

      await tester.pumpWidget(app(const SizedBox()));
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(steps, ['series']);
    });

    testWidgets('post continues after gallery permission sheet dismissal', (
      tester,
    ) async {
      var postVideoCalled = false;
      when(
        () => mockGallerySaveService.saveVideoToGallery(any()),
      ).thenAnswer((_) async => const GallerySavePermissionDenied());
      when(
        () => mockPermissionsService.checkGalleryStatus(),
      ).thenAnswer((_) async => PermissionStatus.requiresSettings);

      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => postVideoCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
            permissionsServiceProvider.overrideWithValue(
              mockPermissionsService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Post'));
      // Bounded pumps, not pumpAndSettle: the button spins for the whole
      // handoff, so the tree never goes quiet while the sheet is up.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Permission sheet appears — dismiss via "Not Now"
      await tester.tap(find.text('Not Now'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(postVideoCalled, isTrue);
    });

    testWidgets('gallery save is skipped when dismissed forever flag is set', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'gallery_permission_dismissed_forever': true,
      });
      var postVideoCalled = false;

      final mockNotifier = _MockVideoEditorNotifier(
        VideoEditorProviderState(
          title: 'Test',
          finalRenderedClip: DivineVideoClip(
            id: 'test',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 5),
            recordedAt: DateTime.now(),
            targetAspectRatio: models.AspectRatio.square,
            originalAspectRatio: 9 / 16,
          ),
        ),
        onPostVideo: () => postVideoCalled = true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoEditorProvider.overrideWith(() => mockNotifier),
            gallerySaveServiceProvider.overrideWith(
              (ref) => mockGallerySaveService,
            ),
          ],
          child: _createTestApp(const VideoMetadataCaptureBottomBar()),
        ),
      );

      await tester.tap(find.text('Post'));
      await tester.pumpAndSettle();

      // Gallery save was never called
      verifyNever(() => mockGallerySaveService.saveVideoToGallery(any()));
      expect(postVideoCalled, isTrue);
    });

    group('snackbar error state', () {
      VideoEditorProviderState validState0() => VideoEditorProviderState(
        title: 'Test',
        finalRenderedClip: DivineVideoClip(
          id: 'test',
          video: EditorVideo.file('test.mp4'),
          duration: const Duration(seconds: 5),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        ),
      );

      DivineSnackbarContainer findSnackbarContainer(WidgetTester tester) {
        return tester.widget<DivineSnackbarContainer>(
          find.byType(DivineSnackbarContainer),
        );
      }

      testWidgets('save for later shows non-error snackbar '
          'when gallery and draft both succeed', (tester) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final mockNotifier = _MockVideoEditorNotifier(validState0());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        final snackbar = findSnackbarContainer(tester);
        expect(snackbar.error, isFalse);
        expect(snackbar.label, equals('Saved to library'));
      });

      for (final outcome in [
        DraftSaveOutcome.failed,
        DraftSaveOutcome.timedOut,
      ]) {
        testWidgets('save for later keeps the session without a library action '
            'when the draft save is ${outcome.name}', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          when(
            () => mockGallerySaveService.saveVideoToGallery(any()),
          ).thenAnswer((_) async => const GallerySaveSuccess());

          final mockNotifier = _MockVideoEditorNotifier(
            validState0(),
            saveAsDraftResult: outcome,
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                videoEditorProvider.overrideWith(() => mockNotifier),
                gallerySaveServiceProvider.overrideWith(
                  (ref) => mockGallerySaveService,
                ),
                permissionsServiceProvider.overrideWithValue(
                  mockPermissionsService,
                ),
              ],
              child: _createTestApp(const VideoMetadataCaptureBottomBar()),
            ),
          );

          await tester.tap(find.text(l10n.videoMetadataSaveForLaterButton));
          await tester.pumpAndSettle();

          // Gallery success is not surfaced — only draft status matters.
          final snackbar = findSnackbarContainer(tester);
          expect(snackbar.error, isTrue);
          expect(snackbar.label, l10n.videoMetadataFailedToSaveSnackbar);
          // The unsaved session is still live below this snackbar. Opening the
          // standalone library here would offer actions that replace it.
          expect(snackbar.actionLabel, isNull);
          expect(snackbar.onActionPressed, isNull);
          expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
        });
      }

      testWidgets('save for later shows success snackbar when gallery '
          'save fails but draft succeeds', (tester) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveFailure('disk full'));

        final mockNotifier = _MockVideoEditorNotifier(validState0());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        // Gallery failure is optional — draft success is what matters.
        final snackbar = findSnackbarContainer(tester);
        expect(snackbar.error, isFalse);
        expect(snackbar.label, equals('Saved to library'));
      });

      testWidgets('save for later shows error snackbar '
          'when both draft and gallery fail', (tester) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveFailure('storage full'));

        final mockNotifier = _MockVideoEditorNotifier(
          validState0(),
          saveAsDraftResult: DraftSaveOutcome.failed,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        final snackbar = findSnackbarContainer(tester);
        expect(snackbar.error, isTrue);
        // Gallery failure is not surfaced — only draft failure matters.
        expect(snackbar.label, equals('Failed to save'));
      });

      testWidgets('save for later shows error snackbar '
          'when draft fails and no clip for gallery', (tester) async {
        // State without finalRenderedClip so gallery save returns null.
        final mockNotifier = _MockVideoEditorNotifier(
          VideoEditorProviderState(title: 'Test'),
          saveAsDraftResult: DraftSaveOutcome.failed,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        final snackbar = findSnackbarContainer(tester);
        expect(snackbar.error, isTrue);
        expect(snackbar.label, equals('Failed to save'));
      });

      testWidgets('save for later snackbar shows Go to Library action', (
        tester,
      ) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final mockNotifier = _MockVideoEditorNotifier(validState0());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        final snackbar = findSnackbarContainer(tester);
        expect(snackbar.actionLabel, equals('Go to Library'));
        expect(snackbar.onActionPressed, isNotNull);
      });

      for (final switchDraft in [false, true]) {
        testWidgets(
          'Save for Later preserves the camera slot through delayed cleanup (switch=$switchDraft)',
          (tester) async {
            when(() => mockGallerySaveService.saveVideoToGallery(any()))
                .thenAnswer((_) async => const GallerySaveSuccess());
            final resets = <bool>[];
            final editor = _MockVideoEditorNotifier(
              validState0(),
              onReset: resets.add,
            );
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  videoEditorProvider.overrideWith(() => editor),
                  gallerySaveServiceProvider.overrideWith(
                    (ref) => mockGallerySaveService,
                  ),
                ],
                child: _createTestApp(const VideoMetadataCaptureBottomBar()),
              ),
            );
            editor.setDraftId('named_series');
            await tester.pump();
            await tester.tap(find.text('Save for Later'));
            await tester.pump();
            expect(resets, isEmpty);
            if (switchDraft) editor.setDraftId('next_recording');
            await tester.pump(const Duration(milliseconds: 650));
            await tester.pumpAndSettle();
            expect(resets, switchDraft ? isEmpty : equals([true]));
          },
        );
      }

      testWidgets('save for later navigates to feed on success', (
        tester,
      ) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final mockNotifier = _MockVideoEditorNotifier(validState0());

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        // Verify we start on the page with the bottom bar.
        expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        // After successful save, navigates away from the bottom bar.
        expect(find.byType(Placeholder), findsOneWidget);
      });

      testWidgets('save for later does not navigate to feed on failure', (
        tester,
      ) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveFailure('disk full'));

        final mockNotifier = _MockVideoEditorNotifier(
          validState0(),
          saveAsDraftResult: DraftSaveOutcome.failed,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        // Stays on the bottom bar page, does not navigate away.
        expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
      });

      testWidgets('save for later with a save already in flight shows no '
          'snackbar and does not navigate', (tester) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final mockNotifier = _MockVideoEditorNotifier(
          validState0(),
          saveAsDraftResult: DraftSaveOutcome.alreadyInProgress,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Save for Later'));
        await tester.pumpAndSettle();

        // A concurrent save is a silent no-op: no snackbar, stays on the page.
        expect(find.byType(DivineSnackbarContainer), findsNothing);
        expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
      });

      testWidgets('post shows no snackbar when gallery save succeeds', (
        tester,
      ) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveSuccess());

        final mockNotifier = _MockVideoEditorNotifier(
          validState0(),
          onPostVideo: () {},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Post'));
        await tester.pumpAndSettle();

        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });

      testWidgets('post does not show snackbar when gallery save fails', (
        tester,
      ) async {
        when(
          () => mockGallerySaveService.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySaveFailure('no space'));

        final mockNotifier = _MockVideoEditorNotifier(
          validState0(),
          onPostVideo: () {},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoEditorProvider.overrideWith(() => mockNotifier),
              gallerySaveServiceProvider.overrideWith(
                (ref) => mockGallerySaveService,
              ),
              permissionsServiceProvider.overrideWithValue(
                mockPermissionsService,
              ),
            ],
            child: _createTestApp(const VideoMetadataCaptureBottomBar()),
          ),
        );

        await tester.tap(find.text('Post'));
        await tester.pumpAndSettle();

        // Gallery failure is optional — no snackbar shown.
        expect(find.byType(DivineSnackbarContainer), findsNothing);
      });
    });
  });
}

/// Mock notifier for testing
class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(
    this._state, {
    this.onPostVideo,
    this.onSaveAsDraft,
    this.onCancelRenderVideo,
    this.onReset,
    this.saveAsDraftResult = DraftSaveOutcome.saved,
    this.onCreateRequestedSeries,
    this.seriesFailures = 0,
    this.seriesFailure = .notCreated,
    this.seriesScheduled = false,
  });

  final VideoEditorProviderState _state;
  final VoidCallback? onPostVideo;
  final VoidCallback? onSaveAsDraft;
  final VoidCallback? onCancelRenderVideo;
  final void Function(bool)? onReset;

  @override
  Future<void> reset({bool keepAutosavedDraft = false}) async {
    if (onReset == null) {
      return super.reset(keepAutosavedDraft: keepAutosavedDraft);
    }
    onReset!(keepAutosavedDraft);
  }

  final DraftSaveOutcome saveAsDraftResult;

  /// How many more times creating the requested series fails.
  int seriesFailures;

  /// Why it fails.
  final VideoSeriesNotCreatedReason seriesFailure;

  /// Whether the post is a 60s recording with a post time.
  final bool seriesScheduled;
  final VoidCallback? onCreateRequestedSeries;

  @override
  Future<void> createRequestedSeries() async {
    onCreateRequestedSeries?.call();
    if (seriesScheduled) throw const VideoSeriesScheduledException();
    if (seriesFailures > 0) {
      seriesFailures--;
      throw VideoSeriesNotCreatedException(seriesFailure);
    }
  }

  @override
  VideoEditorProviderState build() => _state;

  @override
  Future<void> postVideo(BuildContext context) async {
    onPostVideo?.call();
  }

  @override
  Future<DraftSaveOutcome> saveAsDraft({
    bool enforceCreateNewDraft = false,
  }) async {
    onSaveAsDraft?.call();
    return saveAsDraftResult;
  }

  @override
  Future<void> cancelRenderVideo() async {
    onCancelRenderVideo?.call();
  }
}
