import 'dart:async';
import 'dart:ui' show Tristate;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:openvine/widgets/video_metadata/modes/classic/video_metadata_classic_bottom_bar.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _FakeEditorVideo extends Fake implements EditorVideo {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeEditorVideo());
  });

  group(VideoMetadataClassicBottomBar, () {
    late SharedPreferences prefs;
    late _MockGallerySaveService mockGallerySaveService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      mockGallerySaveService = _MockGallerySaveService();
      when(
        () => mockGallerySaveService.saveVideoToGallery(any()),
      ).thenAnswer((_) async => const GallerySaveSuccess());
    });

    testWidgets('renders Post button labeled "Done"', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );
      expect(find.text('Done'), findsOneWidget);
    });

    testWidgets('a local recording offers only Save to Drafts in Classic', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            onlyMeUploadsProvider.overrideWithValue(false),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(localOnly: true),
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );
      expect(
        find.text(l10n.uploadFailureSheetSaveToDraftsButton),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('post_button'), findsNothing);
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );
      await tester.tap(find.bySemanticsIdentifier('post_button'));
      await tester.pumpAndSettle();

      expect(postVideoCalled, isTrue);
      verifyNever(() => mockGallerySaveService.saveVideoToGallery(any()));
    });

    testWidgets('button is disabled when metadata is invalid', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      final animatedOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity).first,
      );
      expect(animatedOpacity.opacity, lessThan(1));
    });

    testWidgets('button is enabled when metadata is valid', (tester) async {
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
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      final animatedOpacity = tester.widget<AnimatedOpacity>(
        find.byType(AnimatedOpacity).first,
      );
      expect(animatedOpacity.opacity, equals(1.0));
    });

    testWidgets('tapping Done calls postVideo when valid', (tester) async {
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      await tester.tap(find.text('Done'));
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      await tester.tap(find.text(l10n.videoMetadataClassicDoneButton));
      await tester.pumpAndSettle();

      // Nothing is copied or posted while the series does not exist.
      expect(steps, ['series']);
      expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(steps, ['series', 'series', 'gallery', 'post']);
      expect(find.text(l10n.videoSeriesNotCreated), findsNothing);
    });

    testWidgets('Done shows progress and disables taps while posting', (
      tester,
    ) async {
      final steps = <String>[];
      when(() => mockGallerySaveService.saveVideoToGallery(any())).thenAnswer((
        _,
      ) async {
        steps.add('gallery');
        return const GallerySaveSuccess();
      });
      final creation = Completer<void>();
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
        seriesCreation: creation,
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      final done = find.text(l10n.videoMetadataClassicDoneButton);
      final postButton = find.bySemanticsIdentifier('post_button');
      final spinner = find.byType(DivineCircularProgressIndicator);
      final idle = tester.getSemantics(postButton).getSemanticsData();
      expect(spinner, findsNothing);
      expect(idle.hint, l10n.videoMetadataPublishVideoHint);
      expect(idle.hasAction(SemanticsAction.tap), isTrue);

      await tester.tap(done);
      await tester.pump();

      expect(steps, ['series']);
      expect(spinner, findsOneWidget);
      final posting = tester.getSemantics(postButton).getSemanticsData();
      expect(posting.hint, l10n.videoMetadataPostingVideoHint);
      expect(posting.flagsCollection.isEnabled, Tristate.isFalse);
      expect(posting.hasAction(SemanticsAction.tap), isFalse);

      await tester.tap(done, warnIfMissed: false);
      await tester.pump();
      expect(steps, ['series']);

      creation.complete();
      await tester.pumpAndSettle();

      expect(steps, ['series', 'gallery', 'post']);
      expect(spinner, findsNothing);
      final completed = tester.getSemantics(postButton).getSemanticsData();
      expect(completed.hint, l10n.videoMetadataPublishVideoHint);
      expect(completed.hasAction(SemanticsAction.tap), isTrue);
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
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      await tester.tap(find.text(l10n.videoMetadataClassicDoneButton));
      await tester.pumpAndSettle();

      // Nothing is copied or posted, and a retry would be refused again.
      expect(steps, ['series']);
      expect(find.text(l10n.videoSeriesScheduled), findsOneWidget);
      expect(find.text(l10n.commonRetry), findsNothing);

      await tester.tap(find.text(l10n.videoMetadataClassicDoneButton));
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

      await tester.pumpWidget(app(const VideoMetadataClassicBottomBar()));
      await tester.tap(find.text(l10n.videoMetadataClassicDoneButton));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoSeriesNotCreated), findsOneWidget);

      await tester.pumpWidget(app(const SizedBox()));
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(steps, ['series']);
    });

    testWidgets('Post button is activatable by a screen reader', (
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
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      final postFinder = find.bySemanticsLabel(
        l10n.videoMetadataPostSemanticLabel,
      );
      expect(postFinder, findsOneWidget);
      final postData = tester.getSemantics(postFinder).getSemanticsData();

      expect(postData.hasAction(SemanticsAction.tap), isTrue);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.identifier == 'post_button',
        ),
        findsOneWidget,
      );

      handle.dispose();
    });

    testWidgets('uses not-ready semantics hint when metadata is invalid', (
      tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataClassicBottomBar()),
          ),
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      final semantics = tester
          .getSemantics(find.bySemanticsIdentifier('post_button'))
          .getSemanticsData();
      expect(semantics.flagsCollection.isEnabled, Tristate.isFalse);
      expect(semantics.hasAction(SemanticsAction.tap), isFalse);
      expect(semantics.hint, l10n.videoMetadataFormNotReadyHint);
    });
  });
}

class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(
    this._state, {
    this.onPostVideo,
    this.onCreateRequestedSeries,
    this.seriesFailures = 0,
    this.seriesScheduled = false,
    this.seriesCreation,
  });

  final VideoEditorProviderState _state;
  final VoidCallback? onPostVideo;

  /// How many more times creating the requested series fails.
  int seriesFailures;

  /// Whether the post is a 60s recording with a post time.
  final bool seriesScheduled;
  final VoidCallback? onCreateRequestedSeries;

  /// Holds the series creation open until it completes.
  final Completer<void>? seriesCreation;

  @override
  Future<void> createRequestedSeries() async {
    onCreateRequestedSeries?.call();
    await seriesCreation?.future;
    if (seriesScheduled) throw const VideoSeriesScheduledException();
    if (seriesFailures > 0) {
      seriesFailures--;
      throw const VideoSeriesNotCreatedException();
    }
  }

  @override
  VideoEditorProviderState build() => _state;

  @override
  Future<void> postVideo(BuildContext context) async {
    onPostVideo?.call();
  }
}
