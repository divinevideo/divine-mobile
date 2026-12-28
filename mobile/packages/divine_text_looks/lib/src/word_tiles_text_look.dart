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

/// Someone lays the text letter by letter in wooden tiles, as in a word game.
class WordTilesTextLook extends CustomTextLayerEffect {
  /// Creates the look.
  const WordTilesTextLook();

  /// The color of a light wood, which the look starts in.
  static const Color wood = Color(0xFFF0D29B);

  static const Color _white = Color(0xFFFFFFFF);
  static const Color _black = Color(0xFF000000);

  /// The frame the last tile lies at, and the frames each takes to land.
  static const int _lastFrame = 36;
  static const int _landFrames = 5;

  /// The frames the tiles take to fade at the end of the loop.
  static const int _fadeFrames = 8;

  @override
  String get id => 'divine.wordTiles';

  @override
  int get frameRate => 20;

  @override
  int get frameCount => 80;

  /// The whole text laid.
  @override
  int get stillFrame => _lastFrame + 1;

  /// How far a tile lies askew at most, in radians.
  static double tilt(TextLayerEffect effect) =>
      0.02 + 0.09 * lookStrength(effect);

  /// How the tile at [index] of [count] lies at [frame]: how far it is above
  /// the table, from `1` where it is let go to `0`, and how strongly it shows.
  ({double above, double opacity}) tileAt(int frame, int index, int count) {
    // A short text is not laid slower than a tile every three frames.
    final delay = math.min(
      3,
      (_lastFrame - _landFrames) / math.max(1, count - 1),
    );
    final landed = (frame % frameCount + 1 - index * delay) / _landFrames;
    final share = landed.clamp(0.0, 1.0);
    return (above: 1 - share * share, opacity: math.min(1, share * 2.5));
  }

  /// How strongly the whole text shows at [frame], from `0` to `1`.
  double opacityAt(int frame) {
    final left = frameCount - 1 - frame % frameCount;
    return math.min(1, left / _fadeFrames);
  }

  /// How many points the tile of [letter] is worth.
  static int pointsFor(String letter) {
    const common = 'aeioulnrst';
    final small = letter.toLowerCase();
    if (common.contains(small)) return 1;
    return 2 + (steadyNoise(small.runes.first, 9) * 8).floor();
  }

  /// The tiles of [letters] by the letter they are for. The letters of a word
  /// share the room it has evenly, so its tiles are all the same size.
  static Map<int, Rect> tilesFor(
    List<TextLayerEffectLetter> letters,
    double fontSize,
  ) {
    final sorted =
        [
          for (final letter in letters)
            if (letter.text.trim().isNotEmpty) letter,
        ]..sort((a, b) {
          final row = a.baseline.compareTo(b.baseline);
          return row == 0 ? a.rect.left.compareTo(b.rect.left) : row;
        });
    final words = <List<TextLayerEffectLetter>>[];
    for (final letter in sorted) {
      final before = words.lastOrNull?.last;
      final isNext =
          before != null &&
          before.baseline == letter.baseline &&
          letter.rect.left - before.rect.right < fontSize * 0.05;
      isNext ? words.last.add(letter) : words.add([letter]);
    }
    final tiles = <int, Rect>{};
    for (final word in words) {
      final left = word.first.rect.left;
      final right = word.map((l) => l.rect.right).reduce(math.max);
      final room = (right - left) / word.length;
      final width = math.max(fontSize * 0.1, room - fontSize * 0.035);
      for (final (index, letter) in word.indexed) {
        final height = math.min(
          math.max(room * 1.2, fontSize * 0.82),
          fontSize * 1.05,
        );
        tiles[letter.index] = Rect.fromCenter(
          center: Offset(
            left + (index + 0.5) * room,
            letter.baseline - fontSize * 0.32,
          ),
          width: width,
          height: height,
        );
      }
    }
    return tiles;
  }

