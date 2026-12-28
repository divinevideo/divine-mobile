import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show CustomTextLayerEffect, TextLayerEffect, TextLayerEffectContent;

/// A whirlwind carries the letters off and sets them down again.
class WhirlwindTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const WhirlwindTextLook();

  /// The frame the first letter is lifted at, how many frames later the last
  /// one may be, and the frames it takes to go.
  static const int _liftFrame = 12;
  static const int _liftSpread = 9;
  static const int _liftFrames = 18;

  /// The same for the way back.
  static const int _landFrame = 42;
  static const int _landSpread = 9;
  static const int _landFrames = 19;

  /// The frames the wind takes to rise before the letters go, and to calm down
  /// after they are back.
  static const int _windFrames = 9;

  /// How many streaks of wind there are from the top to the bottom.
  static const int _streaks = 9;

  /// How flat the circles of the wind look from the side.
  static const double _flat = 0.2;

  @override
  String get id => 'divine.whirlwind';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 80;

  /// The wind around the text just before it lifts the first letter.
  @override
  int get stillFrame => _liftFrame;

  /// How far the letter at [index] is carried off at [frame]: `0` where it
  /// stands in the text, `1` where it is gone.
  double carriedAt(int frame, int index) {
    final step = frame % frameCount;
    final lifted =
        (step - _liftFrame - _liftSpread * steadyNoise(index, 1)) / _liftFrames;
    final landed =
        (step - _landFrame - _landSpread * steadyNoise(index, 2)) / _landFrames;
    final share = landed > 0 ? 1 - landed : lifted;
    return _eased(share.clamp(0.0, 1.0));
  }

  /// How hard the wind blows at [frame], from `0` to `1`.
  double windAt(int frame) {
    final step = frame % frameCount;
    const calm = _landFrame + _landSpread + _landFrames;
    final risen = (step - _liftFrame + _windFrames) / _windFrames;
    final left = (calm - step) / _windFrames;
    return _eased(math.min(risen, left).clamp(0.0, 1.0));
  }

  static double _eased(double share) => share * share * (3 - 2 * share);

  /// How often the letter at [index] goes around before it is gone.
  static double turnsFor(TextLayerEffect effect, int index) =>
      0.7 + 1.1 * lookStrength(effect) + 0.5 * steadyNoise(index, 3);

  /// The circle the wind runs in, [down] from the top of the text at `0` to
  /// its bottom at `1`.
  static ({Offset middle, double radius}) _circle(
    Rect bounds,
    double fontSize,
    double down,
  ) {
    final top = bounds.top - fontSize * 0.2;
    final bottom = bounds.bottom + fontSize * 0.1;
    final widest = (bounds.width * 0.3).clamp(fontSize * 0.5, fontSize * 1.7);
    final narrowest = fontSize * 0.12;
    return (
      middle: Offset(bounds.center.dx, top + (bottom - top) * down),
      radius: narrowest + (widest - narrowest) * math.pow(1 - down, 1.3),
    );
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    shadowReach(shadows) * 1.5 + Offset(fontSize * 0.55, fontSize * 0.7),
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
    content.paintBackground(canvas);
    if (content.lines.isEmpty) return;
    final wind = windAt(frame);
    // The far side of the wind lies behind the letters, the near one before
    // them.
    if (wind > 0) {
      _paintWind(effect, canvas, content, fontSize, frame, wind, isNear: false);
    }
    final bounds = content.bounds;
    final turned = {
      for (final letter in content.letters)
        letter.index: content.standing(letter),
    };
    content.paintLetters(
      canvas,
      where: (letter) => carriedAt(frame, letter.index) < 1,
      place: (canvas, letter) {
        final carried = carriedAt(frame, letter.index);
        if (carried <= 0) return;
        final (:foot, :angle) = turned[letter.index]!;
        // Around the axis, from where the letter stands into a circle of the
        // wind.
        final circle = _circle(
          bounds,
          fontSize,
          0.1 + 0.6 * steadyNoise(letter.index, 4),
        );
        final aside = foot.dx - circle.middle.dx;
        final around = carried * 2 * math.pi * turnsFor(effect, letter.index);
        final radius =
            aside.abs() + (circle.radius - aside.abs()) * math.sqrt(carried);
        // Bound the vertical swirl radius to the funnel circle so wide lines
        // do not swing past [reachFor] vertically.
        final verticalRadius = math.min(radius, circle.radius);
        final side = aside < 0 ? -1.0 : 1.0;
        final way = Offset(
          circle.middle.dx + math.cos(around) * radius * side - foot.dx,
          (circle.middle.dy + fontSize * 0.3 - foot.dy) * carried +
              math.sin(around) * verticalRadius * _flat,
        );
        // On a bent text the letter stands turned, but the wind does not.
        final cos = math.cos(angle);
        final sin = math.sin(angle);
        final small = 1 - math.pow(carried, 2.2).toDouble();
        canvas
          ..translate(way.dx * cos + way.dy * sin, way.dy * cos - way.dx * sin)
          ..turn(
            letter.rect.center,
            around * math.min(1, fontSize / math.max(1, letter.rect.width)),
          )
          ..stretch(letter.rect.center, small, small);
      },
    );
    if (wind > 0) {
      _paintWind(effect, canvas, content, fontSize, frame, wind, isNear: true);
    }
  }

  /// Draws one side of the funnel of wind, [wind] strong.
  void _paintWind(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
    int frame,
    double wind, {
    required bool isNear,
  }) {
    final bounds = content.bounds;
    final step = frame % frameCount;
    for (var i = 0; i < _streaks; i++) {
      final down = i / (_streaks - 1);
      final circle = _circle(bounds, fontSize, down);
      final radius = circle.radius * (0.5 + 0.5 * wind);
      // Its foot wanders.
      final wander = math.sin(step * 0.35 - down * 4) * fontSize * 0.1 * down;
      final oval = Rect.fromCenter(
        center: circle.middle + Offset(wander, 0),
        width: radius * 2,
        height: radius * 2 * _flat,
      );
      // A streak covers part of the way around and runs along it.
      final start = step * (0.55 + 0.12 * steadyNoise(i, 5)) + i * 1.9;
      final from = isNear ? 0.0 : math.pi;
      final path = Path();
      for (final part in [0.0, math.pi]) {
        final (begin, end) = _overlap(start + part, 2.1, from, math.pi);
        if (end > begin) path.addArc(oval, begin, end - begin);
      }
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = fontSize * (isNear ? 0.045 : 0.032)
          ..color = effect.color.withValues(
            alpha: effect.color.a * wind * (isNear ? 0.75 : 0.4),
          ),
      );
    }
  }

  /// The part of the arc of [length] from [start] that lies within the half
  /// circle of [reach] from [from], as the angles it runs between.
  static (double, double) _overlap(
    double start,
    double length,
    double from,
    double reach,
  ) {
    final begin = (start - from) % (2 * math.pi);
    if (begin < reach) {
      return (from + begin, from + math.min(reach, begin + length));
    }
    // Comes around from the other side.
    return (from, from + begin + length - 2 * math.pi);
  }
}
