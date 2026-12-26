import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/divine_clip_transition.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/transition_shader_preview.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);
const _green = Color(0xFF00FF00);

/// A picture of one [color] in a file in [directory].
Future<String> _frame(Directory directory, String name, Color color) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawColor(color, BlendMode.src);
  final image = await recorder.endRecording().toImage(8, 16);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  final file = File('${directory.path}/$name.png');
  await file.writeAsBytes(Uint8List.sublistView(png!));
  return file.path;
}

void main() {
  group(TransitionShaderPreview, () {
    final boundary = GlobalKey();

    // Any test before this one, in any file, may have loaded the shaders.
    setUp(TransitionShaderPreview.resetForTesting);

    Future<void> pump(
      WidgetTester tester, {
      required double progress,
      DivineClipTransition transition = DivineClipTransition.ink,
      String? from,
      String? to,
    }) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: RepaintBoundary(
            key: boundary,
            child: SizedBox(
              width: 36,
              height: 64,
              child: TransitionShaderPreview(
                transition: transition,
                progress: progress,
                from: (path: from, fallback: const [_green, _green]),
                to: (path: to, fallback: const [_green, _green]),
                placeholder: const Text('loading'),
              ),
            ),
          ),
        ),
      ),
    );

    /// Lets the shader and the frames load, which take real time.
    Future<void> load(WidgetTester tester, bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
      }
      expect(done(), isTrue);
    }

    bool drawn() => find.byType(CustomPaint).evaluate().isNotEmpty;

    /// The colour in the middle of what is drawn.
    Future<Color> middle(WidgetTester tester) async => (await tester.runAsync(
      () async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = (await image.toByteData())!;
        final at = (image.height ~/ 2 * image.width + image.width ~/ 2) * 4;
        image.dispose();
        return Color.fromARGB(
          255,
          bytes.getUint8(at),
          bytes.getUint8(at + 1),
          bytes.getUint8(at + 2),
        );
      },
    ))!;

    testWidgets('shows its placeholder until the shader is there', (
      tester,
    ) async {
      await pump(tester, progress: 0);
      expect(find.text('loading'), findsOneWidget);

      await load(tester, drawn);
      expect(find.text('loading'), findsNothing);
    });

    for (final transition in DivineClipTransition.values) {
      testWidgets(
        'runs the ${transition.name} transition from the first frame into the '
        'second',
        (tester) async {
          final directory = Directory.systemTemp.createTempSync('transition');
          addTearDown(() => directory.deleteSync(recursive: true));
          late String from;
          late String to;
          await tester.runAsync(() async {
            from = await _frame(directory, 'from', _red);
            to = await _frame(directory, 'to', _blue);
            // In the image cache, where the preview finds them at once.
            for (final path in [from, to]) {
              final loaded = Completer<void>();
              FileImage(File(path))
                  .resolve(ImageConfiguration.empty)
                  .addListener(
                    ImageStreamListener((info, _) {
                      info.dispose();
                      if (!loaded.isCompleted) loaded.complete();
                    }),
                  );
              await loaded.future;
            }
          });

          await pump(
            tester,
            transition: transition,
            progress: 0,
            from: from,
            to: to,
          );
          await load(tester, drawn);
          expect(await middle(tester), _red);

          await pump(
            tester,
            transition: transition,
            progress: 1,
            from: from,
            to: to,
          );
          expect(await middle(tester), _blue);
        },
      );
    }

    testWidgets('draws the fallback for a frame there is no picture of', (
      tester,
    ) async {
      await pump(tester, progress: 0, from: '/no/such/frame.png');
      await load(tester, drawn);

      expect(await middle(tester), _green);
    });
  });
}
