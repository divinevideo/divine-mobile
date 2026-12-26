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

/// Letters on fire: flames lick up from every edge of them.
///
/// The flames are the shape of the letters smeared upwards, in narrow columns
/// that each rise and fall on their own, so they follow any font.
class FireTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const FireTextLook();

  /// The fill of the letters, from top to bottom.
  static const List<Color> _ember = [
    Color(0xFFFFF3B0),
    Color(0xFFFFB703),
    Color(0xFFE85D04),
    Color(0xFF9D0208),
  ];

  /// The flame from its foot to its tip.
  static const List<Color> _flame = [
    Color(0xFFFFD75E),
    Color(0xFFFF9A1F),
    Color(0xFFF2480F),
    Color(0xB3C41A0A),
    Color(0x00800A05),
  ];

  /// How many copies of the letters one flame is smeared from.
  static const int _steps = 12;

  /// How wide a column of flame is, as a share of the font size.
  static const double _columnShare = 0.075;

  @override
  String get id => 'divine.fire';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 30;

  /// How high the flames reach, for text at [fontSize].
  static double height(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.3 + 0.4 * lookStrength(effect));

  /// How high the flame in [column] stands at [frame], from `0` to `1`.
  double flameAt(int column, int frame) {
    final time = 2 * math.pi * loopProgress(frame, frameCount);
    // Waves that each run a whole number of times over the loop, so it
    // closes without a jump.
    final slow = math.sin(column * 0.55 - time);
    final quick = math.sin(column * 1.9 + time * 2);
    final own = math.sin(steadyNoise(column) * 2 * math.pi + time * 3);
    return (0.52 + 0.2 * slow + 0.14 * quick + 0.14 * own).clamp(0.0, 1.0);
  }

  @override
  TextGradient? gradientAt(
    TextLayerEffect effect,
    int frame, {
    required Color textColor,
    TextGradient? gradient,
  }) => const TextGradient(colors: _ember, angle: math.pi / 2);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    Offset(fontSize * 0.1, height(effect, fontSize) + fontSize * 0.1),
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
    content
      ..paintBackground(canvas)
      ..paintShadows(canvas);

    final reach = height(effect, fontSize);
    final area = content.bounds.inflate(reach + fontSize * 0.3);
    final columnWidth = math.max<double>(1, fontSize * _columnShare);
    final columns = (area.width / columnWidth).ceil();
    final heights = [
      for (var column = 0; column < columns; column++) flameAt(column, frame),
    ];

    final softness = fontSize * 0.028;
    canvas.layered(
      area,
      Paint()
        ..imageFilter = ImageFilter.blur(sigmaX: softness, sigmaY: softness),
      () {
        // From the tip down, so the hot foot of the flames covers the rest.
        for (var step = _steps; step >= 0; step--) {
          final share = step / _steps;
          final burning = Path();
          for (var column = 0; column < columns; column++) {
            if (heights[column] < share) continue;
            burning.addRect(
              Rect.fromLTWH(
                area.left + column * columnWidth,
                area.top,
                columnWidth,
                area.height,
              ),
            );
          }
          canvas.clipped(burning, () {
            canvas.tinted(
              area,
              _flameColor(share),
              () => canvas.shifted(
                Offset(0, -reach * share),
                () => content.paintGlyphs(canvas),
              ),
            );
          });
        }
      },
    );
    content.paintGlyphs(canvas);
  }

  static Color _flameColor(double share) {
    final position = share * (_flame.length - 1);
    final from = position.floor().clamp(0, _flame.length - 2);
    return Color.lerp(_flame[from], _flame[from + 1], position - from)!;
  }
}
