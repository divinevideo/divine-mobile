import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// Kernels of corn on the line that burst into the letters, each in a puff of
/// popcorn.
class PopcornTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const PopcornTextLook();

  /// The color of buttered popcorn, which the look starts in.
  static const Color butter = Color(0xFFFFE6A8);

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _caramel = Color(0xFF8A5316);
  static const Color _corn = Color(0xFFF2A71B);
  static const Color _cornShade = Color(0xFFB96A0C);

  /// The frame the first kernel may pop at, and how many frames later the last
  /// one may.
  static const int _firstPop = 7;
  static const int _popSpread = 28;

  /// The frames a letter takes to burst open, and those it is in the air for.
  static const int _burstFrames = 5;
  static const int _hopFrames = 11;

  /// The frame the letters start to go at, and the frames they take.
  static const int _leaveFrame = 68;
  static const int _leaveFrames = 7;

  /// How many puffs a letter sits in, more of them if it is a word drawn
  /// whole, and how many crumbs fly off.
  static const int _puffs = 8;
  static const int _crumbs = 7;

  @override
  String get id => 'divine.popcorn';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 80;

  /// Every letter popped.
  @override
  int get stillFrame => _firstPop + _popSpread + _hopFrames;

  /// The frame the kernel at [index] pops at.
  static double popsAt(int index) =>
      _firstPop + _popSpread * steadyNoise(index, 1);

  /// How high a letter hops, for text at [fontSize].
  static double hop(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.25 + 0.35 * lookStrength(effect));

  /// How large a puff is, for text at [fontSize].
  static double puffSize(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.15 + 0.07 * lookStrength(effect));

  /// How the letter at [index] is at [frame]: how large, how far up as a share
  /// of its [hop], and how far it is turned in radians.
  ({double size, double up, double angle}) letterAt(int frame, int index) {
    final step = frame % frameCount;
    final since = step - popsAt(index);
    if (since < 0) return (size: 0, up: 0, angle: 0);
    final burst = math.min<double>(1, since / _burstFrames);
    final air = math.min<double>(1, since / _hopFrames);
    final gone = ((step - _leaveFrame) / _leaveFrames).clamp(0.0, 1.0);
    // Bursts a little too large and then settles.
    final open = burst < 1
        ? 1.18 * math.sin(burst * math.pi / 2)
        : 1 + 0.18 * (1 - air);
    return (
      size: open * (1 - gone * gone),
      up: 4 * air * (1 - air),
      angle: (1 - air) * (2 * steadyNoise(index, 2) - 1) * 1.6,
    );
  }

  /// How large the kernel at [index] is at [frame], from `0` to `1`, and how
  /// far it is shaken aside, from `-1` to `1`.
  ({double size, double shake}) kernelAt(int frame, int index) {
    final step = frame % frameCount;
    final left = popsAt(index) - step;
    if (left > 0) {
      // It shakes harder the closer it is to popping.
      final heat = (1 - left / (_firstPop + _popSpread)).clamp(0.0, 1.0);
      return (size: 1, shake: heat * math.sin(step * 2.4 + index));
    }
    final back = (step - _leaveFrame - _leaveFrames + 3) / 5;
    return (size: back.clamp(0.0, 1.0), shake: 0);
  }

  @override
  ({double width, Color color}) outlineFor(
    TextLayerEffect effect,
    double fontSize, {
    required double width,
    required Color color,
  }) => width > 0
      ? (width: width, color: color)
      : (width: fontSize * 0.055, color: _caramel);

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // On a bent text the letters hop to the side too.
    final way = hop(effect, fontSize) + fontSize * 0.3;
    return wholePixels(shadowReach(shadows) * 1.6 + Offset(way, way));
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
    void place(Canvas canvas, TextLayerEffectLetter letter) {
      final pose = letterAt(frame, letter.index);
      // A word drawn whole, as in Arabic, turns less, so its ends stay within
      // reach.
      final share = math.min<double>(
        1,
        fontSize / math.max<double>(1, letter.rect.width),
      );
      final middle = _middle(letter, fontSize);
      canvas
        ..translate(0, -pose.up * hop(effect, fontSize))
        ..turn(middle, pose.angle * share)
        ..stretch(middle, pose.size, pose.size);
    }

    bool isOpen(TextLayerEffectLetter letter) =>
        letterAt(frame, letter.index).size > 0;

    for (final letter in content.shownLetters) {
      canvas.onLetter(content, letter, () {
        _paintKernel(canvas, letter, fontSize, frame);
        _paintCrumbs(effect, canvas, letter, fontSize, frame);
        if (!isOpen(letter)) return;
        place(canvas, letter);
        _paintPuffs(effect, canvas, letter, fontSize);
      });
    }
    content.paintLetters(canvas, where: isOpen, place: place);
  }

  /// The middle of the puff [letter] sits in.
  static Offset _middle(TextLayerEffectLetter letter, double fontSize) =>
      letter.foot - Offset(0, fontSize * 0.33);

  void _paintKernel(
    Canvas canvas,
    TextLayerEffectLetter letter,
    double fontSize,
    int frame,
  ) {
    final (:size, :shake) = kernelAt(frame, letter.index);
    if (size <= 0) return;
    final width = fontSize * 0.1 * size;
    final foot =
        letter.foot + Offset(shake * fontSize * 0.03, -fontSize * 0.02);
    canvas
      ..save()
      ..turn(foot, 0.5 * (steadyNoise(letter.index, 3) - 0.5) + shake * 0.12);
    // Round at the top and pointed where it was on the cob.
    final kernel = Path()
      ..moveTo(foot.dx, foot.dy)
      ..cubicTo(
        foot.dx - width * 0.7,
        foot.dy - width * 0.5,
        foot.dx - width * 1.35,
        foot.dy - width * 2.5,
        foot.dx,
        foot.dy - width * 2.5,
      )
      ..cubicTo(
        foot.dx + width * 1.35,
        foot.dy - width * 2.5,
        foot.dx + width * 0.7,
        foot.dy - width * 0.5,
        foot.dx,
        foot.dy,
      );
    canvas
      ..drawPath(kernel, Paint()..color = _corn)
      ..drawPath(
        kernel,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = fontSize * 0.02
          ..color = _cornShade,
      )
      ..drawCircle(
        foot - Offset(width * 0.3, width * 1.8),
        width * 0.24,
        Paint()..color = _white.withValues(alpha: 0.8),
      )
      ..restore();
  }

  /// Draws what flies off [letter] as it pops.
  void _paintCrumbs(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectLetter letter,
    double fontSize,
    int frame,
  ) {
    final flown =
        (frame % frameCount - popsAt(letter.index)) / (_hopFrames + 1);
    if (flown <= 0 || flown >= 1) return;
    final middle = _middle(letter, fontSize);
    for (var i = 0; i < _crumbs; i++) {
      final seed = letter.index * _crumbs + i;
      final way = Offset.fromDirection(
        2 * math.pi * (i + steadyNoise(seed, 4)) / _crumbs,
        fontSize * (0.35 + 0.2 * steadyNoise(seed, 5)),
      );
      canvas.drawCircle(
        middle + way * flown + Offset(0, flown * flown * fontSize * 0.25),
        fontSize * 0.04 * (1 - flown),
        Paint()..color = effect.color,
      );
    }
  }

  static void _paintPuffs(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectLetter letter,
    double fontSize,
  ) {
    final middle = _middle(letter, fontSize);
    final size = puffSize(effect, fontSize);
    final width = letter.rect.width;
    final rings = math.max(1, (width / fontSize / 0.8).round());
    final across = math.max(width / rings / 2 - size * 0.35, size * 0.5);
    final puffs = [
      for (var i = 0; i < _puffs * rings; i++)
        () {
          final seed = letter.index * _puffs + i;
          final angle = 2 * math.pi * (i + 0.5 * steadyNoise(seed, 6)) / _puffs;
          final ring = (i ~/ _puffs + 0.5) / rings - 0.5;
          return (
            at:
                middle +
                Offset(
                  ring * width + math.cos(angle) * across,
                  math.sin(angle) * fontSize * 0.27,
                ),
            size: size * (0.85 + 0.35 * steadyNoise(seed, 7)),
          );
        }(),
    ];
    void circles(Color color, double Function(double size) radius, Offset by) {
      final path = Path();
      for (final puff in puffs) {
        path.addOval(
          Rect.fromCircle(
            center: puff.at + by * size,
            radius: radius(puff.size),
          ),
        );
      }
      canvas.drawPath(path, Paint()..color = color);
    }

    final color = effect.color;
    final shade = Color.lerp(color, _caramel, 0.4)!;
    circles(shade, (size) => size + fontSize * 0.022, Offset.zero);
    // What the rings leave open in their middle.
    canvas.drawRect(
      Rect.fromCenter(
        center: middle,
        width: math.max(width - size, across),
        height: fontSize * 0.5,
      ),
      Paint()..color = color,
    );
    circles(color, (size) => size, Offset.zero);
    circles(
      Color.lerp(color, _white, 0.55)!,
      (size) => size * 0.62,
      const Offset(-0.18, -0.22),
    );
  }
}
