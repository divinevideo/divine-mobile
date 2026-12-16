// ABOUTME: Guards the consumed crop editor's completion across teardown.
// ABOUTME: Uses generated media and controlled reads, adapted from upstream PR #933.
@Timeout(Duration(seconds: 30))
library;

import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pro_image_editor/core/models/multi_threading/thread_capture_model.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_image_editor/shared/services/content_recorder/controllers/content_recorder_controller.dart';

import '../../helpers/test_provider_overrides.dart';

class _SyntheticRecorder extends ContentRecorderController {
  _SyntheticRecorder(this._captureResult)
    : super(
        configs: const ImageGenerationConfigs(),
        isVideoEditor: false,
        ignoreGeneration: true,
      );

  final Future<Uint8List> Function() _captureResult;

  @override
  Future<Uint8List?> captureFinalScreenshot({
    required ImageInfos imageInfos,
    required ThreadCaptureState? backgroundScreenshot,
    Widget? widget,
    BuildContext? context,
    Uint8List? originalImageBytes,
    Size? targetSize,
  }) => _captureResult();
}

class _HeldImage extends EditorImage {
  _HeldImage(Uint8List bytes) : super(byteArray: bytes);

  Completer<Uint8List>? heldRead;
  final readStarted = Completer<void>.sync();

  @override
  Future<Uint8List> safeByteArray([BuildContext? context]) {
    final held = heldRead;
    if (held == null) return super.safeByteArray(context);
    if (!readStarted.isCompleted) readStarted.complete();
    return held.future;
  }
}

// Factory constructors need an adapter to install the instrumented state.
class _CropEditor extends StatefulWidget implements CropRotateEditor {
  const _CropEditor({
    required this.editorImage,
    required this.initConfigs,
    this.holdImageInfos = false,
    super.key,
  });

  /// Holds back the image infos `initState` decodes, as a slow decode on a
  /// loaded runner does, so only the decode after the first resize sizes the
  /// image (#12129).
  final bool holdImageInfos;

  @override
  final EditorImage editorImage;

  @override
  final CropRotateEditorInitConfigs initConfigs;

  @override
  ProVideoController? get videoController => null;

  @override
  State<CropRotateEditor> createState() => _ObservedCropState();
}

class _ObservedCropState extends CropRotateEditorState {
  bool _buildingParameters = false;
  // This SDK retains State.widget after disposal, so count late reads rather
  // than pretending to reproduce the production null-check exception.
  int lateSettingsReads = 0;

  @override
  Future<CompleteParameters> getCompleteParameters({
    required Uint8List imageBytes,
  }) async {
    _buildingParameters = true;
    try {
      return await super.getCompleteParameters(imageBytes: imageBytes);
    } finally {
      _buildingParameters = false;
    }
  }

  // Both are protected, so a subclass reads them for the test.
  double get fitScale => scaleAnimation.value;
  Size get cropSize => cropRect.size;

  @override
  void takeScreenshot() {} // Background rasterization is not under test.

  @override
  Future<void> setImageInfos({
    TransformConfigs? activeHistory,
    bool? forceUpdate,
  }) async {
    if ((widget as _CropEditor).holdImageInfos) {
      await Completer<void>().future;
    }
    return super.setImageInfos(
      activeHistory: activeHistory,
      forceUpdate: forceUpdate,
    );
  }

  @override
  CropRotateEditorInitConfigs get initConfigs {
    if (!mounted && _buildingParameters) {
      lateSettingsReads++;
    }
    return super.initConfigs;
  }
}

