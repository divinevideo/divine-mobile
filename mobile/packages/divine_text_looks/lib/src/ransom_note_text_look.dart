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

/// Every letter cut out of another magazine and stuck on askew.
class RansomNoteTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const RansomNoteTextLook();

  static const Color _black = Color(0xFF000000);

  /// The scraps: their paper and the ink on it.
  static const List<({Color paper, Color ink})> _scraps = [
    (paper: Color(0xFFF4EFE2), ink: Color(0xFF141414)),
    (paper: Color(0xFFD62828), ink: Color(0xFFFFFFFF)),
    (paper: Color(0xFFFFD60A), ink: Color(0xFF141414)),
    (paper: Color(0xFF1D3557), ink: Color(0xFFFFFFFF)),
    (paper: Color(0xFFF7B2C4), ink: Color(0xFF7A0C2E)),
    (paper: Color(0xFF141414), ink: Color(0xFFFFFFFF)),
    (paper: Color(0xFF8ECAE6), ink: Color(0xFF023047)),
  ];

  @override
  String get id => 'divine.ransomNote';

  /// The scraps are nudged a few times a second, as in a stop motion film.
  @override
  int get frameRate => 4;

  @override
  int get frameCount => 4;

  /// How far a scrap is turned at most, in radians.
  static double tilt(TextLayerEffect effect) =>
      0.05 + 0.13 * lookStrength(effect);

  /// How far a scrap is moved up or down at most, for text at [fontSize].
  static double drift(TextLayerEffect effect, double fontSize) =>
      fontSize * (0.02 + 0.07 * lookStrength(effect));

  /// Which scrap the letter at [index] is on. No two neighbours share one.
  static int scrapAt(int index) =>
      (index * 3 + index ~/ _scraps.length) % _scraps.length;

  /// How the letter at [index] lies at [frame].
  ({double angle, double drop, double scale}) poseAt(
    TextLayerEffect effect,
    double fontSize,
    int frame,
    int index,
  ) {
    double lean(int salt) => 2 * steadyNoise(index, salt) - 1;
    final nudge = 2 * steadyNoise(index * 7 + frame % frameCount, 4) - 1;
    return (
      angle: tilt(effect) * (0.7 * lean(1) + 0.3 * nudge),
      drop: drift(effect, fontSize) * lean(2),
      scale: 1 + 0.1 * lean(3),
    );
  }

  /// How far a scrap goes beyond its letter, for text at [fontSize].
  static double _margin(double fontSize) => fontSize * 0.07;

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    final more = _margin(fontSize) + fontSize * 0.16;
    final lean = math.sin(tilt(effect)) * fontSize;
    return wholePixels(
      shadowReach(shadows) * (1.1 + math.sin(tilt(effect))) +
          Offset(more + lean, more + lean / 2 + drift(effect, fontSize)),
    );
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
    if (content.letters.isEmpty) {
      _paintWhole(canvas, content, fontSize);
      return;
    }

    // A word drawn whole, as in Arabic, is turned less, so its ends stay
    // within reach.
    ({double angle, double drop, double scale}) pose(
      TextLayerEffectLetter letter,
    ) {
      final pose = poseAt(effect, fontSize, frame, letter.index);
      final share = math.min<double>(
        1,
        fontSize / math.max<double>(1, letter.rect.width),
      );
      return (
        angle: pose.angle * share,
        drop: pose.drop,
        scale: 1 + (pose.scale - 1) * share,
      );
    }

    for (final letter in content.shownLetters) {
      final scrap = _scrap(letter, pose(letter), fontSize);
      _paintScrap(
        canvas,
        content.bend(scrap),
        _scraps[scrapAt(letter.index)].paper,
        fontSize,
      );
    }
    for (final (index, scrap) in _scraps.indexed) {
      content.paintLetters(
        canvas,
        where: (letter) => scrapAt(letter.index) == index,
        fillColor: scrap.ink,
        place: (canvas, letter) {
          final (:angle, :drop, :scale) = pose(letter);
          canvas
            ..translate(0, drop)
            ..turn(letter.rect.center, angle)
            ..stretch(letter.rect.center, scale, scale);
        },
      );
    }
  }

  /// The scrap under [letter], cut out by hand.
  static Path _scrap(
    TextLayerEffectLetter letter,
    ({double angle, double drop, double scale}) pose,
    double fontSize,
  ) {
    final room = letter.rect;
    final center = room.center;
    final half = Offset(
      room.width / 2 * pose.scale + _margin(fontSize),
      room.height / 2 * pose.scale,
    );
    double cut(int salt) => steadyNoise(letter.index, salt) * fontSize * 0.08;
    final sin = math.sin(pose.angle);
    final cos = math.cos(pose.angle);
    return Path()..addPolygon([
      for (final (across, down, salt) in const [
        (-1, -1, 10),
        (1, -1, 12),
        (1, 1, 14),
        (-1, 1, 16),
      ])
        () {
          final x = across * (half.dx - cut(salt));
          final y = down * (half.dy - cut(salt + 1));
          return center +
              Offset(x * cos - y * sin, x * sin + y * cos + pose.drop);
        }(),
    ], true);
  }

  static void _paintScrap(
    Canvas canvas,
    Path scrap,
    Color paper,
    double fontSize,
  ) => canvas
    ..drawPath(
      scrap.shift(Offset(fontSize * 0.015, fontSize * 0.035)),
      Paint()
        ..color = _black.withValues(alpha: 0.45)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, fontSize * 0.03),
    )
    ..drawPath(scrap, Paint()..color = paper);

  /// Sticks every line of a text that cannot be taken apart on in one piece.
  static void _paintWhole(
    Canvas canvas,
    TextLayerEffectContent content,
    double fontSize,
  ) {
    final (:paper, :ink) = _scraps.first;
    for (final line in content.lines) {
      _paintScrap(
        canvas,
        content.bend(Path()..addRect(line.inflate(_margin(fontSize)))),
        paper,
        fontSize,
      );
    }
    content.paintLetters(canvas, fillColor: ink);
  }
}
