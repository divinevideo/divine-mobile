import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart' show AspectRatio;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide AspectRatio;
import 'package:models/models.dart' as models;
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/screens/video_metadata/video_metadata_cover_screen.dart';
import 'package:openvine/widgets/video_editor/video_editor_processing_overlay.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_clip_preview.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_preview_thumbnail.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:shared_preferences/shared_preferences.dart';

// 1×1 transparent PNG, standing in for a cover frame read from the render.
final _coverPng = Uint8List.fromList(const <int>[
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, //
  0x00, 0x00, 0x00, 0x0d, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1f, 0x15, 0xc4,
  0x89, 0x00, 0x00, 0x00, 0x0a, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9c, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0d, 0x0a, 0x2d, 0xb4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4e, 0x44, 0xae,
  0x42, 0x60, 0x82,
]);

void main() {
  group(VideoMetadataCaptureClipPreview, () {
    late DivineVideoClip testClip;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      testClip = DivineVideoClip(
        id: 'test-clip',
        video: EditorVideo.file('test.mp4'),
        duration: const Duration(seconds: 10),
        recordedAt: DateTime.now(),
        thumbnailPath: 'test_thumbnail.jpg',
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );
    });

    testWidgets('displays clip thumbnail when available', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: testClip),
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      // Should display thumbnail image
      expect(find.byType(Image), findsOneWidget);
    });

    testWidgets('displays placeholder when no thumbnail', (tester) async {
      final clipNoThumbnail = DivineVideoClip(
        id: 'test-clip',
        video: EditorVideo.file('test.mp4'),
        duration: const Duration(seconds: 10),
        recordedAt: DateTime.now(),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([clipNoThumbnail]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      // Should display placeholder icon
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.playCircle,
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows processing overlay when isProcessing is true', (
      tester,
    ) async {
      final state = VideoEditorProviderState(isProcessing: true);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(state),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      // Processing overlay should be present
      expect(find.byType(VideoEditorProcessingOverlay), findsOneWidget);
    });

    testWidgets(
      'shows a placeholder for a later part of a 60s recording until it is '
      'rendered',
      (tester) async {
        final framesRead = <Duration>[];
        final parts = VideoSeriesPartsCubit(
          readFrame: (_, timestamp) async {
            framesRead.add(timestamp);
            return null;
          },
        )..selectPart(1);
        addTearDown(parts.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              // 10 s posts as two parts.
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier(
                  [testClip],
                  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                ),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(VideoEditorProviderState()),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: BlocProvider.value(
                  value: parts,
                  child: const VideoMetadataCaptureClipPreview(),
                ),
              ),
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.playCircle,
          ),
          findsOneWidget,
        );
        // Neither the first clip's thumbnail nor a frame of the clips.
        expect(find.byType(VideoMetadataCapturePreviewThumbnail), findsNothing);
        expect(framesRead, isEmpty);
      },
    );

    testWidgets(
      'reads the cover of every later part of a 60s recording once it is '
      'rendered',
      (tester) async {
        final framesRead = <(String, Duration)>[];
        final parts = VideoSeriesPartsCubit(
          readFrame: (path, timestamp) async {
            framesRead.add((path, timestamp));
            return null;
          },
        );
        addTearDown(parts.close);
        final render = DivineVideoClip(
          id: 'render',
          video: EditorVideo.file('render.mp4'),
          duration: const Duration(seconds: 14),
          recordedAt: DateTime.now(),
          thumbnailPath: 'render.jpg',
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier(
                  [testClip],
                  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                ),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: render),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: BlocProvider.value(
                  value: parts,
                  child: const VideoMetadataCaptureClipPreview(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // 14 s posts as three parts; part 1's cover is the render's own.
        final windows = videoSeriesPartWindows(const Duration(seconds: 14));
        expect(framesRead, [
          for (final window in windows.skip(1))
            ('render.mp4', window.defaultCoverTimestamp),
        ]);
      },
    );

    testWidgets('reads the next cover when episode one only needs membership', (
      tester,
    ) async {
      final parts = VideoSeriesPartsCubit(readFrame: (_, _) async => null);
      addTearDown(parts.close);
      const cover = Duration(seconds: 8);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier(
                [testClip],
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              ),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(
                  finalRenderedClip: testClip,
                  seriesEpisodeNotAdded: 'episode',
                  seriesPublishedUntil: const Duration(seconds: 6),
                  seriesParts: const {
                    1: VideoSeriesPartDetails(coverTimestamp: cover),
                  },
                ),
              ),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: BlocProvider.value(
                value: parts,
                child: const VideoMetadataCaptureClipPreview(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(parts.state.covers.keys, [1]);
      expect(parts.state.covers[1]?.timestamp, cover);
      expect(find.byType(VideoMetadataCapturePreviewThumbnail), findsNothing);
    });

    testWidgets(
      'fades the next cover in over the open one, which stays opaque',
      (tester) async {
        final parts = VideoSeriesPartsCubit(
          readFrame: (_, _) async => _coverPng,
        );
        addTearDown(parts.close);
        final render = DivineVideoClip(
          id: 'render',
          video: EditorVideo.file('render.mp4'),
          duration: const Duration(seconds: 14),
          recordedAt: DateTime.now(),
          thumbnailPath: 'render.jpg',
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier(
                  [testClip],
                  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                ),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: render),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: BlocProvider.value(
                  value: parts,
                  child: const VideoMetadataCaptureClipPreview(),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        double opacityOf(Finder cover) => tester
            .widget<Opacity>(
              find.ancestor(of: cover, matching: find.byType(Opacity)).first,
            )
            .opacity;
        final firstCover = find.byType(VideoMetadataCapturePreviewThumbnail);
        final nextCover = find.byWidgetPredicate(
          (widget) => widget is Image && widget.image is MemoryImage,
        );

        parts.selectPart(1);
        await tester.pump();
        // The fade's ticker starts on the frame after the switch.
        await tester.pump();
        await tester.pump(
          VideoMetadataCaptureClipPreview.coverFadeDuration ~/ 2,
        );

        expect(opacityOf(firstCover), 1);
        expect(opacityOf(nextCover), allOf(greaterThan(0), lessThan(1)));

        await tester.pump(VideoMetadataCaptureClipPreview.coverFadeDuration);

        expect(firstCover, findsNothing);
        expect(opacityOf(nextCover), 1);
      },
    );

    testWidgets('play button is disabled when no final rendered clip', (
      tester,
    ) async {
      final state = VideoEditorProviderState();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(state),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      // Play indicator should exist but be disabled (no onTap callback)
      expect(find.byType(GestureDetector), findsWidgets);
    });

    testWidgets('play button is enabled when final rendered clip exists', (
      tester,
    ) async {
      final finalClip = DivineVideoClip(
        id: 'final-clip',
        video: EditorVideo.file('final.mp4'),
        duration: const Duration(seconds: 15),
        recordedAt: DateTime.now(),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      final state = VideoEditorProviderState(finalRenderedClip: finalClip);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(state),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      // Play button should be tappable
      final playButton = find.bySemanticsLabel('Open post preview screen');
      expect(playButton, findsOneWidget);
    });

    testWidgets('has correct aspect ratio', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      final aspectRatio = tester.widget<AspectRatio>(find.byType(AspectRatio));

      expect(aspectRatio.aspectRatio, equals(testClip.targetAspectRatio.value));
    });

    testWidgets('has Hero widget with correct tag', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      final hero = tester.widget<Hero>(find.byType(Hero));
      expect(hero.tag, equals('Video-metadata-clip-preview-video'));
    });

    testWidgets('displays with correct height', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      final sizedBox = tester.widget<SizedBox>(
        find.ancestor(of: find.byType(Hero), matching: find.byType(SizedBox)),
      );

      expect(sizedBox.height, equals(200));
    });

    testWidgets('has rounded corners', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      final clipRRect = tester.widget<ClipRRect>(find.byType(ClipRRect));
      expect(clipRRect.borderRadius, equals(BorderRadius.circular(16)));
    });

    testWidgets(
      'cover-editor tap is disabled until finalRenderedClip is available',
      (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(VideoEditorProviderState()),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: VideoMetadataCaptureClipPreview()),
            ),
          ),
        );

        final tappable = tester.widget<GestureDetector>(
          find
              .descendant(
                of: find.byType(ClipRRect),
                matching: find.byType(GestureDetector),
              )
              .first,
        );
        expect(
          tappable.onTap,
          isNull,
          reason:
              'Cover editor must not open before the final rendered clip is '
              'ready, otherwise VideoMetadataCoverScreen receives a stale clip.',
        );
      },
    );

    testWidgets(
      'cover-editor tap is enabled once finalRenderedClip is available',
      (tester) async {
        final finalClip = DivineVideoClip(
          id: 'final-clip',
          video: EditorVideo.file('final.mp4'),
          duration: const Duration(seconds: 15),
          recordedAt: DateTime.now(),
          targetAspectRatio: models.AspectRatio.square,
          originalAspectRatio: 9 / 16,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clipManagerProvider.overrideWith(
                () => _MockClipManagerNotifier([testClip]),
              ),
              videoEditorProvider.overrideWith(
                () => _MockVideoEditorNotifier(
                  VideoEditorProviderState(finalRenderedClip: finalClip),
                ),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: VideoMetadataCaptureClipPreview()),
            ),
          ),
        );

        final tappable = tester.widget<GestureDetector>(
          find
              .descendant(
                of: find.byType(ClipRRect),
                matching: find.byType(GestureDetector),
              )
              .first,
        );
        expect(tappable.onTap, isNotNull);
      },
    );

    testWidgets("sets a later part's cover after the preview is gone", (
      tester,
    ) async {
      final parts = VideoSeriesPartsCubit(readFrame: (_, _) async => null)
        ..selectPart(1);
      addTearDown(parts.close);
      final editor = _CoverRecordingNotifier(
        VideoEditorProviderState(
          finalRenderedClip: testClip.copyWith(
            id: 'render',
            duration: const Duration(seconds: 14),
          ),
        ),
      );
      final showsPreview = ValueNotifier(true);
      addTearDown(showsPreview.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier(
                [testClip],
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              ),
            ),
            videoEditorProvider.overrideWith(() => editor),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: ValueListenableBuilder(
                valueListenable: showsPreview,
                builder: (_, shows, _) => shows
                    ? BlocProvider.value(
                        value: parts,
                        child: const VideoMetadataCaptureClipPreview(),
                      )
                    : const SizedBox(),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byType(DivineIconButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // As a rotation does that moves the preview beside the form.
      showsPreview.value = false;
      await tester.pump();
      tester
          .widget<VideoMetadataCoverScreen>(
            find.byType(VideoMetadataCoverScreen),
          )
          .onCoverSelected!(const Duration(seconds: 7));

      expect(editor.covers, [(1, const Duration(seconds: 7))]);
    });

    testWidgets('open-preview stays activatable alongside the cover button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      final finalClip = DivineVideoClip(
        id: 'final-clip',
        video: EditorVideo.file('final.mp4'),
        duration: const Duration(seconds: 15),
        recordedAt: DateTime.now(),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _MockClipManagerNotifier([testClip]),
            ),
            videoEditorProvider.overrideWith(
              () => _MockVideoEditorNotifier(
                VideoEditorProviderState(finalRenderedClip: finalClip),
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: VideoMetadataCaptureClipPreview()),
          ),
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      // The cover button sits inside the preview's tap target. Wrapping it in
      // an excludeSemantics Semantics() cost the enclosing preview node its
      // tap action — the whole 200px stage went inert for TalkBack while the
      // pointer path still worked.
      final openPreview = find.bySemanticsLabel(
        l10n.videoMetadataOpenPreviewSemanticLabel,
      );
      expect(openPreview, findsOneWidget);
      expect(
        tester
            .getSemantics(openPreview)
            .getSemanticsData()
            .hasAction(SemanticsAction.tap),
        isTrue,
      );
      expect(
        find.bySemanticsLabel(l10n.videoMetadataEditCoverTitle),
        findsOneWidget,
      );

      handle.dispose();
    });
  });
}

/// Mock clip manager notifier for testing
class _MockClipManagerNotifier extends ClipManagerNotifier {
  _MockClipManagerNotifier(
    this._clips, {
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) : _maxOutputDuration = maxOutputDuration;

  final List<DivineVideoClip> _clips;
  final Duration _maxOutputDuration;

  @override
  ClipManagerState build() =>
      ClipManagerState(clips: _clips, maxOutputDuration: _maxOutputDuration);
}

/// Mock video editor notifier for testing
class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._state);

  final VideoEditorProviderState _state;

  @override
  VideoEditorProviderState build() => _state;
}

class _CoverRecordingNotifier extends _MockVideoEditorNotifier {
  _CoverRecordingNotifier(super._state);

  final covers = <(int, Duration)>[];

  @override
  void updateSeriesPartCover(int index, Duration timestamp) =>
      covers.add((index, timestamp));
}
