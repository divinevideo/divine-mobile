import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// Letters covered in the small mirrors of a disco ball, which catch the
/// light one after the other.
class DiscoBallTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const DiscoBallTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _joint = Color(0xFF232A38);

  /// How large a mirror is with the joint beside it, as a share of the font
  /// size, and how many there are at most.
  static const double _mirrorShare = 0.115;
  static const int _mostMirrors = 5000;

  /// How many colors of light fall on the mirrors, and how brightly.
  static const int _lights = 5;
  static const int _shades = 8;

  /// How bright a mirror is once it throws the light straight back.
  static const double _glint = 0.96;

  @override
  String get id => 'divine.discoBall';

  @override
  int get frameRate => 15;

  @override
  int get frameCount => 45;

  @override
  int get stillFrame => 8;

  /// How bright the mirror [index] is at [frame], from `0` to `1`.
  double shineAt(int index, int frame) =>
      0.5 +
      0.5 *
          math.sin(
            2 *
                math.pi *
                (loopProgress(frame, frameCount) * (1 + index % 2) +
                    steadyNoise(index, 1)),
          );

  /// How far a sparkle reaches from its middle at most, for text at
  /// [fontSize].
  static double sparkle(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.12 + 0.2 * lookStrength(effect));

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.018, color: _white);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final reach = sparkle(effect, fontSize);
    return wholePixels(Offset(reach, reach));
  }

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
    // Slanted letters reach past the text.
    final area = content.bounds.inflate(fontSize * 0.3);
    canvas.masked(
      area,
      draw: () => _paintMirrors(effect.color, canvas, area, fontSize, frame),
      mask: () => content.paintFill(canvas),
    );
    _paintSparkles(effect, canvas, content, fontSize, frame);
  }

  void _paintMirrors(
    Color color,
    Canvas canvas,
    Rect area,
    double fontSize,
    int frame,
  ) {
    canvas.drawRect(area, Paint()..color = _joint);
    final mirror = squareSize(
      area,
      fontSize * _mirrorShare,
      most: _mostMirrors,
    );
    final columns = (area.width / mirror).ceil();
    final progress = 2 * math.pi * loopProgress(frame, frameCount);
    // Mirrors of the same color are drawn together. The last shade is a glint.
    final centers = [
      for (var i = 0; i < _lights * (_shades + 1); i++) <double>[],
    ];
    for (var row = 0; row * mirror < area.height; row++) {
      for (var column = 0; column < columns; column++) {
        final index = row * columns + column;
        final shine = shineAt(index, frame);
        final light =
            0.5 + 0.5 * math.sin(column * 0.24 + row * 0.35 - progress);
        final shade = shine > _glint ? _shades : (shine * _shades).floor();
        centers[(light * (_lights - 1)).round() * (_shades + 1) + shade]
          ..add(area.left + (column + 0.5) * mirror)
          ..add(area.top + (row + 0.5) * mirror);
      }
    }
    // The other light is the picked one with its channels swapped, so a white
    // one stays white.
    final other = Color.from(
      alpha: 1,
      red: color.g,
      green: color.b,
      blue: color.r,
    );
    for (final (index, mirrors) in centers.indexed) {
      if (mirrors.isEmpty) continue;
      final light = Color.lerp(
        color,
        other,
        index ~/ (_shades + 1) / (_lights - 1),
      )!;
      final shade = index % (_shades + 1) / _shades;
      canvas.dots(
        mirrors,
        mirror * 0.86,
        Paint()
          ..strokeCap = StrokeCap.square
          ..color = shade < 0.5
              ? Color.lerp(_joint, light, 0.45 + 1.1 * shade)!
              : Color.lerp(light, _white, 2 * shade - 1)!,
      );
    }
  }

  void _paintSparkles(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    int frame,
  ) {
    final reach = sparkle(effect, fontSize);
    for (final letter in content.shownLetters) {
      final index = letter.index;
      // About every other letter has one.
      if (index > 0 && steadyNoise(index, 2) < 0.5) continue;
      final twinkle = math.sin(
        2 * math.pi * (loopProgress(frame, frameCount) + steadyNoise(index, 3)),
      );
      if (twinkle <= 0) continue;
      final aside = (steadyNoise(index, 4) - 0.5) * 0.7;
      final middle = content.bentPoint(
        letter.foot +
            Offset(
              math.min(letter.rect.width, fontSize) * aside,
              -fontSize * (0.25 + 0.4 * steadyNoise(index, 5)),
            ),
      );
      canvas.drawPath(
        _star(middle, reach * twinkle * twinkle),
        Paint()..color = _white,
      );
    }
  }

  /// A star with four thin rays of [reach] around [middle].
  static Path _star(Offset middle, double reach) => Path()
    ..addPolygon([
      for (var i = 0; i < 8; i++)
        middle +
            Offset.fromDirection(i * math.pi / 4, i.isEven ? reach : reach / 9),
    ], true);
}
