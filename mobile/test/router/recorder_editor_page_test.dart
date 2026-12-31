import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/providers/recorder_start_frame_provider.dart';
import 'package:openvine/router/fade_upwards_page.dart';
import 'package:openvine/router/recorder_editor_page.dart';
import 'package:openvine/router/steady_simulation.dart';
import 'package:openvine/utils/await_push_transition.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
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
    late ValueNotifier<bool> reduceMotion;
    late ValueNotifier<bool> hasVideo;

    setUp(() {
      reduceMotion = ValueNotifier(false);
      hasVideo = ValueNotifier(true);
    });
    tearDown(() {
      reduceMotion.dispose();
      hasVideo.dispose();
    });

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
      bool overAnotherPage = false,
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
        initialLocation: overAnotherPage ? '/elsewhere' : '/recorder',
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
              child: _Editor(hasVideo: hasVideo),
            ),
          ),
          GoRoute(
            path: '/elsewhere',
            builder: (_, _) => const Text('elsewhere'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => ValueListenableBuilder<bool>(
            valueListenable: reduceMotion,
            builder: (context, reduceMotion, _) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(disableAnimations: reduceMotion),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (overAnotherPage) {
        unawaited(router.push<void>('/recorder'));
        await tester.pumpAndSettle();
      }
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
      /// Opens the editor and waits until only its own video shows.
      Future<void> openAndSettle(
        WidgetTester tester, {
        bool hasButton = true,
        bool overAnotherPage = false,
      }) async {
        await openEditor(
          tester,
          hasButton: hasButton,
          overAnotherPage: overAnotherPage,
        );
        await tester.pumpAndSettle();
        expect(picture, findsNothing);
      }

      testWidgets('shrinks the video back to the clip button', (tester) async {
        await openAndSettle(tester);

        router.pop();
        await tester.pump();
        expect(tester.getRect(picture), rectMoreOrLessEquals(_video));
        expect(editorOpacity(tester), equals(0));
        expect(opacityOf(tester, picture), equals(1));

        var width = _video.width;
        for (var i = 0; i < 11; i++) {
          await tester.pump(_frame);
          final next = tester.getRect(picture).width;
          expect(next, lessThan(width));
          width = next;
        }
        expect(arrival(tester), equals(0));

        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        expect(
          tester.getRect(picture),
          rectMoreOrLessEquals(_button, epsilon: 40),
        );
        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
        expect(find.byType(_Recorder), findsOneWidget);
      });

      testWidgets('does so when the app goes back to the recorder', (
        tester,
      ) async {
        await openAndSettle(tester);

        // Closes the editor in the middle of a build.
        router.go('/recorder');
        await tester.pump();
        await tester.pump();
        expect(tester.getRect(picture).width, greaterThan(_button.width));
        expect(opacityOf(tester, picture), equals(1));

        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
        expect(find.byType(_Recorder), findsOneWidget);
      });

      testWidgets('starts where the video was, though it is discarded', (
        tester,
      ) async {
        await openAndSettle(tester);

        hasVideo.value = false;
        router.pop();
        await tester.pump();

        expect(find.text('video'), findsNothing);
        expect(tester.getRect(picture), rectMoreOrLessEquals(_video));
        await tester.pump(_frame);
        expect(tester.getRect(picture).width, greaterThan(_button.width * 2));
        await tester.pumpAndSettle();
      });

      testWidgets("fades the video into the button's own picture", (
        tester,
      ) async {
        await openAndSettle(tester);
        router.pop();
        await tester.pump();

        final opacities = <double>[];
        while (picture.evaluate().isNotEmpty) {
          opacities.add(opacityOf(tester, picture));
          await tester.pump(_frame);
        }

        expect(opacities.first, equals(1));
        expect(opacities[opacities.length ~/ 2], equals(1));
        expect(opacities.last, lessThan(0.5));
      });

      testWidgets('takes the controls over the video away at once', (
        tester,
      ) async {
        final controls = find.text('controls');
        await openAndSettle(tester);
        expect(opacityOf(tester, controls), equals(1));

        router.pop();
        await tester.pump();
        await tester.pump(RecorderEditorFlight.controlsLeaveDuration);
        await tester.pump(_frame);
        expect(opacityOf(tester, controls), equals(0));
        await tester.pumpAndSettle();
      });

      testWidgets('starts at the video however long the first frame takes', (
        tester,
      ) async {
        await openAndSettle(tester);
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(routeAnimation(tester).value, greaterThan(0.8));
        await tester.pumpAndSettle();
      });

      testWidgets('flies the opening picture back when closed before the '
          'video is ready', (tester) async {
        final startFrame = Completer<Uint8List?>();
        await openEditor(tester, startFrame: startFrame.future);
        await pumpUntilLanded(tester);
        await tester.pump(_frame);
        expect(picture, findsOneWidget);

        router.pop();
        await tester.pump();
        // Ready only now, which would have started the fade.
        startFrame.complete(null);
        await tester.pump(_frame);
        await tester.pump(_frame);

        expect(flyingImage(tester), isA<FileImage>());
        expect(opacityOf(tester, picture), equals(1));
        expect(tester.getRect(picture).width, lessThan(_video.width));
        expect(editorOpacity(tester), equals(0));
        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
      });

      testWidgets('keeps flying back when closed while the picture fades '
          'into the video', (tester) async {
        await openEditor(tester);
        await pumpUntilLanded(tester);
        await tester.pump(_frame);
        // The picture has started to fade into the video.
        expect(opacityOf(tester, picture), inExclusiveRange(0, 1));

        router.pop();
        await tester.pump();
        // Past the end of that fade, which no longer ends the flight.
        await tester.pump(RecorderEditorFlight.handOverDuration);

        expect(picture, findsOneWidget);
        expect(editorOpacity(tester), equals(0));
        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
      });

      Future<void> expectFadesOut(WidgetTester tester) async {
        await tester.pump();
        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        await tester.pump(_frame * 2);
        expect(picture, findsNothing);
        expect(editorOpacity(tester), inExclusiveRange(0, 1));

        await tester.pumpAndSettle();
        expect(find.byType(_Editor), findsNothing);
      }

      testWidgets('only fades the editor out without a button', (tester) async {
        await openAndSettle(tester, hasButton: false);
        router.pop();
        await expectFadesOut(tester);
      });

      testWidgets('only fades the editor out when less motion is asked for '
          'meanwhile', (tester) async {
        await openAndSettle(tester);
        reduceMotion.value = true;
        await tester.pump();
        router.pop();
        await expectFadesOut(tester);
      });

      testWidgets('only fades the editor out when the recorder goes with it', (
        tester,
      ) async {
        await openAndSettle(tester, overAnotherPage: true);
        router.go('/elsewhere');
        await expectFadesOut(tester);
        expect(find.text('elsewhere'), findsOneWidget);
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
  const _Editor({required this.hasVideo});

  final ValueListenable<bool> hasVideo;

  @override
  Widget build(BuildContext context) => EditorMetadataFlightHost(
    child: Stack(
      fit: StackFit.expand,
      children: [
        EditorMetadataFlightRegion(
          child: ValueListenableBuilder<bool>(
            valueListenable: hasVideo,
            builder: (_, hasVideo, video) =>
                hasVideo ? video! : const SizedBox.expand(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final geometry = VideoEditorCanvasGeometry(
                  bodySize: constraints.biggest,
                  originalAspectRatio: 9 / 16,
                );
                return RecorderEditorLandingTarget(
                  geometry: geometry,
                  child: EditorMetadataCanvasTarget(
                    geometry: geometry,
                    child: const RecorderEditorVideoPart(
                      child: Center(child: Text('video')),
                    ),
                  ),
                );
              },
            ),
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
    ),
  );
}
