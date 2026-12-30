import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/router/fade_upwards_page.dart';
import 'package:openvine/router/recorder_editor_page.dart';
import 'package:openvine/utils/await_push_transition.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_clip_origin.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flight_transition.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_flying_picture.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_landing.dart';
import 'package:openvine/widgets/recorder_editor_flight/recorder_editor_opening.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

final Uint8List _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
  '60e6kgAAAABJRU5ErkJggg==',
);

const _frame = Duration(milliseconds: 16);

/// Where the button is on the 800 x 600 surface.
const _button = Rect.fromLTWH(16, 544, 36, 36);

/// Where a 9:16 video is shown on it.
const _video = Rect.fromLTWH(231.25, 0, 337.5, 600);

void main() {
  group(RecorderEditorPage, () {
    late RecorderEditorOpening opening;
    late GoRouter router;

    DivineVideoClip firstClip() => DivineVideoClip(
      id: 'first',
      video: EditorVideo.file('/first.mp4'),
      duration: const Duration(seconds: 2),
      recordedAt: DateTime(2026),
      targetAspectRatio: .vertical,
      originalAspectRatio: 9 / 16,
      thumbnailPath: '/first.jpg',
    );

    /// Opens the editor over a recorder with the button at [_button].
    Future<void> openEditor(
      WidgetTester tester, {
      Future<Uint8List?>? startFrame,
      bool hasButton = true,
      Future<void> Function()? beforePush,
      VoidCallback? afterFirstFrame,
    }) async {
      opening = RecorderEditorOpening(
        firstClip: firstClip(),
        startFrame: RecorderStartFrame(
          extract: (_) => startFrame ?? Future.value(),
        ),
      );
      // As the recorder has it ready before the tap, if it can.
      await tester.pump();
      router = GoRouter(
        initialLocation: '/recorder',
        routes: [
          GoRoute(
            path: '/recorder',
            pageBuilder: (_, state) =>
                fadeUpwardsPage(state: state, child: const _Recorder()),
          ),
          GoRoute(
            path: '/editor',
            name: 'editor',
            pageBuilder: (_, state) => recorderEditorPage(
              state: state,
              opening: opening,
              child: const _Editor(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      if (hasButton) {
        opening.origin = RecorderClipOrigin.find(
          tester.element(find.byType(_Recorder)),
        );
        expect(opening.origin, isNotNull);
      }
      await beforePush?.call();
      unawaited(router.push<void>('/editor'));
      // Routed, then the frame built offstage to measure heroes.
      await tester.pump();
      afterFirstFrame?.call();
      await tester.pump();
    }

    final picture = find.descendant(
      of: find.byType(RecorderEditorFlyingPicture),
      matching: find.byType(ClipRRect),
    );

    ImageProvider flyingImage(WidgetTester tester) =>
        (tester
                    .widget<Image>(
                      find.descendant(
                        of: picture,
                        matching: find.byType(Image),
                      ),
                    )
                    .image
                as ResizeImage)
            .imageProvider;

    /// How visible [widget] is through everything around it that fades.
    double opacityOf(WidgetTester tester, Finder widget) => [
      for (final fade in tester.widgetList<FadeTransition>(
        find.ancestor(of: widget, matching: find.byType(FadeTransition)),
      ))
        fade.opacity.value,
      for (final fade in tester.widgetList<Opacity>(
        find.ancestor(of: widget, matching: find.byType(Opacity)),
      ))
        fade.opacity,
    ].fold(1, (product, opacity) => product * opacity);

    double editorOpacity(WidgetTester tester) =>
        opacityOf(tester, find.text('video'));

    double arrival(WidgetTester tester) => double.parse(
      tester.widget<Text>(find.byKey(const ValueKey('arrival'))).data!,
    );

    Animation<double> routeAnimation(WidgetTester tester) =>
        ModalRoute.of(tester.element(find.byType(_Editor)))!.animation!;

    Future<void> pumpUntilLanded(WidgetTester tester) async {
      for (var i = 0; i < 100; i++) {
        if (routeAnimation(tester).isCompleted) return;
        await tester.pump(_frame);
      }
      fail('The editor never finished opening');
    }

    group('opening', () {
      testWidgets("flies the first clip's picture from the clip button to the "
          "editor's video", (tester) async {
        await openEditor(tester);
        expect(tester.getRect(picture), rectMoreOrLessEquals(_button));

        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        final onItsWay = tester.getRect(picture);
        expect(onItsWay.width, inExclusiveRange(_button.width, _video.width));
        expect(onItsWay.top, inExclusiveRange(_video.top, _button.top));

        await pumpUntilLanded(tester);
        expect(tester.getRect(picture), rectMoreOrLessEquals(_video));
      });

      testWidgets("hides the editor's video until the picture has landed", (
        tester,
      ) async {
        await openEditor(tester);
        expect(editorOpacity(tester), equals(0));

        await pumpUntilLanded(tester);
        await tester.pump();
        expect(editorOpacity(tester), equals(1));
        expect(picture, findsOneWidget);

        await tester.pumpAndSettle();
        expect(picture, findsNothing);
        expect(find.text('video').hitTestable(), findsOneWidget);
      });

      testWidgets('shows the controls over the video once it has landed', (
        tester,
      ) async {
        final controls = find.text('controls');
        await openEditor(tester);
        await tester.pump(_frame * 2);
        expect(opacityOf(tester, controls), equals(0));

        await pumpUntilLanded(tester);
        expect(opacityOf(tester, controls), equals(0));
        await tester.pumpAndSettle();
        expect(opacityOf(tester, controls), equals(1));
      });

      testWidgets('shows the picture at full strength from the first frame', (
        tester,
      ) async {
        await openEditor(tester);

        expect(opacityOf(tester, picture), equals(1));
        await tester.pumpAndSettle();
      });

      testWidgets('lets the parts around the video arrive by themselves', (
        tester,
      ) async {
        await openEditor(tester);
        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        expect(arrival(tester), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(arrival(tester), equals(1));
      });

      testWidgets('starts at the button however long the first frame takes', (
        tester,
      ) async {
        await openEditor(tester);

        await tester.pump(const Duration(seconds: 1));

        expect(
          routeAnimation(tester).value,
          moreOrLessEquals(
            SteadySimulation.maxStep *
                Duration.millisecondsPerSecond /
                RecorderEditorFlightTransition.openDuration.inMilliseconds,
          ),
        );
        await pumpUntilLanded(tester);
      });

      testWidgets('flies the frame the video starts on', (tester) async {
        await openEditor(tester, startFrame: Future.value(_png));

        expect(flyingImage(tester), isA<MemoryImage>());
        await tester.runAsync(tester.pumpAndSettle);
      });

      testWidgets('holds the picture the recorder had decoded, though the '
          'opening editor clears the image cache', (tester) async {
        final held = ImageStreamListener((_, _) {});
        late ImageStream stream;
        await openEditor(
          tester,
          startFrame: Future.value(_png),
          beforePush: () async {
            final recorder = tester.element(find.byType(_Recorder));
            final image = RecorderEditorOpening.sized(
              MemoryImage(_png),
              recorder,
            );
            stream = image.resolve(createLocalImageConfiguration(recorder))
              ..addListener(held);
            await tester.runAsync(() => precacheImage(image, recorder));
          },
          afterFirstFrame: () {
            stream.removeListener(held);
            imageCache.clear();
          },
        );
        await tester.pump(_frame);

        // Only a picture that is not decoded yet fades in.
        expect(
          find.descendant(of: picture, matching: find.byType(AnimatedOpacity)),
          findsNothing,
        );
        expect(
          tester
              .widget<RawImage>(
                find.descendant(of: picture, matching: find.byType(RawImage)),
              )
              .image,
          isNotNull,
        );
        await tester.runAsync(tester.pumpAndSettle);
      });

      testWidgets('never changes the picture on its way, nor hands over before '
          'the editor has its own', (tester) async {
        final startFrame = Completer<Uint8List?>();
        await openEditor(tester, startFrame: startFrame.future);
        expect(flyingImage(tester), isA<FileImage>());

        await pumpUntilLanded(tester);
        await tester.pump(const Duration(milliseconds: 300));
        expect(flyingImage(tester), isA<FileImage>());
        expect(opacityOf(tester, picture), equals(1));

        startFrame.complete(null);
        await tester.pumpAndSettle();
        expect(picture, findsNothing);
      });

      testWidgets('does not wait for that forever', (tester) async {
        await openEditor(tester, startFrame: Completer<Uint8List?>().future);
        await pumpUntilLanded(tester);

        await tester.pump(RecorderEditorFlightTransition.handOverLimit);
        await tester.pumpAndSettle();

        expect(picture, findsNothing);
      });

      testWidgets('only fades the editor in without a button', (tester) async {
        await openEditor(tester, hasButton: false);

        expect(picture, findsNothing);
        expect(editorOpacity(tester), equals(0));
        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        expect(editorOpacity(tester), inExclusiveRange(0, 1));
        expect(arrival(tester), equals(1));

        await tester.pumpAndSettle();
        expect(editorOpacity(tester), equals(1));
        expect(find.text('video').hitTestable(), findsOneWidget);
      });

      testWidgets('reports the recorder as covered, which releases the '
          'camera', (tester) async {
        await openEditor(tester);
        var isCovered = false;
        unawaited(
          awaitPushTransition(
            tester.element(find.byType(_Recorder, skipOffstage: false)),
          ).then((_) => isCovered = true),
        );
        await tester.pump(_frame);
        expect(isCovered, isFalse);

        await tester.pumpAndSettle();
        expect(isCovered, isTrue);
      });
    });

    group('closing', () {
      testWidgets('fades the editor out', (tester) async {
        await openEditor(tester);
        await tester.pumpAndSettle();

        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(picture, findsNothing);
        expect(routeAnimation(tester).status, AnimationStatus.reverse);
        expect(editorOpacity(tester), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
        expect(find.byType(_Recorder), findsOneWidget);
      });

      testWidgets('takes the video along while the picture still fades into '
          'it', (tester) async {
        await openEditor(tester);
        await pumpUntilLanded(tester);
        await tester.pump(_frame);
        expect(picture, findsOneWidget);

        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(picture, findsNothing);
        expect(editorOpacity(tester), inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
      });

      testWidgets('on the way flies the picture back', (tester) async {
        await openEditor(tester);
        for (var i = 0; i < 8; i++) {
          await tester.pump(_frame);
        }
        final widthWhenClosed = tester.getRect(picture).width;

        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
        expect(tester.getRect(picture).width, lessThan(widthWhenClosed));

        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
      });
    });

    testWidgets('carries the route name for the navigator observers', (
      tester,
    ) async {
      await openEditor(tester);
      await tester.pumpAndSettle();

      expect(
        ModalRoute.of(tester.element(find.byType(_Editor)))?.settings.name,
        equals('editor'),
      );
    });
  });

  group(SteadySimulation, () {
    test('follows the clock while frames are on time', () {
      final simulation = SteadySimulation(
        duration: const Duration(milliseconds: 100),
      );

      expect(simulation.x(0), equals(0));
      expect(simulation.x(0.02), moreOrLessEquals(0.2));
      expect(simulation.x(0.05), moreOrLessEquals(0.5));
      expect(simulation.isDone(0.05), isFalse);
    });

    test('slows down for a late frame, and still ends at one', () {
      final simulation = SteadySimulation(
        duration: const Duration(milliseconds: 100),
      );

      expect(simulation.x(1), moreOrLessEquals(1 / 3));
      expect(simulation.x(2), moreOrLessEquals(2 / 3));
      expect(simulation.isDone(2), isFalse);
      expect(simulation.x(3), moreOrLessEquals(1));
      expect(simulation.x(4), equals(1));
      expect(simulation.isDone(4), isTrue);
    });
  });
}

class _Recorder extends StatelessWidget {
  const _Recorder();

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      Positioned(
        left: 16,
        bottom: 20,
        child: RecorderClipPictureBoundary(
          borderRadius: BorderRadius.all(Radius.circular(14)),
          child: SizedBox.square(dimension: 36),
        ),
      ),
    ],
  );
}

class _Editor extends StatelessWidget {
  const _Editor();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      LayoutBuilder(
        builder: (context, constraints) => RecorderEditorLandingTarget(
          geometry: VideoEditorCanvasGeometry(
            bodySize: constraints.biggest,
            originalAspectRatio: 9 / 16,
          ),
          child: const Center(child: Text('video')),
        ),
      ),
      const RecorderEditorFlyingPicture(),
      const Align(
        alignment: Alignment.topCenter,
        child: RecorderEditorLandedReveal(child: Text('controls')),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: RecorderEditorArrivalBuilder(
          builder: (_, arrival, _) =>
              Text('$arrival', key: const ValueKey('arrival')),
        ),
      ),
    ],
  );
}
