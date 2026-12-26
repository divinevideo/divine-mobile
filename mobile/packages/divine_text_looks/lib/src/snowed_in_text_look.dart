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

/// Snow lies on the letters while flakes keep falling.
///
/// The snow is what the letters show above a copy of them moved down, so it
/// lies on whatever faces up, in any font.
class SnowedInTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SnowedInTextLook();

  static const Color _snow = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// How deep the snow lies at its thinnest, as a share of its deepest.
  static const double _thinnest = 0.55;

  /// How many depths the snow lies in.
  static const int _depths = 4;

  @override
  String get id => 'divine.snowedIn';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 60;

  /// How deep the snow lies, for text at [fontSize].
  static double depth(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.07 + 0.08 * lookStrength(effect));

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => TextGradient(
    colors: [effect.color, Color.lerp(effect.color, _black, 0.3)!],
    angle: math.pi / 2,
  );

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    Offset(fontSize * 0.12, depth(effect, fontSize) + fontSize * 0.1),
  );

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
    content.paint(canvas);
    final deep = depth(effect, fontSize);
    final area = content.bounds.inflate(deep + fontSize * 0.3);
    canvas.layered(
      area,
      Paint()
        ..imageFilter = liquid(fontSize * 0.018)
        ..colorFilter = const ColorFilter.mode(_snow, BlendMode.srcIn),
      () {
        for (var level = 0; level < _depths; level++) {
          final share = _thinnest + (1 - _thinnest) * level / (_depths - 1);
          canvas.clipped(_columns(area, fontSize, level), () {
            // Piles up as far above the edge as it hides of the letter.
            canvas.shifted(
              Offset(0, -deep * share * 0.45),
              () => canvas.except(
                area.inflate(deep),
                draw: () => content.paintGlyphs(canvas),
                shape: () => canvas.shifted(
                  Offset(0, deep * share),
                  () => content.paintGlyphs(canvas),
                ),
              ),
            );
          });
        }
      },
    );
    _paintFlakes(canvas, content.bounds, fontSize, frame);
  }

  /// The columns of [area] in which the snow lies at [level].
  static Path _columns(Rect area, double fontSize, int level) {
    final width = fontSize * 0.09;
    final columns = Path();
    for (var i = 0; i * width < area.width; i++) {
      if ((steadyNoise(i, 1) * _depths).floor() != level) continue;
      columns.addRect(
        Rect.fromLTWH(area.left + i * width, area.top, width, area.height),
      );
    }
    return columns;
  }

  void _paintFlakes(Canvas canvas, Rect bounds, double fontSize, int frame) {
    final time = loopProgress(frame, frameCount);
    final count = (bounds.width * bounds.height / (fontSize * fontSize) * 6)
        .ceil()
        .clamp(8, 160);
    for (var i = 0; i < count; i++) {
      // Some flakes fall twice as fast; either way the loop closes.
      final fallen = (time * (1 + i % 2) + steadyNoise(i, 2)) % 1;
      final drift = math.sin(2 * math.pi * (time + steadyNoise(i, 3)));
      final opacity = math.min<double>(1, math.min(fallen, 1 - fallen) * 8);
      canvas.drawCircle(
        Offset(
          bounds.left +
              bounds.width * steadyNoise(i, 4) +
              drift * fontSize * 0.07,
          bounds.top + bounds.height * fallen,
        ),
        fontSize * (0.012 + 0.016 * steadyNoise(i, 5)),
        Paint()..color = _snow.withValues(alpha: 0.9 * opacity),
      );
    }
  }
}
