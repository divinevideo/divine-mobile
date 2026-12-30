import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/editor_metadata_page.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight_host.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_canvas_fit.dart';

const _frame = Duration(milliseconds: 16);

/// Where a 9:16 video is shown on the 800 x 600 surface.
const _video = Rect.fromLTWH(231.25, 0, 337.5, 600);

/// Where the post details show its cover.
const _cover = Rect.fromLTWH(343.75, 64, 112.5, 200);

const _coverKey = ValueKey<String>('cover');

void main() {
  group(EditorMetadataPage, () {
    late GoRouter router;
    EditorMetadataFlight? flight;

    Future<void> pumpEditor(
      WidgetTester tester, {
      bool reduceMotion = false,
      TargetPlatform platform = TargetPlatform.android,
    }) async {
      flight = null;
      router = GoRouter(
        initialLocation: '/editor',
        routes: [
          GoRoute(path: '/editor', builder: (_, _) => const _Editor()),
          GoRoute(path: '/home', builder: (_, _) => const Text('home')),
          GoRoute(
            path: '/details',
            name: 'details',
            pageBuilder: (_, state) => editorMetadataPage(
              state: state,
              flight: state.extra! as EditorMetadataFlight,
              child: const _Details(),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: MaterialApp.router(
            theme: ThemeData(platform: platform),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    EditorMetadataFlightHostState host(WidgetTester tester) => tester.state(
      find.byType(EditorMetadataFlightHost, skipOffstage: false),
    );

    /// Leaves the editor for the post details, up to their first frame.
    Future<void> openDetails(WidgetTester tester) async {
      flight = host(tester).takeOff();
      expect(flight, isNotNull);
      unawaited(router.push<void>('/details', extra: flight));
      await tester.pump();
      await tester.pump();
    }

    Future<void> openDetailsFully(WidgetTester tester) async {
      await openDetails(tester);
      await tester.pumpAndSettle();
      expect(flight!.isSeeThrough.value, isFalse);
    }

    /// Paints the flying picture in [frame] and nothing else of it.
    PaintPattern paintsPictureIn(Rect frame) =>
        paints..something((method, arguments) {
          if (method != #drawImageRect) return false;
          final rect = arguments[2] as Rect;
          if (_isClose(rect, frame)) return true;
          throw 'The picture is in $rect rather than in $frame.';
        });

    final picture = find.descendant(
      of: find.byType(EditorMetadataFlyingPicture),
      matching: find.byType(CustomPaint),
    );

    /// How visible [widget] is through everything around it that fades.
    double opacityOf(WidgetTester tester, Finder widget) => [
      for (final fade in tester.widgetList<FadeTransition>(
        find.ancestor(of: widget, matching: find.byType(FadeTransition)),
      ))
        fade.opacity.value,
    ].fold(1, (product, opacity) => product * opacity);

    double departure(WidgetTester tester) => double.parse(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('departure'), skipOffstage: false),
          )
          .data!,
    );

    group('opening', () {
      testWidgets('shrinks the video from the canvas to the cover', (
        tester,
      ) async {
        await pumpEditor(tester);
        await openDetails(tester);

        expect(picture, findsNothing);
        await tester.pump(_frame);
        await tester.pump(_frame);
        final first = flight!.frame!.outerRect;
        expect(first.width, lessThan(_video.width));
        expect(first.width, greaterThan(_video.width * 0.9));
        expect(picture, paintsPictureIn(first));

        var last = first;
        while (flight!.motion.value < 1) {
          await tester.pump(_frame);
          final frame = flight!.frame!.outerRect;
          expect(frame.width, lessThanOrEqualTo(last.width));
          last = frame;
        }
        expect(_isClose(last, _cover), isTrue, reason: '$last');
        expect(
          flight!.frame!.tlRadiusX,
          moreOrLessEquals(VideoEditorConstants.clipPreviewCornerRadius),
        );

        await tester.pumpAndSettle();
      });

      testWidgets('lets the editor through until the video has landed', (
        tester,
      ) async {
        await pumpEditor(tester);
        await openDetails(tester);

        expect(find.text('see-through'), findsOneWidget);
        expect(opacityOf(tester, find.text('cover')), equals(0));

        await tester.pumpAndSettle();
        expect(find.text('whole'), findsOneWidget);
        expect(opacityOf(tester, find.text('cover')), equals(1));
        expect(opacityOf(tester, find.text('form')), equals(1));
      });

      testWidgets('pulls the form up on the lower edge of the video', (
        tester,
      ) async {
        await pumpEditor(tester);
        await openDetails(tester);
        final form = find.text('form');

        var checked = 0;
        while (flight!.motion.value < 1) {
          await tester.pump(_frame);
          expect(
            tester.getTopLeft(form).dy,
            moreOrLessEquals(flight!.frame!.bottom, epsilon: 0.01),
          );
          checked++;
        }
        expect(checked, greaterThan(5));

        await tester.pumpAndSettle();
        expect(tester.getTopLeft(form).dy, equals(_cover.bottom));
      });

      testWidgets('reports the editor as covered, which lets the export have '
          'its decoders', (tester) async {
        await pumpEditor(tester);
        await openDetails(tester);
        var isCovered = false;
        unawaited(flight!.covered.then((_) => isCovered = true));

        await tester.pump(EditorMetadataFlight.openDuration ~/ 2);
        expect(isCovered, isFalse);

        await tester.pumpAndSettle();
        expect(isCovered, isTrue);
      });

      testWidgets('does not show the editor as left before it is', (
        tester,
      ) async {
        await pumpEditor(tester);
        flight = host(tester).takeOff();
        unawaited(router.push<void>('/details', extra: flight));
        // The route's first frame is built offstage, as if it had opened.
        for (var i = 0; i < 3; i++) {
          await tester.pump();
          expect(departure(tester), equals(0));
        }
        await tester.pumpAndSettle();
        expect(departure(tester), equals(1));
      });
    });

    group('closing', () {
      testWidgets('grows the video back into the editor and leaves it there '
          'until the editor has its own', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);

        router.pop();
        await tester.pump();
        await tester.pump(_frame * 4);
        expect(find.text('see-through'), findsOneWidget);
        expect(flight!.frame!.width, greaterThan(_cover.width));
        expect(flight!.frame!.width, lessThan(_video.width));

        await tester.pumpAndSettle();
        expect(find.byType(_Details), findsNothing);
        expect(departure(tester), equals(0));
        expect(picture, paintsPictureIn(_video));

        unawaited(host(tester).handBack(flight!));
        await tester.pumpAndSettle();
        expect(picture, findsNothing);
      });

      testWidgets('shows the way back even when the editor takes long to '
          'draw again', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);

        router.pop();
        await tester.pump();
        await tester.pump(EditorMetadataFlight.closeDuration * 4);

        expect(flight!.isClosed, isFalse);
        expect(flight!.frame!.width, lessThan(_video.width / 2));
      });

      testWidgets('takes the cover along on the video while it fades', (
        tester,
      ) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);
        expect(_isClose(tester.getRect(find.byKey(_coverKey)), _cover), isTrue);

        router.pop();
        await tester.pump();
        await tester.pump(_frame);
        await tester.pump(_frame);

        final frame = flight!.frame!.outerRect;
        expect(frame.width, greaterThan(_cover.width + 1));
        expect(opacityOf(tester, find.text('cover')), greaterThan(0));
        final cover = tester.getRect(find.byKey(_coverKey));
        expect(_isClose(cover, frame), isTrue, reason: '$cover on $frame');
      });

      testWidgets('waits for the way back before the editor shows its own', (
        tester,
      ) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);
        unawaited(host(tester).handBack(flight!));

        router.pop();
        await tester.pump();
        await tester.pump(EditorMetadataFlight.closeDuration ~/ 2);
        expect(picture, paintsPictureIn(flight!.frame!.outerRect));

        await tester.pumpAndSettle();
        expect(picture, findsNothing);
      });

      testWidgets('makes way for a finger on the editor', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);
        router.pop();
        await tester.pumpAndSettle();
        expect(picture, findsOneWidget);

        await tester.tapAt(_video.center);
        await tester.pumpAndSettle();

        expect(picture, findsNothing);
      });

      testWidgets('takes the same picture along when the editor is left again '
          'before it has its own', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);
        final first = flight!.picture.image;
        router.pop();
        await tester.pumpAndSettle();

        final again = host(tester).takeOff()!;
        addTearDown(again.close);

        expect(again.picture.image.isCloneOf(first), isTrue);
      });

      testWidgets('fades the post details out when their cover is scrolled '
          'away', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);
        await tester.dragFrom(const Offset(400, 400), const Offset(0, -260));
        await tester.pumpAndSettle();
        expect(flight!.coverFrame, isNull);

        router.pop();
        await tester.pump();
        await tester.pump(_frame * 4);

        expect(find.text('whole'), findsOneWidget);
        final opacity = opacityOf(tester, find.text('form'));
        expect(opacity, greaterThan(0));
        expect(opacity, lessThan(1));
        expect(departure(tester), equals(0));
        expect(picture, paintsPictureIn(_video));

        await tester.pumpAndSettle();
        expect(find.byType(_Details), findsNothing);
      });

      testWidgets('gives the editor back when the post details are taken away '
          'at once', (tester) async {
        await pumpEditor(tester);
        await openDetailsFully(tester);

        router.go('/home');
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(flight!.isClosed, isTrue);
      });
    });

    group('swiping back', () {
      /// Drags the post details off their leading edge, still holding them.
      Future<TestGesture> swipe(WidgetTester tester) async {
        final gesture = await tester.startGesture(const Offset(5, 500));
        await gesture.moveBy(const Offset(30, 0));
        await gesture.moveBy(const Offset(270, 0));
        await tester.pump();
        return gesture;
      }

      testWidgets('moves the whole page off the whole editor', (tester) async {
        await pumpEditor(tester, platform: TargetPlatform.iOS);
        await openDetailsFully(tester);

        final gesture = await swipe(tester);
        expect(find.text('whole'), findsOneWidget);
        expect(tester.getTopLeft(find.byType(_Details)).dx, greaterThan(200));
        expect(opacityOf(tester, find.text('cover')), equals(1));
        expect(departure(tester), equals(0));
        expect(picture, paintsPictureIn(_video));

        await gesture.moveBy(const Offset(300, 0));
        await gesture.up();
        await tester.pumpAndSettle();
        expect(find.byType(_Details), findsNothing);
        expect(flight!.isClosed, isTrue);
      });

      testWidgets('leaves the post details as they were when let go early', (
        tester,
      ) async {
        await pumpEditor(tester, platform: TargetPlatform.iOS);
        await openDetailsFully(tester);

        final gesture = await swipe(tester);
        await gesture.moveBy(const Offset(-280, 0));
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.byType(_Details), findsOneWidget);
        expect(find.text('whole'), findsOneWidget);
        expect(opacityOf(tester, find.text('cover')), equals(1));

        router.pop();
        await tester.pump();
        await tester.pump(_frame * 4);
        expect(find.text('see-through'), findsOneWidget);
        await tester.pumpAndSettle();
      });
    });

    testWidgets('has no flight for a user who asked for less motion', (
      tester,
    ) async {
      await pumpEditor(tester, reduceMotion: true);

      expect(host(tester).takeOff(), isNull);
    });

    testWidgets('carries the route name for the navigator observers', (
      tester,
    ) async {
      await pumpEditor(tester);
      await openDetailsFully(tester);

      expect(
        ModalRoute.of(tester.element(find.byType(_Details)))!.settings.name,
        equals('details'),
      );
    });
  });
}

