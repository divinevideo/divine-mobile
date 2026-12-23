import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextGradient,
        TextLayerEffect,
        TextLayerEffectContent;

/// Letters cut from a leopard's coat that slowly pulls past behind them.
class LeopardTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const LeopardTextLook();

  /// The color of a leopard's coat, which the look starts in.
  static const Color coat = Color(0xFFF2A33A);

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How many spots the coat moves on by over the loop, after which its
  /// pattern repeats.
  static const int _repeat = 9;

  @override
  String get id => 'divine.leopard';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How far apart the spots lie, for text at [fontSize].
  static double spacing(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.15 + 0.1 * lookStrength(effect));

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [
      Color.lerp(effect.color, _white, 0.35)!,
      Color.lerp(effect.color, _black, 0.08)!,
    ],
    angle: math.pi / 2,
  );

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      // Spots that lie on the edge would eat into the letters without it.
      : (width: fontSize * 0.03, color: _spotColor(effect));

  static Color _spotColor(TextLayerEffect effect) =>
      Color.lerp(effect.color, _black, 0.87)!;

  @override
  bool get paintsContent => true;

  @override
  void paintContent(
    TextLayerEffect effect,
    Canvas canvas,
    Size size, {
    required double fontSize,
    required int frame,
    required TextLayerEffectContent content,
  }) {
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);

    final area = content.bounds.inflate(fontSize * 0.3);
    final (:rings, :middles) = _spots(effect, area, fontSize, frame);
    canvas.layered(area, Paint(), () {
      content.paintGlyphs(canvas);
      canvas
        ..drawPath(
          middles,
          Paint()
            // On the letters only.
            ..blendMode = BlendMode.srcATop
            ..color = Color.lerp(effect.color, _black, 0.4)!,
        )
        ..drawPath(
          rings,
          Paint()
            ..blendMode = BlendMode.srcATop
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = spacing(effect, fontSize) * 0.24
            ..color = _spotColor(effect),
        );
    });
  }

  /// The spots in [area] at [frame]: each a darker middle in a ring broken in
  /// two or three places.
  ({Path rings, Path middles}) _spots(
    TextLayerEffect effect,
    Rect area,
    double fontSize,
    int frame,
  ) {
    final gap = spacing(effect, fontSize);
    final height = gap * 0.86;
    final moved = loopProgress(frame, frameCount) * _repeat * gap;
    final columns = (area.width / gap).ceil() + _repeat + 1;
    final rows = (area.height / height).ceil() + 1;
    final rings = Path();
    final middles = Path();
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        final seed = (column % _repeat) * 131 + row;
        final center =
            area.topLeft +
            Offset(
              (column - _repeat + (row.isOdd ? 0.5 : 0)) * gap +
                  moved +
                  (steadyNoise(seed, 1) - 0.5) * gap * 0.35,
              (row + (steadyNoise(seed, 2) - 0.5) * 0.35) * height,
            );
        if (center.dx < area.left - gap || center.dx > area.right + gap) {
          continue;
        }
        final spot = Rect.fromCenter(
          center: center,
          width: gap * (0.52 + 0.2 * steadyNoise(seed, 3)),
          height: gap * (0.44 + 0.2 * steadyNoise(seed, 4)),
        );
        middles.addOval(spot.deflate(gap * 0.06));
        final pieces = steadyNoise(seed, 5) < 0.4 ? 2 : 3;
        final turn = steadyNoise(seed, 6) * 2 * math.pi;
        for (var piece = 0; piece < pieces; piece++) {
          rings.addArc(
            spot,
            turn + piece * 2 * math.pi / pieces,
            2 * math.pi / pieces * 0.58,
          );
        }
      }
    }
    return (rings: rings, middles: middles);
  }
}