  @override
  Offset reachFor(
    TextLayerEffect effect,
    double fontSize, {
    List<Shadow> shadows = const [],
  }) {
    // The shadow of a tile held above the table.
    return wholePixels(
      shadowReach(shadows) * 1.35 + Offset(fontSize * 0.5, fontSize * 0.6),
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
    final ink = _inkOn(effect.color);
    if (content.letters.isEmpty) {
      for (final line in content.lines) {
        canvas.drawPath(
          content.bend(Path()..addRect(line.inflate(fontSize * 0.06))),
          Paint()..color = effect.color,
        );
      }
      content.paintLetters(canvas, fillColor: ink);
      return;
    }
    final area = content.bounds.inflate(fontSize * 1.6);
    canvas.layered(
      area,
      Paint()..color = _white.withValues(alpha: opacityAt(frame)),
      () => _paintTiles(effect, canvas, content, area, ink, fontSize, frame),
    );
  }

  void _paintTiles(
    TextLayerEffect effect,
    Canvas canvas,
    TextLayerEffectContent content,
    Rect area,
    Color ink,
    double fontSize,
    int frame,
  ) {
    final letters = content.shownLetters;
    if (letters.isEmpty) return;
    // The letters still to come keep their room, so a tile does not change its
    // size while the text types itself out.
    final tiles = tilesFor(content.letters, fontSize);
    final total = content.letters.length;
    ({double above, double opacity}) at(TextLayerEffectLetter letter) =>
        tileAt(frame, letter.index, total);

    void place(Canvas canvas, TextLayerEffectLetter letter) {
      final tile = tiles[letter.index]!;
      // A word drawn whole, as in Arabic, lies straighter and lower, so its
      // ends stay within reach.
      final share = math.min<double>(1, fontSize / math.max(1, tile.width));
      final size = 1 + 0.35 * at(letter).above * share;
      canvas
        ..turn(
          tile.center,
          tilt(effect) * share * (2 * steadyNoise(letter.index, 1) - 1),
        )
        ..stretch(tile.center, size, size);
    }

    void group(bool Function(TextLayerEffectLetter letter) where) {
      for (final letter in letters.where(where)) {
        canvas.onLetter(content, letter, () {
          place(canvas, letter);
          _paintTile(
            canvas,
            tiles[letter.index]!,
            letter,
            effect.color,
            ink,
            fontSize,
            above: at(letter).above,
          );
        });
      }
      content.paintLetters(
        canvas,
        where: (letter) => tiles.containsKey(letter.index) && where(letter),
        fillColor: ink,
        place: (canvas, letter) {
          place(canvas, letter);
          final tile = tiles[letter.index]!;
          final size = math.min(
            0.68,
            tile.width * 0.8 / math.max(1, letter.rect.width),
          );
          // Off the middle, which leaves room for the points.
          canvas
            ..translate(
              tile.center.dx - letter.rect.center.dx - fontSize * 0.03,
              -fontSize * 0.04,
            )
            ..stretch(
              Offset(letter.rect.center.dx, tile.center.dy),
              size,
              size,
            );
        },
      );
    }

    group((letter) => at(letter).opacity >= 1);
    for (final letter in letters) {
      final opacity = at(letter).opacity;
      if (opacity <= 0 || opacity >= 1) continue;
      canvas.layered(
        area,
        Paint()..color = _white.withValues(alpha: opacity),
        () => group((other) => other.index == letter.index),
      );
    }
  }

  /// What can be read on [color].
  static Color _inkOn(Color color) => color.computeLuminance() > 0.3
      ? Color.lerp(color, _black, 0.84)!
      : Color.lerp(color, _white, 0.88)!;

  static void _paintTile(
    Canvas canvas,
    Rect tile,
    TextLayerEffectLetter letter,
    Color color,
    Color ink,
    double fontSize, {
    required double above,
  }) {
    final corner = Radius.circular(fontSize * 0.07);
    final thick = Offset(0, fontSize * 0.055);
    RRect rounded(Rect rect) => RRect.fromRectAndRadius(rect, corner);
    canvas
      ..drawRRect(
        rounded(tile.shift(thick * (1.5 + above))),
        Paint()
          ..color = _black.withValues(alpha: 0.4)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            fontSize * (0.03 + 0.04 * above),
          ),
      )
      ..drawRRect(
        rounded(tile.shift(thick)),
        Paint()..color = Color.lerp(color, _black, 0.42)!,
      )
      ..drawRRect(
        rounded(tile),
        Paint()..color = Color.lerp(color, _white, 0.4)!,
      )
      ..drawRRect(
        rounded(
          Rect.fromLTRB(
            tile.left + fontSize * 0.012,
            tile.top + fontSize * 0.02,
            tile.right,
            tile.bottom,
          ),
        ),
        Paint()..color = color,
      );
    _paintGrain(canvas, tile, letter.index, color, fontSize);

    final points =
        (ParagraphBuilder(ParagraphStyle(textAlign: TextAlign.right))
              ..pushStyle(
                TextStyle(
                  color: ink,
                  fontSize: fontSize * 0.17,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              )
              ..addText('${pointsFor(letter.text)}'))
            .build()
          ..layout(ParagraphConstraints(width: tile.width));
    canvas.drawParagraph(
      points,
      Offset(
        tile.left - fontSize * 0.045,
        tile.bottom - fontSize * 0.04 - points.height,
      ),
    );
    points.dispose();
  }

  /// Draws the grain of the wood of the tile at [index].
  static void _paintGrain(
    Canvas canvas,
    Rect tile,
    int index,
    Color color,
    double fontSize,
  ) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = fontSize * 0.014
      ..color = Color.lerp(color, _black, 0.3)!.withValues(alpha: 0.35);
    for (var line = 0; line < 4; line++) {
      final seed = index * 4 + line;
      final y =
          tile.top +
          tile.height * (line + 0.3 + 0.5 * steadyNoise(seed, 2)) / 4;
      final bow = (steadyNoise(seed, 3) - 0.5) * fontSize * 0.14;
      canvas.drawPath(
        Path()
          ..moveTo(tile.left, y)
          ..quadraticBezierTo(tile.center.dx, y + bow, tile.right, y + bow / 2),
        paint,
      );
    }
  }
}
