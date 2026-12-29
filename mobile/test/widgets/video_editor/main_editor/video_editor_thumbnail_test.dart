import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_recorder/loop_start_frame/loop_start_frame_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_thumbnail.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  group('renders', () {
    testWidgets('VideoEditorThumbnail renders safely with no clips', (
      tester,
    ) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoEditorThumbnail(contentSize: Size(120, 120)),
            ),
          ),
        ),
      );

      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.byType(Image), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('bounds the thumbnail decode to the content height', (
      tester,
    ) async {
      const contentSize = Size(90, 160);
      final thumbnailPath = '${Directory.systemTemp.path}/editor_thumbnail.png';
      final clip = DivineVideoClip(
        id: 'clip_thumbnail_test',
        video: EditorVideo.file('/path/to/video.mp4'),
        duration: const Duration(seconds: 2),
        recordedAt: DateTime(2026),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
        thumbnailPath: thumbnailPath,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clipManagerProvider.overrideWith(
              () => _TestClipManagerNotifier([clip]),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: VideoEditorThumbnail(contentSize: contentSize),
            ),
          ),
        ),
      );

      // The decode is bounded to the same height (in device pixels) the
      // stop-motion player asks for, so the two share one image-cache entry
      // rather than decoding the raw camera still twice. Asserting on the
      // ResizeImage pins both the bound and the cache key the sharing needs.
      final image = tester.widget<Image>(find.byType(Image)).image;
      expect(
        image,
        isA<ResizeImage>()
            .having(
              (r) => r.height,
              'height',
              (contentSize.height * tester.view.devicePixelRatio).round(),
            )
            .having((r) => r.width, 'width', isNull)
            .having(
              (r) => r.imageProvider,
              'imageProvider',
              isA<FileImage>().having(
                (f) => f.file.path,
                'path',
                thumbnailPath,
              ),
            ),
      );
    });
  });

  group('the frame the video starts on', () {
    const thumbnailPath = '/path/to/thumbnail.jpg';

    DivineVideoClip videoClip({Duration trimStart = Duration.zero}) =>
        DivineVideoClip(
          id: 'clip',
          video: EditorVideo.file('/path/to/video.mp4'),
          duration: const Duration(seconds: 2),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: thumbnailPath,
          trimStart: trimStart,
        );

    /// Shows the picture for [clip] in an editor that opened on [openedOn].
    Future<void> pumpThumbnail(
      WidgetTester tester, {
      required DivineVideoClip clip,
      required Future<Uint8List?> Function() extractFrame,
      DivineVideoClip? openedOn,
    }) => tester.pumpWidget(
      ProviderScope(
        overrides: [
          clipManagerProvider.overrideWith(
            () => _TestClipManagerNotifier([clip]),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider(
            create: (_) => LoopStartFrameCubit(
              clip: openedOn ?? clip,
              frameExtractor: (_) => extractFrame(),
            ),
            child: const Scaffold(
              body: VideoEditorThumbnail(contentSize: Size(90, 160)),
            ),
          ),
        ),
      ),
    );

    /// What the pictures on screen are read from: a file's path or the bytes.
    List<Object> shownSources(WidgetTester tester) => [
      for (final image in tester.widgetList<Image>(find.byType(Image)))
        switch ((image.image as ResizeImage).imageProvider) {
          FileImage(:final file) => file.path,
          MemoryImage(:final bytes) => bytes,
          final other => other,
        },
    ];

    testWidgets('shows alone, with no thumbnail before it', (tester) async {
      final extraction = Completer<Uint8List?>();
      await pumpThumbnail(
        tester,
        clip: videoClip(),
        extractFrame: () => extraction.future,
      );
      expect(shownSources(tester), isEmpty);

      extraction.complete(_pngPixel);
      await tester.pump();
      await tester.pump();
      expect(shownSources(tester), [_pngPixel]);
    });

    testWidgets('gives way to the thumbnail when there is none', (
      tester,
    ) async {
      await pumpThumbnail(
        tester,
        clip: videoClip(),
        extractFrame: () async => null,
      );
      await tester.pump();
      await tester.pump();

      expect(shownSources(tester), [thumbnailPath]);
    });

    testWidgets('gives way to the thumbnail when it cannot be decoded', (
      tester,
    ) async {
      await pumpThumbnail(
        tester,
        clip: videoClip(),
        extractFrame: () async => Uint8List.fromList(const [0]),
      );
      await tester.pump();
      await tester.runAsync(pumpEventQueue);
      await tester.pump();

      expect(shownSources(tester), contains(thumbnailPath));
      expect(tester.takeException(), isNull);
    });

    testWidgets('is not shown for a clip trimmed since the editor opened', (
      tester,
    ) async {
      await pumpThumbnail(
        tester,
        clip: videoClip(trimStart: const Duration(milliseconds: 500)),
        openedOn: videoClip(),
        extractFrame: () async => _pngPixel,
      );
      await tester.pump();
      await tester.pump();

      expect(shownSources(tester), [thumbnailPath]);
    });

    testWidgets('is not extracted for a stop motion', (tester) async {
      var extractions = 0;
      await pumpThumbnail(
        tester,
        clip: DivineVideoClip(
          id: 'stop_motion',
          duration: const Duration(seconds: 1),
          recordedAt: DateTime(2026),
          targetAspectRatio: .vertical,
          originalAspectRatio: 9 / 16,
          thumbnailPath: thumbnailPath,
          stopMotionFrames: const [
            StopMotionClipFrame(
              path: thumbnailPath,
              duration: Duration(seconds: 1),
            ),
          ],
        ),
        extractFrame: () async {
          extractions++;
          return _pngPixel;
        },
      );
      await tester.pump();

      expect(extractions, 0);
      expect(shownSources(tester), [thumbnailPath]);
    });
  });
}

class _TestClipManagerNotifier extends ClipManagerNotifier {
  _TestClipManagerNotifier(this._initialClips);

  final List<DivineVideoClip> _initialClips;

  @override
  ClipManagerState build() => ClipManagerState(clips: _initialClips);
}

/// A PNG of one transparent pixel.
final Uint8List _pngPixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);
