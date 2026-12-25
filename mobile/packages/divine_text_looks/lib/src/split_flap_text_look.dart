import 'dart:math' as math;
import 'dart:ui';

import 'package:divine_text_looks/src/letter_stand_in.dart';
import 'package:divine_text_looks/src/look_painting.dart';
import 'package:divine_text_looks/src/look_strength.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show
        CustomTextLayerEffect,
        TextLayerEffect,
        TextLayerEffectContent,
        TextLayerEffectLetter;

/// The board of an old station: every letter sits on a split flap that turns
/// over through others until, one after the other, the right ones show.
class SplitFlapTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SplitFlapTextLook();

  static const Color _black = Color(0xFF000000);
  static const Color _white = Color(0xFFFFFFFF);
  static const Color _flapColor = Color(0xFF1C1F24);

  /// The frames a flap takes to fall.
  static const int _flipFrames = 3;

  /// How many flaps fall before the first letter is right again.
  static const int _firstFlips = 2;

  @override
  String get id => 'divine.splitFlap';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 60;

  /// Every letter right.
  @override
  int get stillFrame => frameCount - 1;

  /// How many flaps fall at the last letter before it is right again.
  static int _lastFlips(TextLayerEffect effect) =>
      6 + (8 * lookStrength(effect)).round();

  /// How many flaps the letter at [index] of [count] goes through before it
  /// is right again.
  static int flipsFor(TextLayerEffect effect, int index, int count) =>
      _firstFlips +
      ((_lastFlips(effect) - _firstFlips) * (index + 1) / count).ceil();

  /// How far a flap overhangs its letter, for text at [fontSize].
  static double _overhang(double fontSize) => fontSize * 0.05;

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) => wholePixels(
    shadowReach(shadows) + Offset(fontSize * 0.1, _overhang(fontSize)),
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
    final letters = content.letters;
    if (letters.isEmpty) {
      _paintWhole(effect, canvas, content, fontSize);
      return;
    }
    final step = frame % frameCount;
    final shown = content.shownLetters;
    int flips(TextLayerEffectLetter letter) =>
        flipsFor(effect, letter.index, letters.length);
    bool isFlipping(TextLayerEffectLetter letter) =>
        step < flips(letter) * _flipFrames;
    // The letter [turns] flaps on. It starts and ends at the right one, so
    // the loop closes.
    String? signAfter(TextLayerEffectLetter letter, int turns) =>
        turns == 0 || turns >= flips(letter)
        ? null
        : letterStandIn(letter, letters, turns);

    final turn = step ~/ _flipFrames;
    final fallen = (step % _flipFrames) / _flipFrames;
    // How much of the falling flap shows: all of it as it lets go and as it
    // lands, none half way, where it stands on its edge.
    final height = math.cos(math.pi * fallen).abs();
    final isTopFalling = fallen < 0.5;

    void half(
      bool Function(TextLayerEffectLetter letter) where,
      int turns, {
      required bool isTop,
      double height = 1,
    }) => content.paintLetters(
      canvas,
      where: where,
      fillColor: effect.color,
      replace: (letter) => signAfter(letter, turns),
      place: (canvas, letter) {
        final flap = _flap(letter.rect, fontSize);
        canvas
          ..stretch(flap.center, 1, height)
          ..clipRect(_half(flap, isTop: isTop));
      },
    );

    _paintFlaps(canvas, content, shown, fontSize);
    content.paintLetters(
      canvas,
      where: (letter) => !isFlipping(letter),
      fillColor: effect.color,
    );
    half(isFlipping, turn + 1, isTop: true);
    half(isFlipping, turn, isTop: false);
    _paintFlaps(
      canvas,
      content,
      shown.where(isFlipping),
      fontSize,
      isTop: isTopFalling,
      height: height,
    );
    half(
      isFlipping,
      isTopFalling ? turn : turn + 1,
      isTop: isTopFalling,
      height: height,
    );

    for (final letter in shown) {
      final flap = _flap(letter.rect, fontSize);
      canvas.drawPath(
        content.bend(
          Path()
            ..moveTo(flap.left, flap.center.dy)
            ..lineTo(flap.right, flap.center.dy),
        ),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = fontSize * 0.03
          ..color = _black.withValues(alpha: 0.75),
      );
    }
  }

  /// The flap behind a letter that takes up [room].
  static Rect _flap(Rect room, double fontSize) => Rect.fromLTRB(
    room.left + fontSize * 0.012,
    room.top - _overhang(fontSize),
    room.right - fontSize * 0.012,
    room.bottom + _overhang(fontSize),
  );

  static Rect _half(Rect flap, {required bool isTop}) => Rect.fromLTRB(
    flap.left,
    isTop ? flap.top : flap.center.dy,
    flap.right,
    isTop ? flap.center.dy : flap.bottom,
  );

  /// Draws the flaps of [letters], both halves unless [isTop] picks one,
  /// squeezed to [height] towards the hinge.
  static void _paintFlaps(
    Canvas canvas,
    TextLayerEffectContent content,
    Iterable<TextLayerEffectLetter> letters,
    double fontSize, {
    bool? isTop,
    double height = 1,
  }) {
    final corner = Radius.circular(fontSize * 0.07);
    for (final top in [
      if (isTop == null) ...[true, false] else isTop,
    ]) {
      final path = Path();
      for (final letter in letters) {
        final flap = _flap(letter.rect, fontSize);
        final half = _half(flap, isTop: top);
        final hinge = flap.center.dy;
        path.addPath(
          content.bend(
            Path()..addRRect(
              RRect.fromRectAndCorners(
                Rect.fromLTRB(
                  half.left,
                  hinge + (half.top - hinge) * height,
                  half.right,
                  hinge + (half.bottom - hinge) * height,
                ),
                topLeft: top ? corner : Radius.zero,
                topRight: top ? corner : Radius.zero,
                bottomLeft: top ? Radius.zero : corner,
                bottomRight: top ? Radius.zero : corner,
              ),
            ),
          ),
          Offset.zero,
        );
      }
      // Light falls on the upper half; a falling flap catches more of it.
      final light = (top ? 0.12 : 0.03) + 0.12 * (1 - height);
      canvas.drawPath(
        path,
        Paint()..color = Color.lerp(_flapColor, _white, light)!,
      );
    }
  }

  /// Draws a text that cannot be taken apart on one flap a line.
  static void _paintWhole(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
  ) {
    for (final line in content.lines) {
      canvas.drawPath(
        content.bend(Path()..addRect(_flap(line, fontSize))),
        Paint()..color = _flapColor,
      );
    }
    content.paintLetters(canvas, fillColor: effect.color);
  }
}
