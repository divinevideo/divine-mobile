import 'dart:typed_data';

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
import 'package:openvine/widgets/video_metadata/video_metadata_series_part_tabs.dart';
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

void main() {
  group(VideoMetadataSeriesPartTabs, () {
    late VideoSeriesPartsCubit cubit;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final windows = videoSeriesPartWindows(const Duration(seconds: 15));

    setUp(() {
      cubit = VideoSeriesPartsCubit(readFrame: (_, _) async => Uint8List(0));
    });

    tearDown(() => cubit.close());

    Future<void> pumpTabs(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: VideoMetadataSeriesPartTabs(windows: windows),
          ),
        ),
      ),
    );

    testWidgets('shows a tab per part with its time range', (tester) async {
      await pumpTabs(tester);

      expect(windows, hasLength(3));
      for (var number = 1; number <= 3; number++) {
        expect(
          find.text(l10n.videoMetadataSeriesPartLabel('$number')),
          findsOneWidget,
        );
      }
      expect(find.text('00:06–00:12'), findsOneWidget);
    });

    testWidgets('opens the tapped part', (tester) async {
      await pumpTabs(tester);

      await tester.tap(find.text(l10n.videoMetadataSeriesPartLabel('3')));
      await tester.pump();

      expect(cubit.state.activeIndex, equals(2));
    });

    testWidgets('tells screen readers which part is open', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpTabs(tester);

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            l10n.videoMetadataSeriesPartSemanticLabel('1', '3'),
          ),
        ),
        isSemantics(
          label: l10n.videoMetadataSeriesPartSemanticLabel('1', '3'),
          value: '00:00–00:06',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });

  group(VideoMetadataSeriesPartsHint, () {
    testWidgets('says every part posts as its own video', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: VideoMetadataSeriesPartsHint()),
        ),
      );

      expect(find.text(l10n.videoMetadataSeriesPartsHint), findsOneWidget);
    });
  });

  group('videoSeriesPartWindowsOf', () {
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
              windows = videoSeriesPartWindowsOf(ref);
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
          Duration(milliseconds: 10300),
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
              windows = videoSeriesPartWindowsOf(ref);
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
            end: Duration(milliseconds: 10300),
          ),
          VideoSeriesPartWindow(
            start: Duration(milliseconds: 10300),
            end: Duration(seconds: 15),
          ),
        ]),
      );
    });
  });
}
