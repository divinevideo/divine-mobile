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

/// Every letter sits on a reel of a slot machine; the reels spin and stop one
/// after the other at the right ones.
class SlotMachineTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const SlotMachineTextLook();

  static const Color _paper = Color(0xFFFFF6E0);
  static const Color _dark = Color(0xFF3A2408);
  static const Color _brass = Color(0xFFC9922E);

  /// The frame the first reel may stop at, and the one the last has.
  static const int _firstStop = 20;
  static const int _lastStop = 50;

  /// The frames a reel swings back and forth for once it has stopped.
  static const int _settleFrames = 9;

  /// How many steps the shade at the edges of a reel has.
  static const int _shades = 5;

  @override
  String get id => 'divine.slotMachine';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 84;

  /// Every letter right.
  @override
  int get stillFrame => frameCount - 1;

  /// The frame the reel at [index] of [count] stops at.
  static int stopsAt(int index, int count) =>
      _firstStop + ((_lastStop - _firstStop) * (index + 1) / count).round();

  /// How many letters pass by on the reel at [index] of [count] before it
  /// stops: about two a second at most, since large dark letters on the light
  /// reel flash if they pass faster.
  static int turnsFor(TextLayerEffect effect, int index, int count) => math.max(
    2,
    (stopsAt(index, count) * (0.07 + 0.035 * lookStrength(effect))).floor(),
  );

  /// How many letters the reel at [index] of [count] has moved on at [frame].
  double turnedAt(TextLayerEffect effect, int frame, int index, int count) {
    final step = frame % frameCount;
    final stop = stopsAt(index, count);
    final turns = turnsFor(effect, index, count);
    if (step < stop) return turns * step / stop;
    final settled = (step - stop) / _settleFrames;
    if (settled >= 1) return turns.toDouble();
    final left = (1 - settled) * (1 - settled);
    return turns + 0.16 * left * math.sin(settled * 3 * math.pi);
  }

  /// How far the frame goes beyond the reels, for text at [fontSize].
  static double _border(double fontSize) => fontSize * 0.07;

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final border = _border(fontSize) + fontSize * 0.03;
    return wholePixels(shadowReach(shadows) + Offset(border, border));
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
    _paintFrame(canvas, content, fontSize);
    final letters = content.letters;
    if (letters.isEmpty) {
      _paintReels(canvas, content, [
        for (final line in content.lines) _reel(line, fontSize),
      ]);
      content.paintLetters(canvas, fillColor: effect.color);
      return;
    }

    final count = letters.length;
    double turned(TextLayerEffectLetter letter) =>
        turnedAt(effect, frame, letter.index, count);
    // The letter [turns] on. It starts and ends at the right one, so the loop
    // closes.
    String? signAfter(TextLayerEffectLetter letter, int turns) =>
        turns == 0 || turns == turnsFor(effect, letter.index, count)
        ? null
        : letterStandIn(letter, letters, turns);
    bool isTurning(TextLayerEffectLetter letter) => turned(letter) % 1 != 0;

    final reels = [
      for (final letter in content.shownLetters) _reel(letter.rect, fontSize),
    ];
    _paintReels(canvas, content, reels);
    content.paintLetters(
      canvas,
      where: (letter) => !isTurning(letter),
      fillColor: effect.color,
      replace: (letter) => signAfter(letter, turned(letter).round()),
    );
    // One letter leaves at the bottom while the next comes in at the top.
    for (final next in [0, 1]) {
      content.paintLetters(
        canvas,
        where: isTurning,
        fillColor: effect.color,
        replace: (letter) => signAfter(letter, turned(letter).floor() + next),
        place: (canvas, letter) {
          final height = letter.rect.height;
          canvas
            ..clipRect(_reel(letter.rect, fontSize))
            ..translate(0, (turned(letter) % 1 - next) * height);
        },
      );
    }
    _paintShade(canvas, content, reels);
  }

  /// The reel under a letter that takes up [room]. It leaves the frame half of
  /// its border above and below, so the frames of two lines share one.
  static Rect _reel(Rect room, double fontSize) => Rect.fromLTRB(
    room.left + fontSize * 0.014,
    room.top + _border(fontSize) / 2,
    room.right - fontSize * 0.014,
    room.bottom - _border(fontSize) / 2,
  );

  /// Draws the brass frame around every line.
  static void _paintFrame(
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
  ) {
    final border = _border(fontSize);
    // All of a color at once, so the frame of a line does not cut into the
    // one above.
    for (final (color, by, round) in [
      (_dark, border + fontSize * 0.025, fontSize * 0.115),
      (_brass, border, fontSize * 0.09),
      (_dark, 0.0, 0.0),
    ]) {
      for (final line in content.lines) {
        final inside = Rect.fromLTRB(
          line.left,
          line.top + border / 2,
          line.right,
          line.bottom - border / 2,
        );
        canvas.drawPath(
          content.bend(
            Path()..addRRect(
              RRect.fromRectAndRadius(
                inside.inflate(by),
                Radius.circular(round),
              ),
            ),
          ),
          Paint()..color = color,
        );
      }
    }
  }

  static void _paintReels(
    Canvas canvas,
    TextLayerEffectContent content,
    List<Rect> reels,
  ) {
    final path = Path();
    for (final reel in reels) {
      path.addPath(content.bend(Path()..addRect(reel)), Offset.zero);
    }
    canvas.drawPath(path, Paint()..color = _paper);
  }

  /// Darkens [reels] towards their upper and lower edge, where they curve
  /// away.
  static void _paintShade(
    Canvas canvas,
    TextLayerEffectContent content,
    List<Rect> reels,
  ) {
    for (var shade = 1; shade <= _shades; shade++) {
      final path = Path();
      for (final reel in reels) {
        final height = reel.height * 0.22 * shade / _shades;
        for (final edge in [
          Rect.fromLTWH(reel.left, reel.top, reel.width, height),
          Rect.fromLTRB(
            reel.left,
            reel.bottom - height,
            reel.right,
            reel.bottom,
          ),
        ]) {
          path.addPath(content.bend(Path()..addRect(edge)), Offset.zero);
        }
      }
      canvas.drawPath(path, Paint()..color = _dark.withValues(alpha: 0.13));
    }
  }
}
