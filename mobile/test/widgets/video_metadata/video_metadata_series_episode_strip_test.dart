import 'dart:typed_data';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_episode_strip.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _ClipManager extends ClipManagerNotifier {
  _ClipManager(this._state);

  final ClipManagerState _state;

  @override
  ClipManagerState build() => _state;
}

class _VideoEditor extends VideoEditorNotifier {
  _VideoEditor(this._state);

  final VideoEditorProviderState _state;

  @override
  VideoEditorProviderState build() => _state;
}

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
  group(VideoMetadataSeriesEpisodeStrip, () {
    late VideoSeriesPartsCubit cubit;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final windows = videoSeriesPartWindows(const Duration(seconds: 15));

    setUp(() {
      cubit = VideoSeriesPartsCubit(readFrame: (_, _) async => _coverPng);
    });

    tearDown(() => cubit.close());

    Future<void> pumpStrip(
      WidgetTester tester, {
      VideoEditorProviderState? editorState,
    }) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          clipManagerProvider.overrideWith(
            () => _ClipManager(ClipManagerState()),
          ),
          videoEditorProvider.overrideWith(
            () => _VideoEditor(editorState ?? VideoEditorProviderState()),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: VideoMetadataSeriesEpisodeStrip(
                plan: VideoSeriesPartPlan(windows: windows),
              ),
            ),
          ),
        ),
      ),
    );

    Finder thumb(String episode) => find.ancestor(
      of: find.text(episode),
      matching: find.byType(DivineEpisodeThumb),
    );

    group('renders', () {
      testWidgets('a thumbnail per episode without a progress bar', (
        tester,
      ) async {
        await pumpStrip(tester);

        expect(windows, hasLength(3));
        for (final episode in ['1', '2', '3']) {
          expect(thumb(episode), findsOneWidget);
        }
        expect(
          tester
              .widgetList<DivineEpisodeThumb>(find.byType(DivineEpisodeThumb))
              .map((thumb) => thumb.showsProgress),
          everyElement(isFalse),
        );
      });

      testWidgets('which episode is open and where it sits', (tester) async {
        await pumpStrip(tester);

        expect(
          tester.widget<DivineEpisodeThumb>(thumb('1')).status,
          DivineEpisodeThumbStatus.current,
        );
        expect(
          find.text(
            '${l10n.videoMetadataSeriesEpisodeLabel('1', '3')} · 0:00–0:06',
            findRichText: true,
          ),
          findsOneWidget,
        );
      });

      testWidgets("the first episode's cover from the video's thumbnail", (
        tester,
      ) async {
        await pumpStrip(
          tester,
          editorState: VideoEditorProviderState(
            finalRenderedClip: DivineVideoClip(
              id: 'render',
              video: EditorVideo.file('render.mp4'),
              duration: const Duration(seconds: 15),
              recordedAt: DateTime(2025),
              targetAspectRatio: models.AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
              thumbnailPath: 'cover.jpg',
            ),
          ),
        );

        expect(
          find.descendant(
            of: thumb('1'),
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is ClipThumbnailImage && widget.path == 'cover.jpg',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets("a later episode's cover once its frame is read", (
        tester,
      ) async {
        await pumpStrip(tester);
        Finder cover() => find.descendant(
          of: thumb('2'),
          matching: find.byType(Image),
        );
        expect(cover(), findsNothing);

        await cubit.loadCover(
          index: 1,
          videoPath: 'render.mp4',
          timestamp: const Duration(seconds: 7),
        );
        await tester.pump();

        expect(cover(), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('opens the tapped episode', (tester) async {
        await pumpStrip(tester);

        await tester.tap(thumb('3'));
        await tester.pump();

        expect(cubit.state.activeIndex, equals(2));
        expect(
          find.text(
            '${l10n.videoMetadataSeriesEpisodeLabel('3', '3')} · 0:12–0:15',
            findRichText: true,
          ),
          findsOneWidget,
        );
      });
    });

    group('semantics', () {
      testWidgets('names each episode and marks the open one', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpStrip(tester);

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              l10n.videoMetadataSeriesEpisodeLabel('1', '3'),
            ),
          ),
          isSemantics(
            label: l10n.videoMetadataSeriesEpisodeLabel('1', '3'),
            isSelected: true,
          ),
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              l10n.videoMetadataSeriesEpisodeLabel('2', '3'),
            ),
          ),
          isSemantics(
            label: l10n.videoMetadataSeriesEpisodeLabel('2', '3'),
            isButton: true,
            hasTapAction: true,
          ),
        );
        semantics.dispose();
      });
    });
  });

  group('videoSeriesPartPlanOf', () {
    testWidgets('cuts the render where the user cut the series', (
      tester,
    ) async {
      late List<VideoSeriesPartWindow> windows;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _ClipManager(
                ClipManagerState(
                  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                  seriesCuts: const [Duration(seconds: 4)],
                ),
              ),
            ),
            videoEditorProvider.overrideWith(
              () => _VideoEditor(
                VideoEditorProviderState(
                  finalRenderedClip: DivineVideoClip(
                    id: 'render',
                    video: EditorVideo.file('render.mp4'),
                    duration: const Duration(seconds: 15),
                    recordedAt: DateTime(2025),
                    targetAspectRatio: models.AspectRatio.vertical,
                    originalAspectRatio: 9 / 16,
                  ),
                ),
              ),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              windows = videoSeriesPartPlanOf(ref).windows;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(
        windows.map((window) => window.start),
        equals(const [
          Duration.zero,
          Duration(seconds: 4),
          Duration(seconds: 10),
        ]),
      );
    });

    testWidgets('cuts the length the clips render to while they render', (
      tester,
    ) async {
      DivineVideoClip clip(String id, int seconds) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('$id.mp4'),
        duration: Duration(seconds: seconds),
        recordedAt: DateTime(2025),
        targetAspectRatio: models.AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );
      late List<VideoSeriesPartWindow> windows;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _ClipManager(
                ClipManagerState(
                  clips: [clip('a', 8), clip('b', 7)],
                  maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
                  seriesCuts: const [Duration(seconds: 4)],
                ),
              ),
            ),
            videoEditorProvider.overrideWith(
              () => _VideoEditor(VideoEditorProviderState()),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              windows = videoSeriesPartPlanOf(ref).windows;
              return const SizedBox();
            },
          ),
        ),
      );

      expect(
        windows,
        equals(const [
          VideoSeriesPartWindow(
            start: Duration.zero,
            end: Duration(seconds: 4),
          ),
          VideoSeriesPartWindow(
            start: Duration(seconds: 4),
            end: Duration(seconds: 10),
          ),
          VideoSeriesPartWindow(
            start: Duration(seconds: 10),
            end: Duration(seconds: 15),
          ),
        ]),
      );
    });
  });
}