bool _isClose(Rect a, Rect b) =>
    (a.topLeft - b.topLeft).distance < 0.01 &&
    (a.bottomRight - b.bottomRight).distance < 0.01;

class _Editor extends StatelessWidget {
  const _Editor();

  @override
  Widget build(BuildContext context) => EditorMetadataFlightHost(
    child: Stack(
      fit: StackFit.expand,
      children: [
        EditorMetadataFlightRegion(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final geometry = VideoEditorCanvasGeometry(
                bodySize: constraints.biggest,
                originalAspectRatio: 9 / 16,
              );
              return EditorMetadataCanvasTarget(
                geometry: geometry,
                child: VideoEditorCanvasFit(
                  geometry: geometry,
                  child: const ColoredBox(color: Color(0xFF00FF00)),
                ),
              );
            },
          ),
        ),
        const EditorMetadataFlyingPicture(),
        Align(
          alignment: Alignment.bottomCenter,
          child: EditorMetadataDepartureBuilder(
            builder: (_, departure, _) =>
                Text('$departure', key: const ValueKey('departure')),
          ),
        ),
      ],
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details();

  @override
  Widget build(BuildContext context) => EditorMetadataSeeThroughBuilder(
    builder: (context, {required isSeeThrough}) => Scaffold(
      backgroundColor: isSeeThrough ? Colors.transparent : Colors.white,
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: EditorMetadataHeaderArrival(
              child: Text(isSeeThrough ? 'see-through' : 'whole'),
            ),
          ),
          const Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  SizedBox(height: 8),
                  EditorMetadataCoverTarget(
                    child: SizedBox(
                      key: _coverKey,
                      width: 112.5,
                      height: 200,
                      child: Text('cover'),
                    ),
                  ),
                  EditorMetadataFormArrival(
                    child: SizedBox(
                      height: 900,
                      width: double.infinity,
                      child: Text('form'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const EditorMetadataFooterArrival(
            child: SizedBox(height: 40, child: Text('footer')),
          ),
        ],
      ),
    ),
  );
}
