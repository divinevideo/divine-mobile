import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// A text drawn with a look, as the editor draws a layer that has it.
class RenderedLook {
  const RenderedLook._(this.image, this._bytes, this.reserved);

  /// The picture, with [margin] around the room the layer reserves.
  final ui.Image image;

  final Uint8List _bytes;

  /// The room the layer reserves, in the pixels of [image].
  final Rect reserved;

  /// The space shown around the room the layer reserves.
  static const double margin = 30;

  /// The color at [x], [y].
  Color colorAt(int x, int y) {
    final i = (y * image.width + x) * 4;
    return Color.fromARGB(
      _bytes[i + 3],
      _bytes[i],
      _bytes[i + 1],
      _bytes[i + 2],
    );
  }

  /// How many pixels pass [test], [within] part of the picture.
  int count(bool Function(Color color) test, {Rect? within}) {
    final area = (within ?? Offset.zero & _size).intersect(Offset.zero & _size);
    var count = 0;
    for (var y = area.top.floor(); y < area.bottom.ceil(); y++) {
      for (var x = area.left.floor(); x < area.right.ceil(); x++) {
        if (test(colorAt(x, y))) count++;
      }
    }
    return count;
  }

  Size get _size => Size(image.width.toDouble(), image.height.toDouble());

  /// The box around every pixel that shows more than a trace of something.
  Rect get drawn {
    Rect? box;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        if (_bytes[(y * image.width + x) * 4 + 3] <= 8) continue;
        final pixel = Rect.fromLTWH(x.toDouble(), y.toDouble(), 1, 1);
        box = box?.expandToInclude(pixel) ?? pixel;
      }
    }
    return box ?? Rect.zero;
  }

  /// How many pixels differ from [other], which must be as large.
  int differenceTo(RenderedLook other) {
    expect(other.image.width, image.width);
    expect(other.image.height, image.height);
    var count = 0;
    for (var i = 0; i < _bytes.length; i += 4) {
      for (var channel = 0; channel < 4; channel++) {
        if ((_bytes[i + channel] - other._bytes[i + channel]).abs() > 24) {
          count++;
          break;
        }
      }
    }
    return count;
  }
}

/// Draws [text] with [look] at [frame], its still frame by default, the way
/// the editor draws and captures a layer.
Future<RenderedLook> renderLook(
  WidgetTester tester,
  CustomTextLayerEffect look, {
  String text = 'Hey you',
  Color color = const Color(0xFFFF7640),
  Color textColor = const Color(0xFFFFFFFF),
  double intensity = 1,
  int? frame,
  double fontSize = 40,
  double curvature = 0,
  double outlineWidth = 0,
  List<Shadow> shadows = const [],
  Color? background,
  int? visibleLength,
  String? fontFamily,
  double pixelRatio = 1,
}) async {
  TextLayerEffect.registerCustom(look);
  // CI runs every test file in one process, in random order.
  addTearDown(() => TextLayerEffect.unregisterCustom(look.id));
  final effect = TextLayerEffect.custom(
    look.id,
    color: color,
    intensity: intensity,
  );
  final at = frame ?? effect.stillFrame;
  final outline = effect.outlineFor(
    fontSize,
    width: outlineWidth,
    color: const Color(0xFF0000FF),
  );
  final allShadows = [...shadows, ...effect.shadowsAt(fontSize, frame: at)];
  final widget = RoundedBackgroundText(
    text,
    style: TextStyle(
      fontSize: fontSize,
      color: textColor,
      fontFamily: fontFamily,
      shadows: allShadows,
    ),
    maxTextWidth: double.infinity,
    enableHitBoxCorrection: true,
    reserveEffectSpace: true,
    backgroundColor: background,
    outlineWidth: outline.width,
    outlineColor: outline.color,
    gradient: effect.gradientAt(at, textColor: textColor),
    curvature: curvature,
    visibleLength: visibleLength,
    effectReach: effect.reachFor(fontSize, shadows: shadows),
    effectPaint: effect.paintsText
        ? TextLayerEffectPaint(effect: effect, fontSize: fontSize, frame: at)
        : null,
  );
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(child: UnconstrainedBox(child: widget)),
    ),
  );
  final finder = find.byWidget(widget);
  final size = tester.getSize(finder);
  final rendered = await tester.runAsync(() async {
    final image = await widget.toImage(
      tester.element(finder),
      size: size,
      pixelRatio: pixelRatio,
      bounds: (Offset.zero & size).inflate(RenderedLook.margin),
    );
    final data = await image.toByteData(
      format: ui.ImageByteFormat.rawStraightRgba,
    );
    return RenderedLook._(
      image,
      data!.buffer.asUint8List(),
      Rect.fromLTWH(
        RenderedLook.margin * pixelRatio,
        RenderedLook.margin * pixelRatio,
        size.width * pixelRatio,
        size.height * pixelRatio,
      ),
    );
  });
  addTearDown(rendered!.image.dispose);
  return rendered;
}

/// Checks that a loop of [frameCount] frames closes without a jump: the step
/// from its last frame back to its first is no larger than the steps inside
/// it. [difference] measures the step from one frame to another.
///
/// Comparing the frame after the last one with the first cannot fail: a look
/// wraps it back to the first.
void expectClosedLoop(
  int frameCount,
  num Function(int from, int to) difference,
) {
  final inside = [
    for (var frame = 1; frame < frameCount; frame++)
      difference(frame - 1, frame),
  ].reduce(math.max);
  expect(inside, greaterThan(0));
  // A steady motion takes its largest step anywhere, the seam included.
  expect(difference(frameCount - 1, 0), lessThanOrEqualTo(inside * 1.1));
}

/// How bright [color] is, from `0` to `1`.
double brightness(Color color) =>
    math.max(color.r, math.max(color.g, color.b)) * color.a;
