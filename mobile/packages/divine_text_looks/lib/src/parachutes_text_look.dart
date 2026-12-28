import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/letter_top.dart';
import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// The letters float down into the line, each on a parachute of its own that
/// folds up once it has landed.
class ParachutesTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const ParachutesTextLook();

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _cord = Color(0xFFA7B0BC);

  /// How many frames after the first letter the last one may jump, and the
  /// frames it takes to come down.
  static const int _jumpSpread = 17;
  static const int _fallFrames = 28;

  /// The frames a parachute takes to fold up.
  static const int _foldFrames = 8;

  /// The frames the text takes to fade at the end of the loop.
  static const int _fadeFrames = 8;

  /// How high above a letter its parachute opens, as a share of the font size.
  /// Every other one opens higher, which leaves both room.
  static double _cordShare(int index) => index.isEven ? 0.3 : 0.5;

  @override
  String get id => 'divine.parachutes';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 80;

  /// The last letters still in the air.
  @override
  int get stillFrame => 34;

  /// How far a letter falls, for text at [fontSize].
  static double fall(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.45 + 0.55 * lookStrength(effect));

  /// The size of the parachute of a letter of [width], for text at [fontSize].
  static Size canopy(double fontSize, double width) {
    final across = (width * 1.15).clamp(fontSize * 0.5, fontSize * 1.1);
    return Size(across, math.min(across * 0.6, fontSize * 0.42));
  }

  /// How the letter at [index] of [count] comes down at [frame]: how far above
  /// its place as a share of its [fall], how far it swings in radians, how
  /// strongly it shows, and how far its parachute has folded up.
  ({double above, double angle, double opacity, double folded}) letterAt(
    int frame,
    int index,
    int count,
  ) {
    final step = frame % frameCount;
    // Roughly in reading order, the first one right at the start.
    final delay = index == 0
        ? 0
        : _jumpSpread * (0.6 * index / count + 0.4 * steadyNoise(index, 1));
    final fallen = ((step + 1 - delay) / _fallFrames).clamp(0.0, 1.0);
    final left = 1 - fallen;
    return (
      above: left,
      angle:
          0.13 *
          math.min(1, left * 3) *
          // Close to how its neighbours swing, so they do not collide.
          math.sin(
            2 * math.pi * (step / 24 + index * 0.09) + steadyNoise(index, 2),
          ),
      opacity: math.min(1, fallen * 7),
      folded: ((step + 1 - delay - _fallFrames) / _foldFrames).clamp(0.0, 1.0),
    );
  }

  /// How strongly the whole text shows at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - 1 - frame % frameCount;
    return math.min(1, left / _fadeFrames);
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // On a bent text the letters come from the side too. Odd-indexed canopies
    // open higher (_cordShare 0.5), reaching ~0.9*fontSize above the glyphs.
    final way = fall(effect, fontSize) + fontSize * 0.95;
    return wholePixels(shadowReach(shadows) * 1.2 + Offset(way, way));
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
    content.paintBackground(canvas);
    final area = content.bounds.inflate(fontSize * 2.5);
    canvas.layered(
      area,
      Paint()..color = _white.withValues(alpha: opacityAt(frame)),
      () => _paintLetters(effect, canvas, content, area, fontSize, frame),
    );
  }

  void _paintLetters(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    Rect area,
    double fontSize,
    int frame,
  ) {
    final count = content.letters.length;
    if (count == 0) {
      content.paintLetters(canvas);
      return;
    }
    void place(Canvas canvas, TextLayerEffectLetter letter) {
      final pose = letterAt(frame, letter.index, count);
      // A word drawn whole, as in Arabic, swings less, so its ends stay within
      // reach.
      final share = math.min<double>(
        1,
        fontSize / math.max<double>(1, letter.rect.width),
      );
      canvas
        ..translate(0, -pose.above * fall(effect, fontSize))
        ..turn(_canopyFoot(letter, fontSize), pose.angle * share);
    }

    void group(bool Function(TextLayerEffectLetter letter) where) {
      for (final letter in content.shownLetters.where(where)) {
        final folded = letterAt(frame, letter.index, count).folded;
        if (folded >= 1) continue;
        canvas.onLetter(content, letter, () {
          place(canvas, letter);
          _paintParachute(effect, canvas, letter, fontSize, folded);
        });
      }
      content.paintLetters(canvas, where: where, place: place);
    }

    group((letter) => letterAt(frame, letter.index, count).opacity >= 1);
    for (final letter in content.letters) {
      final opacity = letterAt(frame, letter.index, count).opacity;
      if (opacity <= 0 || opacity >= 1) continue;
      canvas.layered(
        area,
        Paint()..color = _white.withValues(alpha: opacity),
        () => group((other) => other.index == letter.index),
      );
    }
  }

  /// The middle of the lower edge of the parachute of [letter].
  static Offset _canopyFoot(TextLayerEffectLetter letter, double fontSize) =>
      letter.foot - Offset(0, fontSize * (0.7 + _cordShare(letter.index)));

  /// Draws the parachute of [letter], [folded] up so far.
  static void _paintParachute(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectLetter letter,
    double fontSize,
    double folded,
  ) {
    final foot = _canopyFoot(letter, fontSize);
    final knot = letter.foot - Offset(0, letterTop(letter.text) * fontSize);
    final Size(:width, :height) = canopy(fontSize, letter.rect.width);
    if (folded > 0) {
      // It sinks beside the letter as the air goes out of it.
      canvas
        ..translate(folded * width * 0.35, folded * fontSize * 0.4)
        ..stretch(foot, 1 - folded * 0.5, 1 - folded);
    }
    final cord = Paint()
      ..strokeWidth = fontSize * 0.02
      ..color = _cord;
    for (final share in [-1.0, -0.34, 0.34, 1.0]) {
      canvas.drawLine(foot + Offset(share * width / 2, 0), knot, cord);
    }

    // Half ovals inside each other, so the panels meet at the top.
    Path panel(double share) => Path()
      ..addArc(
        Rect.fromCenter(
          center: foot,
          width: width * share,
          height: height * 2,
        ),
        math.pi,
        math.pi,
      )
      ..close();
    for (final (share, color) in [
      (1.0, effect.color),
      (0.66, _white),
      (0.28, effect.color),
    ]) {
      canvas.drawPath(panel(share), Paint()..color = color);
    }
    // Shaded towards its lower edge.
    canvas.drawPath(
      panel(1),
      Paint()
        ..shader = Gradient.linear(
          foot - Offset(0, height),
          foot,
          const [Color(0x00000000), Color(0x40000000)],
        ),
    );
  }
}
