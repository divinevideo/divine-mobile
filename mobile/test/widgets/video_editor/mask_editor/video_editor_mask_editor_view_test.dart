// ABOUTME: Tests the shape mask editor: picking a shape, inverting it, moving
// ABOUTME: and stretching it by touch, a clip's background color, and what it
// ABOUTME: closes with.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';
import 'package:openvine/widgets/video_editor/mask_editor/video_editor_mask_editor_view.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/animation_picker_components.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/keyframes/layer_keyframes_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show AnimationCurve, LayerMask, LayerMaskKeyframe, LayerMaskShape;
import 'package:pro_video_editor/pro_video_editor.dart' as pve;

import '../../../helpers/test_provider_overrides.dart';

void main() {
  // The item: a 200 x 400 box whose top-left sits at (100, 100) on screen.
  const boxSize = Size(200, 400);
  final geometry = (
    size: boxSize,
    transform: Matrix4.translationValues(100, 100, 0),
  );

  const black = Color(0xFF000000);
  const pink = Color(0xFFFF7FAF);

  group(VideoEditorMaskEditorView, () {
    late List<LayerMask?> changes;
    late List<Color?> colors;

    setUp(() {
      changes = [];
      colors = [];
    });

    void record(MaskEditorResult result) {
      changes.add(result.mask);
      colors.add(result.backgroundColor);
    }

    Widget buildEditor({
      LayerMask? initialMask,
      Duration keyframeTime = Duration.zero,
      Color? backgroundColor,
      LayerMask? drawingMask,
      Locale? locale,
      MaskTargetGeometry? item,
      MaskTargetGeometry Function()? itemNow,
    }) => testMaterialApp(
      locale: locale,
      home: VideoEditorMaskEditorView(
        initialMask: initialMask,
        keyframeTime: keyframeTime,
        initialBackgroundColor: backgroundColor,
        drawingMask: drawingMask,
        resolveGeometry: () => itemNow?.call() ?? item ?? geometry,
        canvasChanges: ValueNotifier<int>(0),
        onChanged: record,
      ),
    );

    /// Taps the tile named [label], which may lie past the end of the row.
    Future<void> tapTile(WidgetTester tester, String label) async {
      final tile = find.bySemanticsLabel(label);
      await tester.ensureVisible(tile);
      await tester.pump();
      await tester.tap(tile);
      await tester.pump();
    }

    AppLocalizations l10nOf(WidgetTester tester) => AppLocalizations.of(
      tester.element(find.byType(VideoEditorMaskEditorView)),
    );

    /// Picks [curve] in the keyframe sheet, and closes it.
    Future<void> pickCurve(
      WidgetTester tester,
      pve.AnimationCurve curve,
    ) async {
      await tester.tap(
        find.bySemanticsLabel(
          l10nOf(tester).videoEditorShapeMaskKeyframesSemanticLabel,
        ),
      );
      await tester.pumpAndSettle();
      final curves = find.byType(CurvePickerRow);
      tester.widget<CurvePickerRow>(curves).onChanged(curve);
      Navigator.of(tester.element(curves)).pop();
      await tester.pumpAndSettle();
    }

    final pinkTile = find.byWidgetPredicate(
      (widget) =>
          widget is VideoEditorColorTile &&
          !widget.isCustom &&
          widget.color == pink,
    );

    group('interactions', () {
      testWidgets('picks a shape, and None removes it', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        final l10n = l10nOf(tester);

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorShapeMaskHeart));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.videoEditorShapeMaskNone));
        await tester.pump();

        expect(changes, [
          editorMaskForShape(LayerMaskShape.heart, boxSize: boxSize),
          null,
        ]);
      });

      testWidgets('inverts the mask', (tester) async {
        const circle = LayerMask(shape: LayerMaskShape.ellipse);
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskInvert);

        expect(changes, [circle.copyWith(invert: true)]);
      });

      testWidgets('moves the shape with one finger', (tester) async {
        const circle = LayerMask(shape: LayerMaskShape.ellipse);
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        // From the shape's centre, 20 px right and 40 px down on a 200 x 400
        // box: a tenth of the way along each side.
        await tester.dragFrom(
          const Offset(200, 300),
          const Offset(20, 40),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();

        expect(changes.last!.center.dx, closeTo(0.6, 0.001));
        expect(changes.last!.center.dy, closeTo(0.6, 0.001));
        expect(changes.last!.size, circle.size);
      });

      testWidgets('stops the shape at the edge of the item', (tester) async {
        // 100 x 100 px on the box.
        const circle = LayerMask(
          shape: LayerMaskShape.ellipse,
          size: Size(0.5, 0.25),
        );
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        await tester.dragFrom(
          const Offset(200, 300),
          const Offset(300, 0),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();

        // Its right edge rests on the item's.
        expect(changes.last!.center.dx, closeTo(0.75, 0.001));
      });

      testWidgets('keeps a shape pinched bigger on the item', (tester) async {
        const circle = LayerMask(
          shape: LayerMaskShape.ellipse,
          center: Offset(0.3, 0.5),
          size: Size(0.3, 0.15),
        );
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        // Two fingers on the shape, spread far past both sides of the item.
        // A fixed `pointer:` can collide with an automatic id (#10245).
        final first = await tester.startGesture(const Offset(150, 300));
        final second = await tester.startGesture(const Offset(170, 300));
        await tester.pump();
        for (var step = 1; step <= 10; step++) {
          await first.moveTo(Offset(150 - step * 30, 300));
          await second.moveTo(Offset(170 + step * 30, 300));
          await tester.pump();
        }
        await first.up();
        await second.up();
        await tester.pump();

        expect(changes, isNotEmpty);
        final mask = changes.last!;
        final halfWidth = mask.size.width / 2;
        expect(mask.size.width, greaterThan(circle.size.width));
        expect(mask.center.dx - halfWidth, greaterThanOrEqualTo(-0.0001));
        expect(mask.center.dx + halfWidth, lessThanOrEqualTo(1.0001));
      });

      testWidgets('stops a side handle where the shape touches the edge', (
        tester,
      ) async {
        const circle = LayerMask(
          shape: LayerMaskShape.ellipse,
          center: Offset(0.7, 0.5),
          size: Size(0.2, 0.1),
        );
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        // The width handle sits 20 px right of the centre, at (260, 300).
        await tester.dragFrom(
          const Offset(260, 300),
          const Offset(200, 0),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();

        // 0.3 from the right edge: 0.6 of the item wide around its centre.
        expect(changes.last!.size.width, closeTo(0.6, 0.001));
        expect(changes.last!.center, circle.center);
      });

      testWidgets('stretches the shape by its side handle', (tester) async {
        const circle = LayerMask(
          shape: LayerMaskShape.ellipse,
          size: Size(0.5, 0.25),
        );
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        // The width handle sits half the shape's width right of its centre.
        await tester.dragFrom(
          const Offset(250, 300),
          const Offset(30, 0),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();

        expect(changes.last!.size.width, closeTo(0.8, 0.001));
        expect(changes.last!.size.height, 0.25);
        expect(changes.last!.center, circle.center);
      });

      testWidgets('closes with the mask on done and with nothing on cancel', (
        tester,
      ) async {
        final results = <MaskEditorResult?>[];
        await tester.pumpWidget(
          testMaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  results.add(
                    await Navigator.of(context).push<MaskEditorResult>(
                      MaterialPageRoute(
                        builder: (_) => VideoEditorMaskEditorView(
                          initialMask: null,
                          resolveGeometry: () => geometry,
                          canvasChanges: ValueNotifier<int>(0),
                          onChanged: record,
                        ),
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final l10n = l10nOf(tester);
        await tester.tap(
          find.bySemanticsLabel(l10n.videoEditorShapeMaskCircle),
        );
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.videoEditorDoneLabel));
        await tester.pumpAndSettle();

        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel(l10n.commonCancel));
        await tester.pumpAndSettle();

        expect(results, [
          (
            mask: editorMaskForShape(LayerMaskShape.ellipse, boxSize: boxSize),
            backgroundColor: null,
          ),
          null,
        ]);
      });

      testWidgets('picks the background color of a clip', (tester) async {
        const circle = LayerMask(shape: LayerMaskShape.ellipse);
        await tester.pumpWidget(
          buildEditor(initialMask: circle, backgroundColor: black),
        );
        await tester.pump();

        await tester.tap(pinkTile);
        await tester.pump();

        expect(changes, [circle]);
        expect(colors, [pink]);
      });
    });

    group('custom shape', () {
      // Corners of the item's upper half, on screen.
      const topLeft = Offset(120, 150);
      const topRight = Offset(280, 150);
      const bottomRight = Offset(280, 350);
      const bottomLeft = Offset(120, 350);

      const square = LayerMask(
        shape: LayerMaskShape.custom,
        size: Size(0.8, 0.5),
        center: Offset(0.5, 0.375),
        points: [Offset.zero, Offset(1, 0), Offset(1, 1), Offset(0, 1)],
      );

      /// Where the points of [mask] are on screen, to the pixel.
      List<Offset> pointsOf(LayerMask? mask, {Duration time = .zero}) => [
        for (final point in editorMaskPointsOn(mask!.at(time), boxSize))
          Offset(
            (point.dx + 100).roundToDouble(),
            (point.dy + 100).roundToDouble(),
          ),
      ];

      Future<void> tapAll(WidgetTester tester, List<Offset> points) async {
        for (final point in points) {
          await tester.tapAt(point);
          await tester.pump();
        }
      }

      Future<void> dragPoint(
        WidgetTester tester,
        Offset from,
        Offset by,
      ) async {
        await tester.dragFrom(from, by, touchSlopX: 0, touchSlopY: 0);
        await tester.pump();
      }

      testWidgets('is drawn point by point, closed on the first one', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildEditor(
            initialMask: const LayerMask(
              shape: LayerMaskShape.ellipse,
              feather: 0.1,
              invert: true,
            ),
          ),
        );
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        // The whole item shows while the shape is traced on it.
        expect(changes, [null]);
        expect(find.text(l10n.videoEditorShapeMaskDrawHint), findsOne);

        await tapAll(tester, [topLeft, topRight, bottomRight]);

        expect(changes, hasLength(1));
        expect(find.text(l10n.videoEditorShapeMaskCloseHint), findsOne);

        // A little off the first point, as a finger lands.
        await tapAll(tester, [topLeft + const Offset(8, -6)]);

        final mask = changes.last!;
        expect(changes, hasLength(2));
        expect(pointsOf(mask), [topLeft, topRight, bottomRight]);
        expect(mask.feather, 0.1);
        expect(mask.invert, isTrue);
        expect(find.text(l10n.videoEditorShapeMaskPointsHint), findsOne);

        // Another shape has no points to say anything about.
        await tapTile(tester, l10n.videoEditorShapeMaskHeart);

        expect(find.text(l10n.videoEditorShapeMaskPointsHint), findsNothing);
      });

      testWidgets('closes on the first point where the next one is near', (
        tester,
      ) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        final next = topLeft + const Offset(60, 0);
        await tapAll(tester, [topLeft, next, bottomRight]);

        // Closer to the middle of the first edge than to the point.
        await tapAll(tester, [topLeft + const Offset(18, 0)]);

        expect(pointsOf(changes.last), [topLeft, next, bottomRight]);
      });

      testWidgets('stays open when a touch on the first point is cancelled', (
        tester,
      ) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight, bottomRight]);
        changes.clear();

        final finger = await tester.startGesture(topLeft);
        await tester.pump();
        await finger.cancel();
        await tester.pump();

        expect(changes, isEmpty);
        await tapAll(tester, [topLeft]);
        expect(pointsOf(changes.last), [topLeft, topRight, bottomRight]);
      });

      testWidgets('takes back the point of a cancelled touch', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight]);

        final placing = await tester.startGesture(bottomRight);
        await tester.pump();
        await placing.cancel();
        await tester.pump();
        await tapAll(tester, [bottomLeft, bottomRight, topLeft]);

        const drawn = [topLeft, topRight, bottomLeft, bottomRight];
        expect(pointsOf(changes.last), drawn);

        final inserting = await tester.startGesture(
          Offset.lerp(topLeft, topRight, 0.5)!,
        );
        await tester.pump();
        expect(pointsOf(changes.last), hasLength(5));
        await inserting.cancel();
        await tester.pump();

        expect(pointsOf(changes.last), drawn);
      });

      testWidgets('keeps points beside the item where they are placed', (
        tester,
      ) async {
        // The item covers 100 to 300 across.
        const left = Offset(60, 150);
        const right = Offset(340, 200);
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);

        await tapAll(tester, [left, right, bottomLeft, left]);

        expect(pointsOf(changes.last), [left, right, bottomLeft]);

        // Moved as a whole it neither shrinks nor jumps onto the item.
        const by = Offset(-10, 15);
        await dragPoint(tester, const Offset(150, 230), by);

        expect(pointsOf(changes.last), [
          left + by,
          right + by,
          bottomLeft + by,
        ]);
      });

      testWidgets('leaves the item masked as told while it is drawn', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildEditor(drawingMask: unfinishedEditorMask),
        );
        await tester.pump();

        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);

        expect(changes, [unfinishedEditorMask]);
      });

      testWidgets('is done only with three points, and undo takes the last '
          'one back', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        final l10n = l10nOf(tester);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);
        final undo = find.bySemanticsLabel(l10n.videoEditorUndoSemanticLabel);

        await tapAll(tester, [topLeft, topRight, bottomRight]);
        await tester.tap(undo);
        await tester.pump();
        await tester.tap(find.bySemanticsLabel(l10n.videoEditorDoneLabel));
        await tester.pump();

        expect(find.byType(VideoEditorMaskEditorView), findsOne);
        expect(changes, [null]);

        await tapAll(tester, [bottomLeft, topLeft]);

        expect(pointsOf(changes.last), [topLeft, topRight, bottomLeft]);
      });

      testWidgets('takes in the points placed on done', (tester) async {
        MaskEditorResult? result;
        await tester.pumpWidget(
          testMaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<MaskEditorResult>(
                    MaterialPageRoute(
                      builder: (_) => VideoEditorMaskEditorView(
                        initialMask: null,
                        resolveGeometry: () => geometry,
                        canvasChanges: ValueNotifier<int>(0),
                        onChanged: record,
                      ),
                    ),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final l10n = l10nOf(tester);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight, bottomRight]);

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorDoneLabel));
        await tester.pumpAndSettle();

        expect(pointsOf(result?.mask), [topLeft, topRight, bottomRight]);
      });

      testWidgets('moves a point while it is drawn', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight, bottomRight]);

        await dragPoint(tester, topRight, const Offset(100, 40));
        await tapAll(tester, [topLeft]);

        expect(pointsOf(changes.last), [
          topLeft,
          topRight + const Offset(100, 40),
          bottomRight,
        ]);
      });

      testWidgets('places no point for the fingers of a pinch', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight]);

        final first = await tester.startGesture(bottomRight);
        final second = await tester.startGesture(bottomLeft);
        await first.moveBy(const Offset(-30, 0));
        await second.moveBy(const Offset(30, 0));
        await first.up();
        await second.moveBy(const Offset(30, 0));
        await second.up();
        await tester.pump();
        await tapAll(tester, [bottomLeft, topLeft]);

        expect(pointsOf(changes.last), [topLeft, topRight, bottomLeft]);
      });

      testWidgets('places no point for a pinch whose first finger slips '
          'before the second lands', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight]);

        final first = await tester.startGesture(bottomRight);
        await first.moveBy(const Offset(-6, 0));
        await tester.pump();
        final second = await tester.startGesture(bottomLeft);
        await first.moveBy(const Offset(-30, 0));
        await second.moveBy(const Offset(30, 0));
        await first.up();
        await second.up();
        await tester.pump();
        await tapAll(tester, [bottomLeft, topLeft]);

        expect(pointsOf(changes.last), [topLeft, topRight, bottomLeft]);
      });

      testWidgets('leaves a drawn point where it was when a pinch starts on '
          'it', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight, bottomRight]);

        final first = await tester.startGesture(topRight);
        await first.moveBy(const Offset(-6, 0));
        await tester.pump();
        final second = await tester.startGesture(bottomLeft);
        await first.up();
        await second.up();
        await tester.pump();
        await tapAll(tester, [topLeft]);

        expect(pointsOf(changes.last), [topLeft, topRight, bottomRight]);
      });

      testWidgets('places and moves no point for a pinch on a trackpad', (
        tester,
      ) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight, bottomRight]);

        Future<void> pinchAt(Offset position) async {
          final trackpad = await tester.createGesture(
            kind: PointerDeviceKind.trackpad,
          );
          await trackpad.panZoomStart(position);
          await trackpad.panZoomUpdate(
            position,
            pan: const Offset(30, 0),
            scale: 1.5,
          );
          await trackpad.panZoomEnd();
          await tester.pump();
        }

        await pinchAt(bottomLeft);
        await pinchAt(topRight);
        await tapAll(tester, [topLeft]);

        expect(pointsOf(changes.last), [topLeft, topRight, bottomRight]);
      });

      testWidgets('lets go of the point a finger holds when another shape is '
          'picked', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        final l10n = l10nOf(tester);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        final finger = await tester.startGesture(topLeft);
        await tester.pump();
        await tapTile(tester, l10n.videoEditorShapeMaskCircle);
        await finger.moveBy(const Offset(40, 40));
        await finger.up();
        await tester.pump();

        expect(changes.last!.shape, LayerMaskShape.ellipse);
        expect(changes.last!.points, isEmpty);
      });

      testWidgets('tells a screen reader how to close it once it can be', (
        tester,
      ) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();
        final l10n = l10nOf(tester);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(
          find.bySemanticsLabel(l10n.videoEditorShapeMaskDrawHint),
          findsOne,
        );
        await tapAll(tester, [topLeft, topRight, bottomRight]);

        expect(
          find.bySemanticsLabel(l10n.videoEditorShapeMaskCloseHint),
          findsOne,
        );
      });

      testWidgets('is left for the shape there was before', (tester) async {
        const circle = LayerMask(shape: LayerMaskShape.ellipse);
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskCustom);
        await tapAll(tester, [topLeft, topRight]);
        await tapTile(tester, l10n.videoEditorShapeMaskCircle);

        expect(changes, [null, circle]);
        expect(find.text(l10n.videoEditorShapeMaskDrawHint), findsNothing);
      });

      testWidgets('drags one point and leaves the others', (tester) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();

        await dragPoint(tester, bottomRight, const Offset(-60, -40));

        expect(pointsOf(changes.last), [
          topLeft,
          topRight,
          const Offset(220, 310),
          bottomLeft,
        ]);
      });

      testWidgets('moves whole when dragged between its points', (
        tester,
      ) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();

        await dragPoint(tester, const Offset(200, 250), const Offset(10, 20));

        expect(changes.last!.points, square.points);
        expect(pointsOf(changes.last).first, topLeft + const Offset(10, 20));
      });

      testWidgets(
        'is pinched whole when a finger lands on a point or an edge',
        (
          tester,
        ) async {
          for (final landing in [bottomRight, const Offset(280, 250)]) {
            changes.clear();
            await tester.pumpWidget(
              KeyedSubtree(
                key: ValueKey(landing),
                child: buildEditor(initialMask: square),
              ),
            );
            await tester.pump();

            final first = await tester.startGesture(landing);
            await tester.pump();
            final second = await tester.startGesture(const Offset(180, 200));
            await tester.pump();
            await second.moveBy(const Offset(-10, -10));
            await second.moveBy(const Offset(-50, -50));
            await first.up();
            await second.up();
            await tester.pump();

            final mask = changes.last!;
            expect(mask.points, square.points, reason: '$landing');
            expect(mask.size.width, greaterThan(square.size.width));
            expect(mask.size.height, greaterThan(square.size.height));
          }
        },
      );

      testWidgets('takes a point from the middle of an edge, and gives it back '
          'to the trash', (tester) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();
        final trash = find.bySemanticsLabel(
          l10nOf(tester).videoEditorShapeMaskDeletePoint,
        );
        expect(trash, findsNothing);

        await dragPoint(tester, const Offset(280, 250), const Offset(-40, 0));

        expect(pointsOf(changes.last), [
          topLeft,
          topRight,
          const Offset(240, 250),
          bottomRight,
          bottomLeft,
        ]);

        await tester.tap(trash);
        await tester.pump();

        expect(pointsOf(changes.last), pointsOf(square));
        expect(trash, findsNothing);
      });

      testWidgets('keeps its last three points', (tester) async {
        await tester.pumpWidget(
          buildEditor(
            initialMask: square.copyWith(points: square.points.sublist(0, 3)),
          ),
        );
        await tester.pump();

        await tapAll(tester, [topRight]);

        expect(
          find.bySemanticsLabel(l10nOf(tester).videoEditorShapeMaskDeletePoint),
          findsNothing,
        );
      });

      testWidgets('comes back after another shape, and is drawn anew after '
          'None', (tester) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskHeart);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.first!.points, isEmpty);
        expect(changes.last, square);

        await tapTile(tester, l10n.videoEditorShapeMaskNone);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, isNull);
        expect(find.text(l10n.videoEditorShapeMaskDrawHint), findsOne);
      });

      testWidgets('keeps the keyframes, which carry a moved point along', (
        tester,
      ) async {
        const end = Duration(seconds: 2);
        final moving = square.withKeyframes(const [
          LayerMaskKeyframe(
            time: Duration.zero,
            center: Offset(0.5, 0.375),
            size: Size(0.8, 0.5),
          ),
          // Half as large, further down.
          LayerMaskKeyframe(
            time: end,
            center: Offset(0.5, 0.6),
            size: Size(0.4, 0.25),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: moving));
        await tester.pump();

        await dragPoint(tester, bottomRight, const Offset(-60, -40));

        final mask = changes.last!;
        expect(mask.keyframes, moving.keyframes);
        expect(pointsOf(mask)[2], const Offset(220, 310));
        // Half the way in on the smaller shape: 30 px and 20 px.
        expect(
          pointsOf(mask, time: end)[2],
          pointsOf(moving, time: end)[2] - const Offset(30, 20),
        );
      });

      testWidgets('comes back where it was drawn once another shape has '
          'keyframes', (tester) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();
        final l10n = l10nOf(tester);

        // A heart has its own proportions, not those of what was drawn.
        await tapTile(tester, l10n.videoEditorShapeMaskHeart);
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorShapeMaskKeyframesSemanticLabel,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorKeyframeAdd));
        await tester.pumpAndSettle();
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, square);
      });

      testWidgets('comes back as it was at every keyframe when another shape '
          'was only tried', (tester) async {
        final sliding = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.2)),
          LayerMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.2),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        await tapTile(tester, l10n.videoEditorShapeMaskHeart);
        expect(changes.last!.keyframes.last.center.dx, lessThan(1));
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, sliding);
      });

      testWidgets('comes back as it was at every keyframe when only the '
          'corners of another shape were changed', (tester) async {
        final sliding = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.2)),
          LayerMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.2),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .singleWhere(
              (slider) => slider.semanticLabel!.startsWith(
                l10n.videoEditorShapeMaskCornersLabel,
              ),
            )
            .onChanged!(0.5);
        await tester.pump();
        expect(changes.last!.cornerRadius, 0.5);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, sliding);
      });

      testWidgets('comes back as it was at every keyframe with only the '
          'softness picked for another shape', (tester) async {
        final sliding = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.2)),
          LayerMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.2),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .singleWhere(
              (slider) => slider.semanticLabel!.startsWith(
                l10n.videoEditorShapeMaskSoftnessLabel,
              ),
            )
            .onChanged!(0.3);
        await tester.pump();
        await pickCurve(tester, pve.AnimationCurve.easeInOut);
        final softness = changes.last!.keyframes.first.feather;
        expect(softness, greaterThan(0));
        await tapTile(tester, l10n.videoEditorShapeMaskHeart);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last!.shape, LayerMaskShape.custom);
        expect(changes.last!.keyframes, [
          sliding.keyframes.first.copyWith(feather: softness),
          sliding.keyframes.last,
        ]);
      });

      testWidgets('comes back as it was at every keyframe after others were '
          'moved and pinched', (tester) async {
        // Thinner than any other shape can be, and off the item at the end.
        final sliding = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.03)),
          LayerMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.03),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        final l10n = l10nOf(tester);

        for (final shape in [
          l10n.videoEditorShapeMaskLinear,
          l10n.videoEditorShapeMaskRectangle,
        ]) {
          await tapTile(tester, shape);
          final before = changes.last!.keyframes.first;
          await tester.dragFrom(
            const Offset(200, 300),
            const Offset(40, 0),
            touchSlopX: 0,
            touchSlopY: 0,
          );
          await tester.pump();
          expect(changes.last!.keyframes.first.center, isNot(before.center));
        }
        final unpinched = changes.last!.keyframes.first.size;
        final first = await tester.startGesture(const Offset(230, 300));
        final second = await tester.startGesture(const Offset(250, 300));
        await tester.pump();
        await second.moveTo(const Offset(290, 300));
        await tester.pump();
        await first.up();
        await second.up();
        await tester.pump();
        expect(changes.last!.keyframes.first.size, isNot(unpinched));
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, sliding);
      });

      testWidgets('keeps its other points in place when the item is resized '
          'while one is dragged', (tester) async {
        var item = geometry;
        await tester.pumpWidget(
          buildEditor(initialMask: square, itemNow: () => item),
        );
        await tester.pump();
        List<Offset> fractions(LayerMask mask, Size size) => [
          for (final point in editorMaskPointsOn(mask, size))
            Offset(point.dx / size.width, point.dy / size.height),
        ];
        final before = fractions(square, boxSize);

        final finger = await tester.startGesture(bottomRight);
        await finger.moveBy(const Offset(-20, -20));
        item = (
          size: boxSize * 0.8,
          transform: geometry.transform,
        );
        await finger.moveBy(const Offset(-10, -10));
        await finger.up();
        await tester.pump();

        final after = fractions(changes.last!, item.size);
        expect(after[2], isNot(before[2]));
        for (final other in [0, 1, 3]) {
          expect((after[other] - before[other]).distance, lessThan(1e-9));
        }
      });

      /// Slides to the right, and further off the item than a rectangle can.
      LayerMask slidingOff() => square.withKeyframes(const [
        LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.2)),
        LayerMaskKeyframe(
          time: Duration(seconds: 2),
          center: Offset(1.1, 0.5),
          size: Size(0.4, 0.2),
        ),
      ]);

      void soften(WidgetTester tester) => tester
          .widgetList<DivineSlider>(find.byType(DivineSlider))
          .singleWhere(
            (slider) => slider.semanticLabel!.startsWith(
              l10nOf(tester).videoEditorShapeMaskSoftnessLabel,
            ),
          )
          .onChanged!(0.3);

      testWidgets('comes back where it was with a softness picked between two '
          'keyframes, without the curve', (tester) async {
        final sliding = slidingOff();
        const playhead = Duration(seconds: 1);
        await tester.pumpWidget(
          buildEditor(initialMask: sliding, keyframeTime: playhead),
        );
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        await pickCurve(tester, pve.AnimationCurve.easeIn);
        soften(tester);
        await tester.pump();
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        final keyframes = changes.last!.keyframes;
        expect(changes.last!.shape, LayerMaskShape.custom);
        expect(
          [for (final keyframe in keyframes) keyframe.center],
          [
            sliding.keyframes.first.center,
            sliding.at(playhead).center,
            sliding.keyframes.last.center,
          ],
        );
        expect(keyframes[1].feather, 0.3);
      });

      for (final viaRectangle in [true, false]) {
        testWidgets('stays where it is at a keyframe softened from right '
            'beside it${viaRectangle ? ' as a rectangle' : ''}', (
          tester,
        ) async {
          final sliding = slidingOff();
          await tester.pumpWidget(
            buildEditor(
              initialMask: sliding,
              keyframeTime: const Duration(milliseconds: 20),
            ),
          );
          await tester.pump();
          final l10n = l10nOf(tester);

          if (viaRectangle) {
            await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
          }
          soften(tester);
          await tester.pump();
          if (viaRectangle) {
            await tapTile(tester, l10n.videoEditorShapeMaskCustom);
          }

          expect(changes.last!.shape, LayerMaskShape.custom);
          expect(changes.last!.keyframes, [
            sliding.keyframes.first.copyWith(feather: 0.3),
            sliding.keyframes.last,
          ]);
        });
      }

      testWidgets('eases the change that starts at the playhead when the next '
          'keyframe is close', (tester) async {
        const playhead = Duration(milliseconds: 40);
        final close = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero),
          LayerMaskKeyframe(time: playhead),
          LayerMaskKeyframe(time: Duration(milliseconds: 70)),
          LayerMaskKeyframe(time: Duration(seconds: 2)),
        ]);
        await tester.pumpWidget(
          buildEditor(initialMask: close, keyframeTime: playhead),
        );
        await tester.pump();

        await pickCurve(tester, pve.AnimationCurve.easeInOut);

        expect(
          [for (final keyframe in changes.last!.keyframes) keyframe.curve],
          [
            AnimationCurve.linear,
            AnimationCurve.easeInOut,
            AnimationCurve.linear,
            AnimationCurve.linear,
          ],
        );
      });

      testWidgets('grows by a pinch where it is nothing right beside a '
          'keyframe', (tester) async {
        const playhead = Duration(milliseconds: 40);
        final springing = square.withKeyframes(const [
          LayerMaskKeyframe(
            time: Duration.zero,
            size: Size(0.8, 0.8),
            curve: AnimationCurve.elasticInOut,
          ),
          LayerMaskKeyframe(
            time: Duration(milliseconds: 70),
            size: Size(0.05, 0.05),
          ),
        ]);
        expect(springing.at(playhead).size, Size.zero);
        await tester.pumpWidget(
          buildEditor(initialMask: springing, keyframeTime: playhead),
        );
        await tester.pump();

        final first = await tester.startGesture(const Offset(180, 300));
        final second = await tester.startGesture(const Offset(220, 300));
        await tester.pump();
        for (var step = 1; step <= 4; step++) {
          await second.moveBy(const Offset(20, 0));
          await tester.pump();
        }
        await first.up();
        await second.up();
        await tester.pump();

        final grown = changes.last!;
        expect(grown.at(playhead).size.shortestSide, greaterThan(0.05));
        expect(grown.keyframes, hasLength(3));
        expect(grown.keyframes.first, springing.keyframes.first);
        expect(grown.keyframes.last, springing.keyframes.last);
      });

      testWidgets('keeps its keyframes when one of another shape is removed '
          'beside them', (tester) async {
        const playhead = Duration(milliseconds: 40);
        final close = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.4)),
          LayerMaskKeyframe(
            time: Duration(milliseconds: 70),
            size: Size(0.6, 0.6),
          ),
        ]);
        await tester.pumpWidget(
          buildEditor(initialMask: close, keyframeTime: playhead),
        );
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        await tester.tap(
          find.bySemanticsLabel(
            l10n.videoEditorShapeMaskKeyframesSemanticLabel,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.videoEditorKeyframeRemove));
        await tester.pumpAndSettle();
        expect(changes.last!.keyframes, hasLength(1));
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, close);
      });

      testWidgets('keeps its curve when another shape was moved between its '
          'keyframes and eased from there', (tester) async {
        final sliding = slidingOff();
        await tester.pumpWidget(
          buildEditor(
            initialMask: sliding,
            keyframeTime: const Duration(seconds: 1),
          ),
        );
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        await tester.dragFrom(
          const Offset(200, 300),
          const Offset(-40, 0),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();
        expect(changes.last!.keyframes, hasLength(3));
        await pickCurve(tester, pve.AnimationCurve.easeIn);
        expect(changes.last!.keyframes[1].curve, AnimationCurve.easeIn);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, sliding);
      });

      testWidgets('is drawn onto the item at every keyframe', (tester) async {
        final sliding = const LayerMask(shape: LayerMaskShape.heart)
            .withKeyframes(const [
              LayerMaskKeyframe(
                time: Duration.zero,
                center: Offset(0.2, 0.5),
                size: Size(0.2, 0.2),
              ),
              LayerMaskKeyframe(
                time: Duration(seconds: 2),
                center: Offset(0.8, 0.5),
                size: Size(0.2, 0.2),
              ),
            ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        const first = Offset(240, 200);
        await tapAll(tester, [
          first,
          const Offset(280, 200),
          const Offset(280, 260),
          first,
        ]);

        final drawn = changes.last!;
        expect(pointsOf(drawn).first, first);
        expect(
          editorMaskOutlineOn(
            drawn.at(const Duration(seconds: 2)),
            boxSize,
          ).map((point) => point.dx).reduce(math.min),
          lessThan(boxSize.width),
        );
      });

      // Its box ends up on the item's far side at the second keyframe, which
      // has to move without taking the shape along at the playhead.
      testWidgets('shows where it was drawn between two keyframes', (
        tester,
      ) async {
        const time = Duration(seconds: 1);
        final sliding = const LayerMask(shape: LayerMaskShape.heart)
            .withKeyframes(const [
              LayerMaskKeyframe(
                time: Duration.zero,
                center: Offset(0.2, 0.5),
                size: Size(0.2, 0.2),
              ),
              LayerMaskKeyframe(
                time: Duration(seconds: 2),
                center: Offset(0.8, 0.5),
                size: Size(0.2, 0.2),
              ),
            ]);
        await tester.pumpWidget(
          buildEditor(initialMask: sliding, keyframeTime: time),
        );
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        const drawn = [Offset(260, 200), Offset(290, 200), Offset(290, 260)];
        await tapAll(tester, [...drawn, drawn.first]);

        final shown = pointsOf(changes.last, time: time);
        for (var i = 0; i < drawn.length; i++) {
          expect((shown[i] - drawn[i]).distance, lessThan(0.01));
        }
        expect(
          pointsOf(
            changes.last,
            time: const Duration(seconds: 2),
          ).map((point) => point.dx).reduce(math.min),
          lessThan(100 + boxSize.width),
        );
      });

      // An easing curve that overshoots shrinks it to nothing there.
      for (final restores in [true, false]) {
        testWidgets('keeps its points when it is '
            '${restores ? 'brought back' : 'dragged'} where it shows as '
            'nothing', (tester) async {
          const time = Duration(milliseconds: 300);
          final springing = square.withKeyframes(const [
            LayerMaskKeyframe(
              time: Duration.zero,
              size: Size(0.8, 0.8),
              curve: AnimationCurve.elasticOut,
            ),
            LayerMaskKeyframe(
              time: Duration(seconds: 2),
              size: Size(0.1, 0.1),
            ),
          ]);
          expect(springing.at(time).size, Size.zero);
          await tester.pumpWidget(
            buildEditor(initialMask: springing, keyframeTime: time),
          );
          await tester.pump();
          final l10n = l10nOf(tester);

          if (restores) await tapTile(tester, l10n.videoEditorShapeMaskHeart);
          await tester.dragFrom(const Offset(200, 300), const Offset(40, 0));
          await tester.pump();
          if (restores) await tapTile(tester, l10n.videoEditorShapeMaskCustom);

          expect(changes.last!.shape, LayerMaskShape.custom);
          expect(changes.last!.points, square.points);
        });
      }

      testWidgets('comes back at every keyframe, inverted, when another shape '
          'was only inverted', (tester) async {
        final sliding = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(0.4, 0.2)),
          LayerMaskKeyframe(
            time: Duration(seconds: 2),
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.2),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: sliding));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);
        await tapTile(tester, l10n.videoEditorShapeMaskInvert);
        await tapTile(tester, l10n.videoEditorShapeMaskHeart);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);

        expect(changes.last, sliding.copyWith(invert: true));
      });

      testWidgets('stays on the item when a button is tapped while its last '
          'point there is dragged off', (tester) async {
        const beside = LayerMask(
          shape: LayerMaskShape.custom,
          center: Offset(1.35, 0.5),
          size: Size(0.8, 0.8),
          points: [Offset(0, 0.5), Offset(0.5, 0), Offset(1, 0), Offset(1, 1)],
        );
        await tester.pumpWidget(buildEditor(initialMask: beside));
        await tester.pump();

        final finger = await tester.startGesture(const Offset(290, 300));
        await finger.moveBy(const Offset(30, 0));
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await finger.up();
        await tester.pump();

        expect(changes, isNotEmpty);
        expect(
          pointsOf(changes.last).map((point) => point.dx).reduce(math.min),
          lessThan(100 + boxSize.width),
        );
      });

      for (final deletes in [true, false]) {
        testWidgets('stays on the item when its last point there is '
            '${deletes ? 'deleted' : 'dragged off'}', (tester) async {
          const beside = LayerMask(
            shape: LayerMaskShape.custom,
            center: Offset(1.35, 0.5),
            size: Size(0.8, 0.8),
            points: [
              Offset(0, 0.5),
              Offset(0.5, 0),
              Offset(1, 0),
              Offset(1, 1),
            ],
          );
          await tester.pumpWidget(buildEditor(initialMask: beside));
          await tester.pump();

          const onItem = Offset(290, 300);
          if (deletes) {
            await tester.tapAt(onItem);
            await tester.pump();
            await tester.tap(
              find.bySemanticsLabel(
                l10nOf(tester).videoEditorShapeMaskDeletePoint,
              ),
            );
          } else {
            await tester.dragFrom(onItem, const Offset(60, 0));
          }
          await tester.pump();

          expect(changes, isNotEmpty);
          expect(
            editorMaskOutlineOn(
              changes.last!,
              boxSize,
            ).map((point) => point.dx).reduce(math.min),
            lessThan(boxSize.width),
          );
        });
      }

      testWidgets('stays on the item when its corners are rounded', (
        tester,
      ) async {
        const beside = LayerMask(
          shape: LayerMaskShape.custom,
          center: Offset(1.35, 0.5),
          size: Size(0.8, 0.8),
          points: [Offset(0, 0.5), Offset(1, 0), Offset(1, 1)],
        );
        await tester.pumpWidget(buildEditor(initialMask: beside));
        await tester.pump();

        final label = l10nOf(tester).videoEditorShapeMaskCornersLabel;
        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .singleWhere((slider) => slider.semanticLabel!.startsWith(label))
            .onChanged!(1);
        await tester.pump();

        final rounded = changes.last!;
        expect(rounded.cornerRadius, 1);
        final outline = editorMaskOutlineOn(rounded, boxSize);
        expect(
          outline.map((point) => point.dx).reduce(math.min),
          lessThan(boxSize.width),
        );
      });

      testWidgets('stays on the item between keyframes when its corners are '
          'rounded', (tester) async {
        const playhead = Duration(seconds: 1);
        const turning = LayerMask(
          shape: LayerMaskShape.custom,
          center: Offset(1.35, 0.5),
          size: Size(0.8, 0.8),
          points: [Offset(0, 0.5), Offset(1, 0), Offset(1, 1)],
          keyframes: [
            LayerMaskKeyframe(
              time: Duration.zero,
              center: Offset(1.35, 0.5),
              size: Size(0.8, 0.8),
              rotation: -math.pi / 2,
            ),
            LayerMaskKeyframe(
              time: Duration(seconds: 2),
              center: Offset(1.35, 0.5),
              size: Size(0.8, 0.8),
              rotation: math.pi / 2,
            ),
          ],
        );
        double leftEdge(LayerMask mask) => editorMaskOutlineOn(
          mask.at(playhead),
          boxSize,
        ).map((point) => point.dx).reduce(math.min);
        expect(leftEdge(turning), lessThan(boxSize.width));

        await tester.pumpWidget(
          buildEditor(initialMask: turning, keyframeTime: playhead),
        );
        await tester.pump();
        final label = l10nOf(tester).videoEditorShapeMaskCornersLabel;
        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .singleWhere((slider) => slider.semanticLabel!.startsWith(label))
            .onChanged!(1);
        await tester.pump();

        expect(changes.last!.cornerRadius, 1);
        expect(leftEdge(changes.last!), lessThan(boxSize.width));
      });

      testWidgets('stays on the item when it is softened while its last point '
          'there is dragged off', (tester) async {
        const beside = LayerMask(
          shape: LayerMaskShape.custom,
          center: Offset(1.35, 0.5),
          size: Size(0.8, 0.8),
          points: [Offset(0, 0.5), Offset(0.5, 0), Offset(1, 0), Offset(1, 1)],
        );
        await tester.pumpWidget(buildEditor(initialMask: beside));
        await tester.pump();

        final finger = await tester.startGesture(const Offset(290, 300));
        await finger.moveBy(const Offset(30, 0));
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        final label = l10nOf(tester).videoEditorShapeMaskSoftnessLabel;
        tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .singleWhere((slider) => slider.semanticLabel!.startsWith(label))
            .onChanged!(0.5);
        await finger.up();
        await tester.pump();

        expect(changes.last!.feather, 0.5);
        expect(
          editorMaskOutlineOn(
            changes.last!,
            boxSize,
          ).map((point) => point.dx).reduce(math.min),
          lessThan(boxSize.width),
        );
      });

      testWidgets(
        'stays on the item when a tap adds a point to a rounded edge',
        (tester) async {
          const small = Size(24, 20);
          const middle = Offset(200, 230);
          final item = (
            size: small,
            transform: Matrix4.translationValues(
              middle.dx - small.width / 2,
              middle.dy - small.height / 2,
              0,
            ),
          );
          // Dips onto the item in its middle, where only the curve keeps it.
          final dipping = withEditorMaskPoints(
            const LayerMask(shape: LayerMaskShape.custom, cornerRadius: 1),
            [
              for (final point in const [
                Offset(-160, -180),
                Offset(0, 60),
                Offset(160, -180),
                Offset(160, 180),
                Offset(-160, 180),
              ])
                point + small.center(Offset.zero),
            ],
            boxSize: small,
          );
          bool showsOnItem(LayerMask mask) => !Path.combine(
            PathOperation.intersect,
            Path()..addPolygon(editorMaskOutlineOn(mask, small), true),
            Path()..addRect(Offset.zero & small),
          ).getBounds().isEmpty;
          expect(showsOnItem(dipping), isTrue);

          await tester.pumpWidget(
            buildEditor(initialMask: dipping, item: item),
          );
          await tester.pump();
          await tester.tapAt(middle + const Offset(80, -60));
          await tester.pump();

          expect(changes.last!.points, hasLength(6));
          expect(showsOnItem(changes.last!), isTrue);
        },
      );

      testWidgets('is not touched any more by a point still held off the item '
          'when the editor is left', (tester) async {
        const beside = LayerMask(
          shape: LayerMaskShape.custom,
          center: Offset(1.35, 0.5),
          size: Size(0.8, 0.8),
          points: [Offset(0, 0.5), Offset(0.5, 0), Offset(1, 0), Offset(1, 1)],
        );
        var isLeft = false;
        final changesAfter = <LayerMask?>[];
        await tester.pumpWidget(
          testMaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  await Navigator.of(context).push<MaskEditorResult>(
                    MaterialPageRoute(
                      builder: (_) => VideoEditorMaskEditorView(
                        initialMask: beside,
                        resolveGeometry: () => geometry,
                        canvasChanges: ValueNotifier<int>(0),
                        onChanged: (result) =>
                            (isLeft ? changesAfter : changes).add(result.mask),
                      ),
                    ),
                  );
                  isLeft = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        final finger = await tester.startGesture(const Offset(290, 300));
        await finger.moveBy(const Offset(30, 0));
        await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        expect(changes, isNotEmpty);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await finger.cancel();
        await tester.pumpAndSettle();

        expect(isLeft, isTrue);
        expect(changesAfter, isEmpty);
      });

      testWidgets('is not closed by a finger still on its first point when '
          'the editor is left', (tester) async {
        var isLeft = false;
        final changesAfter = <LayerMask?>[];
        await tester.pumpWidget(
          testMaterialApp(
            home: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  await Navigator.of(context).push<MaskEditorResult>(
                    MaterialPageRoute(
                      builder: (_) => VideoEditorMaskEditorView(
                        initialMask: null,
                        resolveGeometry: () => geometry,
                        canvasChanges: ValueNotifier<int>(0),
                        onChanged: (result) =>
                            (isLeft ? changesAfter : changes).add(result.mask),
                      ),
                    ),
                  );
                  isLeft = true;
                },
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskCustom);
        await tapAll(tester, const [
          Offset(140, 200),
          Offset(260, 200),
          Offset(200, 300),
        ]);
        await tester.startGesture(const Offset(140, 200));
        await tester.pump();

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(isLeft, isTrue);
        expect(changesAfter, isEmpty);
      });

      testWidgets('is still being drawn when a setting of the shape before it '
          'changes while it fades out', (tester) async {
        await tester.pumpWidget(
          buildEditor(
            initialMask: const LayerMask(shape: LayerMaskShape.rectangle),
          ),
        );
        await tester.pump();
        final l10n = l10nOf(tester);
        await tapTile(tester, l10n.videoEditorShapeMaskCustom);
        final sliders = tester
            .widgetList<DivineSlider>(find.byType(DivineSlider))
            .toList();
        expect(sliders, hasLength(2));
        changes.clear();

        for (final slider in sliders) {
          slider.onChanged!(1);
        }
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorShapeMaskDrawHint), findsOne);
        expect(changes, isEmpty);
      });

      testWidgets('stays inverted when a second finger lands beside a held '
          'point', (tester) async {
        await tester.pumpWidget(buildEditor(initialMask: square));
        await tester.pump();

        final held = await tester.startGesture(topLeft);
        await tester.pump();
        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskInvert);
        final second = await tester.startGesture(bottomRight);
        await tester.pump();
        await second.up();
        await held.up();
        await tester.pump();

        expect(changes.last!.invert, isTrue);
      });

      testWidgets('leaves another shape on the item by way of a linear one', (
        tester,
      ) async {
        final around = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(2, 1.5)),
          LayerMaskKeyframe(time: Duration(seconds: 2), size: Size(0.4, 0.2)),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: around));
        await tester.pump();
        final l10n = l10nOf(tester);

        await tapTile(tester, l10n.videoEditorShapeMaskLinear);
        await tapTile(tester, l10n.videoEditorShapeMaskRectangle);

        final shown = changes.last!.at(Duration.zero);
        expect(shown.shape, LayerMaskShape.rectangle);
        expect(shown.size.width, lessThanOrEqualTo(1));
        expect(shown.size.height, lessThanOrEqualTo(1));
      });

      testWidgets('leaves another shape that stays on the item at every '
          'keyframe', (tester) async {
        const end = Duration(seconds: 2);
        final around = square.withKeyframes(const [
          LayerMaskKeyframe(time: Duration.zero, size: Size(2, 1.5)),
          LayerMaskKeyframe(
            time: end,
            center: Offset(1.1, 0.5),
            size: Size(0.4, 0.2),
          ),
        ]);
        await tester.pumpWidget(buildEditor(initialMask: around));
        await tester.pump();

        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskRectangle);

        final mask = changes.last!;
        expect(mask.shape, LayerMaskShape.rectangle);
        expect(mask.keyframes.map((k) => k.time), [Duration.zero, end]);
        for (final time in [Duration.zero, end]) {
          final shown = mask.at(time);
          expect(fitEditorMask(shown, boxSize).size, shown.size);
          expect(
            shown.center.dx + shown.size.width / 2,
            lessThanOrEqualTo(1.0001),
          );
        }
        expect(mask.at(Duration.zero).size.width, closeTo(1, 1e-9));
      });
    });

    group('keyframes', () {
      const circle = LayerMask(shape: LayerMaskShape.ellipse);
      const second = Duration(seconds: 1);
      final moving = circle.withKeyframes(const [
        LayerMaskKeyframe(time: Duration.zero, center: Offset(0.3, 0.5)),
        LayerMaskKeyframe(
          time: Duration(seconds: 2),
          center: Offset(0.7, 0.5),
        ),
      ]);

      Finder keyframeButton(WidgetTester tester) => find.bySemanticsLabel(
        l10nOf(tester).videoEditorShapeMaskKeyframesSemanticLabel,
      );

      testWidgets('offers the keyframes only for a mask', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();

        expect(keyframeButton(tester), findsNothing);

        // A new editor, rather than the same one handed another mask.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();

        expect(keyframeButton(tester), findsOneWidget);
      });

      testWidgets('adds a keyframe at the playhead from the sheet, holding '
          'the shape there', (tester) async {
        await tester.pumpWidget(
          buildEditor(initialMask: circle, keyframeTime: second),
        );
        await tester.pump();

        await tester.tap(keyframeButton(tester));
        await tester.pumpAndSettle();
        expect(find.byType(LayerKeyframesSheet), findsOneWidget);
        expect(
          find.text(l10nOf(tester).videoEditorShapeMaskKeyframesHint),
          findsOneWidget,
        );
        await tester.tap(find.text(l10nOf(tester).videoEditorKeyframeAdd));
        await tester.pumpAndSettle();

        expect(find.byType(LayerKeyframesSheet), findsNothing);
        expect(changes.single!.keyframes, [
          LayerMaskKeyframe.fromMask(circle, time: second),
        ]);
      });

      testWidgets('moves the shape in a keyframe at the playhead once the '
          'mask has keyframes', (tester) async {
        await tester.pumpWidget(
          buildEditor(initialMask: moving, keyframeTime: second),
        );
        await tester.pump();

        // From where the shape shows at 1 s, halfway between its keyframes,
        // 20 px right on the 200 px wide box.
        await tester.dragFrom(
          const Offset(200, 300),
          const Offset(20, 0),
          touchSlopX: 0,
          touchSlopY: 0,
        );
        await tester.pump();

        final keyframes = changes.last!.keyframes;
        expect(keyframes.map((k) => k.time), [
          Duration.zero,
          second,
          const Duration(seconds: 2),
        ]);
        expect(keyframes[1].center.dx, closeTo(0.6, 0.001));
        expect(keyframes.first, moving.keyframes.first);
        expect(keyframes.last, moving.keyframes.last);
      });

      testWidgets('inverts the whole mask without adding a keyframe', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildEditor(initialMask: moving, keyframeTime: second),
        );
        await tester.pump();

        await tapTile(tester, l10nOf(tester).videoEditorShapeMaskInvert);

        expect(changes.single!.invert, isTrue);
        expect(changes.single!.keyframes, moving.keyframes);
      });

      testWidgets('switches the shape and keeps the keyframes', (tester) async {
        await tester.pumpWidget(
          buildEditor(initialMask: moving, keyframeTime: second),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel(l10nOf(tester).videoEditorShapeMaskHeart),
        );
        await tester.pump();

        expect(changes.single!.shape, LayerMaskShape.heart);
        expect(changes.single!.keyframes, moving.keyframes);
      });

      testWidgets('eases the change the playhead is in along the picked '
          'curve', (tester) async {
        await tester.pumpWidget(
          buildEditor(initialMask: moving, keyframeTime: second),
        );
        await tester.pump();

        await tester.tap(keyframeButton(tester));
        await tester.pumpAndSettle();
        tester
            .widget<CurvePickerRow>(find.byType(CurvePickerRow))
            .onChanged(pve.AnimationCurve.easeInOut);
        await tester.pump();

        expect(
          changes.single!.keyframes.first.curve,
          AnimationCurve.easeInOut,
        );
        expect(changes.single!.keyframes, hasLength(2));
      });

      testWidgets('removes the keyframe at the playhead, leaving the shape '
          'as it showed', (tester) async {
        final single = circle.withKeyframes(const [
          LayerMaskKeyframe(time: second, center: Offset(0.7, 0.5)),
        ]);
        await tester.pumpWidget(
          buildEditor(initialMask: single, keyframeTime: second),
        );
        await tester.pump();

        await tester.tap(keyframeButton(tester));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10nOf(tester).videoEditorKeyframeRemove));
        await tester.pumpAndSettle();

        expect(changes.single!.hasKeyframes, isFalse);
        expect(changes.single!.center, const Offset(0.7, 0.5));
      });
    });

    group('renders', () {
      testWidgets('offers the corners for a rectangle and a custom shape', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildEditor(
            initialMask: const LayerMask(shape: LayerMaskShape.rectangle),
          ),
        );
        await tester.pump();
        final l10n = l10nOf(tester);

        expect(find.text(l10n.videoEditorShapeMaskSoftnessLabel), findsOne);
        expect(find.text(l10n.videoEditorShapeMaskCornersLabel), findsOne);

        await tester.tap(find.bySemanticsLabel(l10n.videoEditorShapeMaskHeart));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoEditorShapeMaskCornersLabel), findsNothing);
        expect(find.text(l10n.videoEditorShapeMaskSoftnessLabel), findsOne);

        // A new editor, rather than the same one handed another mask.
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          buildEditor(
            initialMask: const LayerMask(
              shape: LayerMaskShape.custom,
              points: editorMaskSamplePoints,
            ),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.videoEditorShapeMaskCornersLabel), findsOne);
      });

      testWidgets('fits the panel to its settings, leaving no room above '
          'them', (tester) async {
        final panel = find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.vertical,
        );
        final insets = <double>[];
        for (final (mask, withBackground) in [
          (null, false),
          (const LayerMask(shape: LayerMaskShape.ellipse), false),
          (const LayerMask(shape: LayerMaskShape.rectangle), false),
          (null, true),
          (const LayerMask(shape: LayerMaskShape.rectangle), true),
        ]) {
          // A fresh editor each time: one keeps the mask it opened with.
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            buildEditor(
              initialMask: mask,
              backgroundColor: withBackground ? black : null,
            ),
          );
          await tester.pumpAndSettle();

          final content = find
              .descendant(of: panel, matching: find.byType(Column))
              .first;
          final scrollable = tester.state<ScrollableState>(
            find.descendant(of: panel, matching: find.byType(Scrollable)).first,
          );
          expect(
            tester.getSize(panel).height,
            videoEditorMaskPanelHeight(mask, withBackground: withBackground),
          );
          expect(scrollable.position.maxScrollExtent, 0, reason: '$mask');
          insets.add(
            tester.getTopLeft(content).dy - tester.getTopLeft(panel).dy,
          );
        }

        expect(insets.toSet(), hasLength(1));
      });

      group('at the largest text size on a small phone', () {
        const rectangle = LayerMask(shape: LayerMaskShape.rectangle);
        final german = lookupAppLocalizations(const Locale('de'));

        Future<void> pumpLarge(WidgetTester tester) async {
          tester.view.physicalSize = const Size(375, 667);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          tester.platformDispatcher.textScaleFactorTestValue = 3.12;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(
            buildEditor(
              initialMask: rectangle,
              backgroundColor: black,
              locale: const Locale('de'),
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets('keeps every setting in view', (tester) async {
          await pumpLarge(tester);
          final panel = find.byWidgetPredicate(
            (widget) =>
                widget is SingleChildScrollView &&
                widget.scrollDirection == Axis.vertical,
          );
          final scrollable = tester.state<ScrollableState>(
            find.descendant(of: panel, matching: find.byType(Scrollable)).first,
          );

          expect(scrollable.position.maxScrollExtent, 0);
          expect(
            tester.getSize(panel).height,
            videoEditorMaskPanelHeight(
              rectangle,
              withBackground: true,
              textScaler: const TextScaler.linear(3.12),
            ),
          );
        });

        testWidgets('shows the whole name of every setting and shape', (
          tester,
        ) async {
          await pumpLarge(tester);

          for (final label in [
            german.videoEditorShapeMaskBackgroundLabel,
            german.videoEditorShapeMaskCornersLabel,
            german.videoEditorShapeMaskSoftnessLabel,
            german.videoEditorShapeMaskRectangle,
            german.videoEditorShapeMaskSpeechBubble,
          ]) {
            final paragraph = tester.renderObject<RenderParagraph>(
              find.text(label),
            );
            expect(paragraph.didExceedMaxLines, isFalse, reason: label);
            expect(
              paragraph.size.width,
              greaterThanOrEqualTo(paragraph.textSize.width),
              reason: label,
            );
          }
        });
      });

      testWidgets('offers the background colors only for a clip with a '
          'mask', (tester) async {
        const circle = LayerMask(shape: LayerMaskShape.ellipse);
        await tester.pumpWidget(buildEditor(initialMask: circle));
        await tester.pump();
        final label = l10nOf(tester).videoEditorShapeMaskBackgroundLabel;
        expect(find.text(label), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpWidget(
          buildEditor(initialMask: circle, backgroundColor: black),
        );
        await tester.pump();
        expect(find.text(label), findsOne);

        await tester.tap(
          find.bySemanticsLabel(l10nOf(tester).videoEditorShapeMaskNone),
        );
        await tester.pumpAndSettle();
        expect(find.text(label), findsNothing);
      });

      testWidgets('offers no sliders without a mask', (tester) async {
        await tester.pumpWidget(buildEditor());
        await tester.pump();

        expect(
          find.text(l10nOf(tester).videoEditorShapeMaskSoftnessLabel),
          findsNothing,
        );
      });
    });
  });

  group('maskResizedTowards', () {
    test('stretches the side along the turned shape, keeping its centre', () {
      // Turned a quarter: its width now runs down the box.
      const mask = LayerMask(
        shape: LayerMaskShape.rectangle,
        size: Size(0.2, 0.1),
        rotation: math.pi / 2,
      );

      final stretched = maskResizedTowards(
        mask,
        boxSize,
        const Offset(100, 320),
        horizontal: true,
      );

      // 120 px below the centre is a half width of 120 px.
      expect(stretched.size.width, closeTo(1.2, 0.001));
      expect(stretched.size.height, 0.1);
      expect(stretched.center, mask.center);
    });
  });

  group('maskHandles', () {
    test('sit on the middle of the right and bottom sides', () {
      const mask = LayerMask(
        shape: LayerMaskShape.ellipse,
        size: Size(0.5, 0.25),
      );

      final handles = maskHandles(mask, boxSize);

      expect(handles.width, const Offset(150, 200));
      expect(handles.height, const Offset(100, 250));
    });
  });
}
