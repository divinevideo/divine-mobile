// ABOUTME: Draws the emoji the emoji mosaic is made of into one picture, with a
// ABOUTME: table of the closest emoji for each colour, for its picker tile.

import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:openvine/utils/emoji_picture.dart';

/// An emoji's side in the atlas, in pixels.
const emojiAtlasGlyph = 48;

/// How many emoji lie across the atlas and down it.
const emojiAtlasSide = 16;

/// How many shades of each channel the atlas's table tells apart.
const emojiAtlasShades = 16;

/// How wide an emoji is drawn, in pixels, so none reaches the next cell.
const _drawn = 46.0;

/// The emoji of the atlas, in its order.
///
/// The native `EmojiAtlas` on Android, iOS and macOS draws the same ones, so
/// the tile shows what the effect does.
final List<String> emojiAtlasEmoji = List.unmodifiable(
  '''
😀 😂 😍 🥳 😎 🤩 😴 🤢 🤮 🥶 🥵 😡 😈 👿 👻 💀
👽 🤖 💩 🎃 😺 🙈 🐵 🐶 🐺 🦊 🦝 🐱 🦁 🐯 🐴 🦄
🦓 🦌 🐮 🐷 🐗 🐭 🐹 🐰 🐻 🐨 🐼 🐸 🐲 🐔 🐧 🐦
🐤 🦆 🦉 🦇 🐝 🐛 🦋 🐌 🐞 🐜 🦗 🕷 🦂 🐢 🐍 🦎
🐙 🦑 🦐 🦀 🐡 🐠 🐟 🐬 🐳 🐋 🦈 🐊 🐅 🐆 🦍 🐘
🦏 🐪 🦒 🐃 🐂 🐄 🐎 🐖 🐏 🐑 🐐 🐕 🐩 🐈 🐓 🦃
🕊 🐇 🐁 🐀 🐿 🦔 🌵 🎄 🌲 🌳 🌴 🌱 🌿 ☘️ 🍀 🍃
🍂 🍁 🍄 🌾 💐 🌷 🌹 🥀 🌺 🌸 🌼 🌻 🌞 🌝 🌚 🌕
🌑 🌍 🌎 💫 ⭐️ 🌟 ✨ ⚡️ 🔥 🌪 🌈 ☀️ ⛅️ ☁️ 🌧 ❄️
⛄️ 💧 💦 🌊 🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🍈 🍒 🍑
🥭 🍍 🥥 🥝 🍅 🍆 🥑 🥦 🥬 🥒 🌶 🌽 🥕 🥔 🍠 🥐
🍞 🥖 🥨 🧀 🥚 🍳 🥞 🥓 🥩 🍗 🍔 🍟 🍕 🌭 🥪 🌮
🌯 🥗 🍝 🍜 🍣 🍱 🍚 🍙 🍘 🍡 🍧 🍨 🍦 🥧 🧁 🍰
🎂 🍮 🍭 🍬 🍫 🍿 🍩 🍪 🌰 🥜 🍯 🥛 ☕️ 🍵 🥤 🍺
🍷 🍸 🍹 ⚽️ 🏀 🏈 ⚾️ 🎾 🏐 🎱 🏓 🎨 🎬 🎤 🎧 🎹
🥁 🎷 🎸 🎻 🎲 🎯 🎳 🎮 🚗 🚕 🚙 🚌 🚓 🚑 🚒 🚜
'''
      .trim()
      .split(RegExp(r'\s+')),
);

/// Draws [emojiAtlasEmoji] in this phone's emoji font: 16 by 16 of them, and
/// below them a table that names the three closest for each of 16 x 16 x 16
/// colours, blue in 16 squares side by side, red across and green down. A pixel
/// of the table holds their numbers in red, green and blue.
Future<ui.Image> drawEmojiAtlas() async {
  final emoji = await _drawEmoji();
  final ByteData? drawn;
  try {
    drawn = await emoji.toByteData();
  } finally {
    emoji.dispose();
  }
  if (drawn == null) throw StateError('The emoji atlas has no pixels');
  final pixels = await compute(_withTable, drawn.buffer.asUint8List());
  final atlas = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    pixels,
    _width,
    _width + emojiAtlasShades,
    ui.PixelFormat.rgba8888,
    atlas.complete,
  );
  return atlas.future;
}

/// How wide the atlas is, and how high without its table, in pixels.
const int _width = emojiAtlasGlyph * emojiAtlasSide;