void main() {
  group('crop complete parameters lifecycle', () {
    late Uint8List png;

    setUpAll(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawColor(const ui.Color(0xFF336699), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(16, 16);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      png = bytes!.buffer.asUint8List();
      image.dispose();
      picture.dispose();
    });

    Future<_ObservedCropState> pumpEditor(
      WidgetTester tester,
      _HeldImage image, {
      Future<void> Function(CompleteParameters)? onComplete,
      Future<void> Function(Uint8List)? onImageComplete,
      VoidCallback? onClose,
      VoidCallback? onDone,
      CropRotateEditorDone? onHostDone,
      VoidCallback? onUpdate,
      bool convertToUint8List = true,
      bool provideImageInfos = false,
      bool holdImageInfos = false,
      List<List<double>> filters = const [],
      List<TuneAdjustmentMatrix> tuneAdjustments = const [],
      List<Layer> layers = const [],
    }) async {
      final key = GlobalKey<_ObservedCropState>();
      var ready = false;
      final editorWidget = _CropEditor(
        key: key,
        holdImageInfos: holdImageInfos,
        editorImage: image,
        initConfigs: CropRotateEditorInitConfigs(
          theme: ThemeData.dark(),
          appliedBlurFactor: 2,
          appliedFilters: filters,
          appliedTuneAdjustments: tuneAdjustments,
          layers: layers,
          convertToUint8List: convertToUint8List,
          mainImageSize: convertToUint8List ? null : const Size(16, 16),
          mainBodySize: convertToUint8List ? null : const Size(800, 600),
          onDone: onHostDone,
          enablePopWhenDone: false,
          configs: ProImageEditorConfigs(
            imageGeneration: const ImageGenerationConfigs(
              enableBackgroundGeneration: false,
              enableIsolateGeneration: false,
            ),
            cropRotateEditor: CropRotateEditorConfigs(
              enableProvideImageInfos: provideImageInfos,
              showLayers: false,
              animationDuration: Duration.zero,
              fadeInOutsideCropAreaAnimationDuration: Duration.zero,
            ),
          ),
          callbacks: ProImageEditorCallbacks(
            onCompleteWithParameters: onComplete,
            onImageEditingComplete: onImageComplete,
            onCloseEditor: (_) => onClose?.call(),
            cropRotateEditorCallbacks: CropRotateEditorCallbacks(
              onUpdateUI: () {
                ready = true;
                onUpdate?.call();
              },
              onDone: onDone,
            ),
          ),
        ),
      );
      await tester.pumpWidget(
        testMaterialApp(home: editorWidget),
      );
      if (convertToUint8List) {
        for (
          var i = 0;
          i < 50 && (!ready || key.currentState?.imageInfos == null);
          i++
        ) {
          await tester.runAsync(pumpEventQueue);
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(ready, isTrue);
        expect(key.currentState!.imageInfos, isNotNull);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final editor = key.currentState!;
      editor.history
        ..clear()
        ..add(TransformConfigs.empty());
      editor.screenshotHistoryPosition = 0;
      return editor;
    }

    testWidgets('returns the configured blur while mounted', (tester) async {
      final image = _HeldImage(png);
      final editor = await pumpEditor(tester, image);
      final parameters = await tester.runAsync(
        () => editor.getCompleteParameters(imageBytes: png),
      );
      expect(parameters, isNotNull);
      expect(parameters!.blur, 2);
      expect(editor.lateSettingsReads, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('fits the image when the first decode is slow', (
      tester,
    ) async {
      // A timer after the decode fits the crop; on a slow runner it ran
      // before any frame laid the image out, scaled it to infinity and
      // failed the semantics pass (#12129).
      final editor = await pumpEditor(
        tester,
        _HeldImage(png),
        holdImageInfos: true,
      );
      expect(editor.fitScale.isFinite, isTrue);
      expect(
        editor.cropSize,
        within<Size>(
          distance: 0.01,
          from: tester.getSize(find.byType(FilteredWidget)),
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets(
      'finishes with captured settings after removal during an image read',
      (tester) async {
        final image = _HeldImage(png);
        final filter = List<double>.generate(
          20,
          (index) => index % 6 == 0 ? 1 : 0,
        )..[4] = 10;
        final tune = List<double>.generate(
          20,
          (index) => index % 6 == 0 ? 1 : 0,
        )..[9] = 7;
        final filters = [filter];
        final layers = <Layer>[EmojiLayer(emoji: '🟢')];
        final editor = await pumpEditor(
          tester,
          image,
          filters: filters,
          tuneAdjustments: [
            TuneAdjustmentMatrix(id: 'brightness', value: 0.2, matrix: tune),
          ],
          layers: layers,
        );
        final read = Completer<Uint8List>.sync();
        image.heldRead = read;
        late Future<CompleteParameters> parameters;
        late Future<void> completed;
        await tester.runAsync(() async {
          parameters = editor.getCompleteParameters(imageBytes: png);
          // Observe errors before releasing the held read.
          completed = expectLater(parameters, completes);
          await image.readStarted.future;
        });
        await tester.pumpWidget(const SizedBox.shrink());
        expect(editor.mounted, isFalse);
        await tester.runAsync(() async {
          read.complete(png);
          await completed;
          final result = await parameters;
          expect(result.blur, 2);
          expect(result.matrixFilterList, filters);
          expect(result.matrixTuneAdjustmentsList, [tune]);
          expect(result.layers, same(layers));
          expect(editor.lateSettingsReads, 0);
        });
      },
    );

    for (final removeDuringRead in [false, true]) {
      testWidgets(
        removeDuringRead
            ? 'Done stops callbacks after removal'
            : 'Done delivers callbacks while mounted',
        (tester) async {
          final image = _HeldImage(png);
          var completions = 0;
          var closes = 0;
          var doneNotifications = 0;
          var imageCompletions = 0;
          final read = Completer<Uint8List>.sync();
          final editor = await pumpEditor(
            tester,
            image,
            onComplete: (_) async => completions++,
            onClose: () => closes++,
            onDone: () => doneNotifications++,
            onImageComplete: (_) async {
              imageCompletions++;
              image.heldRead = read;
            },
          );
          final originalRecorder = editor.screenshotCtrl;
          addTearDown(originalRecorder.destroy);
          editor.screenshotCtrl = _SyntheticRecorder(() async => png);
          late Future<void> done;
          await tester.runAsync(() async {
            done = editor.done();
            final reachedRead = await Future.any([
              image.readStarted.future.then((_) => true),
              done.then((_) => false),
            ]);
            expect(reachedRead, isTrue);
          });
          expect(imageCompletions, 1);
          if (removeDuringRead) {
            await tester.pumpWidget(const SizedBox.shrink());
            expect(editor.mounted, isFalse);
          }
          await tester.runAsync(() async {
            read.complete(png);
            await done;
          });
          await tester.pumpWidget(const SizedBox.shrink());
          expect((
            completions,
            closes,
            doneNotifications,
          ), removeDuringRead ? (0, 0, 0) : (1, 1, 1));
        },
      );
    }

    testWidgets('Done clears the loading dialog without exporting when '
        'removed during screenshot capture', (tester) async {
      final image = _HeldImage(png);
      final captureStarted = Completer<void>.sync();
      final captureResult = Completer<Uint8List>.sync();
      var imageCompletions = 0;
      var closes = 0;
      final editor = await pumpEditor(
        tester,
        image,
        onImageComplete: (_) async => imageCompletions++,
        onClose: () => closes++,
      );
      final originalRecorder = editor.screenshotCtrl;
      addTearDown(originalRecorder.destroy);
      editor.screenshotCtrl = _SyntheticRecorder(() {
        captureStarted.complete();
        return captureResult.future;
      });
      final dialog = LoadingDialog.instance;
      addTearDown(() {
        if (dialog.hasActiveOverlay) dialog.hide();
      });
      late Future<void> done;
      await tester.runAsync(() async {
        done = editor.done();
        final reachedCapture = await Future.any([
          captureStarted.future.then((_) => true),
          done.then((_) => false),
        ]);
        expect(reachedCapture, isTrue);
      });
      expect(dialog.hasActiveOverlay, isTrue);
      await tester.pumpWidget(testMaterialApp(home: const SizedBox.shrink()));
      expect(editor.mounted, isFalse);
      expect(dialog.hasActiveOverlay, isTrue);

      await tester.runAsync(() async {
        captureResult.complete(png);
        await done;
      });

      expect(
        (imageCompletions, closes, dialog.hasActiveOverlay),
        (0, 0, false),
      );
      await tester.pumpAndSettle();
    });

    testWidgets('Done stops close and done notifications when removed during '
        'the completion callback', (tester) async {
      final image = _HeldImage(png);
      final callbackStarted = Completer<void>.sync();
      final releaseCallback = Completer<void>.sync();
      var closes = 0;
      var doneNotifications = 0;
      final editor = await pumpEditor(
        tester,
        image,
        onComplete: (_) {
          callbackStarted.complete();
          return releaseCallback.future;
        },
        onClose: () => closes++,
        onDone: () => doneNotifications++,
      );
      final originalRecorder = editor.screenshotCtrl;
      addTearDown(originalRecorder.destroy);
      editor.screenshotCtrl = _SyntheticRecorder(() async => png);
      late Future<void> done;
      await tester.runAsync(() async {
        done = editor.done();
        await callbackStarted.future;
      });
      await tester.pumpWidget(const SizedBox.shrink());
      expect(editor.mounted, isFalse);
      await tester.runAsync(() async {
        releaseCallback.complete();
        await done;
      });
      expect((closes, doneNotifications), (0, 0));
    });

    for (final removeDuringRead in [false, true]) {
      testWidgets(
        removeDuringRead
            ? 'transform-only Done stops after removal during the image read'
            : 'transform-only Done delivers callbacks while mounted',
        (tester) async {
          final image = _HeldImage(png);
          var hostCalls = 0;
          var doneNotifications = 0;
          var updates = 0;
          final editor = await pumpEditor(
            tester,
            image,
            convertToUint8List: false,
            provideImageInfos: true,
            onHostDone: (_, _, _) async => hostCalls++,
            onDone: () => doneNotifications++,
            onUpdate: () => updates++,
          );
          editor.imageInfos = null;
          final read = Completer<Uint8List>.sync();
          image.heldRead = read;
          late Future<void> done;
          await tester.runAsync(() async {
            done = editor.done();
            await image.readStarted.future;
          });
          expect(hostCalls, 0);
          updates = 0;
          if (removeDuringRead) {
            await tester.pumpWidget(const SizedBox.shrink());
            expect(editor.mounted, isFalse);
          }
          await tester.runAsync(() async {
            read.complete(png);
            await done;
          });
          await tester.pumpWidget(const SizedBox.shrink());
          expect((
            hostCalls,
            doneNotifications,
            updates,
          ), removeDuringRead ? (0, 0, 0) : (1, 1, 1));
        },
      );
    }

    for (final removeDuringCallback in [false, true]) {
      testWidgets(
        removeDuringCallback
            ? 'transform-only Done stops after removal during its host callback'
            : 'transform-only Done finishes an awaited host callback',
        (tester) async {
          final image = _HeldImage(png);
          final callbackStarted = Completer<void>.sync();
          final releaseCallback = Completer<void>.sync();
          var doneNotifications = 0;
          var updates = 0;
          final editor = await pumpEditor(
            tester,
            image,
            convertToUint8List: false,
            onHostDone: (_, _, _) {
              callbackStarted.complete();
              return releaseCallback.future;
            },
            onDone: () => doneNotifications++,
            onUpdate: () => updates++,
          );
          late Future<void> done;
          await tester.runAsync(() async {
            done = editor.done();
            await callbackStarted.future;
          });
          updates = 0;
          if (removeDuringCallback) {
            await tester.pumpWidget(const SizedBox.shrink());
            expect(editor.mounted, isFalse);
          }
          await tester.runAsync(() async {
            releaseCallback.complete();
            await done;
          });
          await tester.pumpWidget(const SizedBox.shrink());
          expect((
            doneNotifications,
            updates,
          ), removeDuringCallback ? (0, 0) : (1, 1));
        },
      );
    }
  });
}