Future<ui.Image> _drawEmoji() {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final trial = _paragraphOf(emojiAtlasEmoji.first, 100);
  final fontSize = 100 * _drawn / trial.longestLine;
  trial.dispose();
  for (final (index, emoji) in emojiAtlasEmoji.indexed) {
    final paragraph = _paragraphOf(emoji, fontSize);
    final cell = ui.Rect.fromLTWH(
      index % emojiAtlasSide * emojiAtlasGlyph * 1.0,
      index ~/ emojiAtlasSide * emojiAtlasGlyph * 1.0,
      emojiAtlasGlyph * 1.0,
      emojiAtlasGlyph * 1.0,
    );
    canvas
      ..save()
      ..clipRect(cell)
      ..drawParagraph(
        paragraph,
        cell.center -
            ui.Offset(paragraph.longestLine / 2, paragraph.height / 2),
      )
      ..restore();
    paragraph.dispose();
  }
  final picture = recorder.endRecording();
  return picture.toImage(_width, _width).whenComplete(picture.dispose);
}

ui.Paragraph _paragraphOf(String emoji, double fontSize) =>
    (ui.ParagraphBuilder(
        ui.ParagraphStyle(fontFamily: emojiFontFamily, fontSize: fontSize),
      )..addText(emoji)).build()
      ..layout(const ui.ParagraphConstraints(width: double.infinity));

/// [pixels] of the drawn emoji with the table below them.
Uint8List _withTable(Uint8List pixels) {
  final table = emojiTableOf(emojiColoursOf(pixels));
  final atlas = Uint8List(_width * (_width + emojiAtlasShades) * 4)
    ..setAll(0, pixels);
  const across = emojiAtlasShades * emojiAtlasShades;
  for (final (index, names) in table.indexed) {
    final at = ((_width + index ~/ across) * _width + index % across) * 4;
    atlas
      ..setAll(at, names)
      ..[at + 3] = 255;
  }
  return atlas;
}

/// An emoji's own colour, and the share of its cell it covers, all from 0 to 1.
typedef EmojiColour = ({double red, double green, double blue, double cover});

/// Each emoji's own colour in the atlas's [pixels], RGBA and premultiplied.
@visibleForTesting
List<EmojiColour> emojiColoursOf(Uint8List pixels) => [
  for (var index = 0; index < emojiAtlasSide * emojiAtlasSide; index++)
    _colourOf(pixels, index),
];

EmojiColour _colourOf(Uint8List pixels, int index) {
  final sum = [0, 0, 0, 0];
  for (var y = 0; y < emojiAtlasGlyph; y++) {
    final row =
        (index ~/ emojiAtlasSide * emojiAtlasGlyph + y) * _width +
        index % emojiAtlasSide * emojiAtlasGlyph;
    for (var at = row * 4; at < (row + emojiAtlasGlyph) * 4; at++) {
      sum[at % 4] += pixels[at];
    }
  }
  final cover = sum[3] == 0 ? 1 : sum[3];
  return (
    red: sum[0] / cover,
    green: sum[1] / cover,
    blue: sum[2] / cover,
    cover: sum[3] / (255 * emojiAtlasGlyph * emojiAtlasGlyph),
  );
}

/// The three numbers each pixel of the table holds, row by row, for emoji of
/// these [colours].
@visibleForTesting
List<List<int>> emojiTableOf(List<EmojiColour> colours) => [
  for (var green = 0; green < emojiAtlasShades; green++)
    for (var blue = 0; blue < emojiAtlasShades; blue++)
      for (var red = 0; red < emojiAtlasShades; red++)
        closestEmoji(
          red / (emojiAtlasShades - 1),
          green / (emojiAtlasShades - 1),
          blue / (emojiAtlasShades - 1),
          colours,
        ),
];

/// The numbers of the three emoji of [colours] closest to a colour, the closest
/// first: by how far their channels and their brightness lie from it, with a
/// small advantage for one that fills more of its cell. One that fills less
/// than 30% is never taken.
@visibleForTesting
List<int> closestEmoji(
  double red,
  double green,
  double blue,
  List<EmojiColour> colours,
) {
  final names = [0, 0, 0];
  final far = [double.infinity, double.infinity, double.infinity];
  for (final (index, colour) in colours.indexed) {
    if (colour.cover <= 0.3) continue;
    final dr = colour.red - red;
    final dg = colour.green - green;
    final db = colour.blue - blue;
    final light = 0.3 * dr + 0.59 * dg + 0.11 * db;
    final distance =
        2 * dr * dr +
        3 * dg * dg +
        1.5 * db * db +
        3 * light * light +
        0.12 * (1 - colour.cover);
    final place = far.indexWhere((other) => distance < other);
    if (place < 0) continue;
    names
      ..insert(place, index)
      ..removeLast();
    far
      ..insert(place, distance)
      ..removeLast();
  }
  return names;
}
