// ABOUTME: Writes the glyph atlas the video editor's camcorder and security
// ABOUTME: cam effects draw their text from, into assets/effects/date_stamp_glyphs.png.
//
// Run from mobile/:
//
//   dart tools/generate_date_stamp_glyphs.dart
//
// The PNG is 228x16: nineteen cells of 12x16 side by side, one per character
// of `dateStampGlyphCharacters` (`0123456789./-RECAM:`), in that order. Each
// cell holds a 5x7 character in the blocky dot-matrix font of a camcorder's
// on-screen display, drawn two texels to a dot, with a one-texel border
// around it. Red holds the character and green the character grown by one
// texel in every direction, half a dot, which the renderers
// (`CamcorderVideoEffect` and `CctvVideoEffect` on Android, iOS and macOS,
// and `shaders/camcorder.frag` and `shaders/cctv.frag` for the picker tiles)
// darken behind it as its outline, so the stamp reads on any picture while
// the gaps inside a character stay open. The renderers read it at texel centres, so its dots
// stay square at any size. The glyphs are drawn here rather than taken from a
// font, so they look the same on every platform.

import 'dart:io';
import 'dart:typed_data';

import 'generate_ascii_glyphs.dart' show encodePng;

/// A character's columns and rows of dots.
const glyphWidth = 5;
const glyphHeight = 7;

/// Texels to a dot, along each side.
const dotTexels = 2;

/// A cell's columns and rows of texels, its one-texel border included.
const int cellWidth = glyphWidth * dotTexels + 2;
const int cellHeight = glyphHeight * dotTexels + 2;

/// The characters, in atlas order, each seven rows of five from the top: `#`
/// inked, `.` not. New ones only ever go at the end, so the glyphs the
/// renderers already draw keep their cell.
const Map<String, List<String>> glyphs = {
  '0': ['.###.', '#...#', '#..##', '#.#.#', '##..#', '#...#', '.###.'],
  '1': ['..#..', '.##..', '..#..', '..#..', '..#..', '..#..', '.###.'],
  '2': ['.###.', '#...#', '....#', '...#.', '..#..', '.#...', '#####'],
  '3': ['.###.', '#...#', '....#', '..##.', '....#', '#...#', '.###.'],
  '4': ['...#.', '..##.', '.#.#.', '#..#.', '#####', '...#.', '...#.'],
  '5': ['#####', '#....', '####.', '....#', '....#', '#...#', '.###.'],
  '6': ['..##.', '.#...', '#....', '####.', '#...#', '#...#', '.###.'],
  '7': ['#####', '....#', '...#.', '..#..', '.#...', '.#...', '.#...'],
  '8': ['.###.', '#...#', '#...#', '.###.', '#...#', '#...#', '.###.'],
  '9': ['.###.', '#...#', '#...#', '.####', '....#', '...#.', '.##..'],
  '.': ['.....', '.....', '.....', '.....', '.....', '.##..', '.##..'],
  '/': ['.....', '....#', '...#.', '..#..', '.#...', '#....', '.....'],
  '-': ['.....', '.....', '.....', '#####', '.....', '.....', '.....'],
  'R': ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'],
  'E': ['#####', '#....', '#....', '####.', '#....', '#....', '#####'],
  'C': ['.###.', '#...#', '#....', '#....', '#....', '#...#', '.###.'],
  'A': ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'],
  'M': ['#...#', '##.##', '#.#.#', '#.#.#', '#...#', '#...#', '#...#'],
  ':': ['.....', '.##..', '.##..', '.....', '.##..', '.##..', '.....'],
};

void main() {
  final width = cellWidth * glyphs.length;
  final pixels = Uint8List(width * cellHeight * 3);
  var index = 0;
  for (final MapEntry(key: name, value: rows) in glyphs.entries) {
    if (rows.length != glyphHeight ||
        rows.any((row) => row.length != glyphWidth)) {
      stderr.writeln('"$name" is not $glyphWidth by $glyphHeight');
      exit(1);
    }
    // Whether the texel at (x, y) of the character, inside the border, lies
    // in an inked dot.
    bool inked(int x, int y) =>
        x >= 0 &&
        x < glyphWidth * dotTexels &&
        y >= 0 &&
        y < glyphHeight * dotTexels &&
        rows[y ~/ dotTexels][x ~/ dotTexels] == '#';
    for (var y = 0; y < cellHeight; y++) {
      for (var x = 0; x < cellWidth; x++) {
        // The cell's border is the texel around the character.
        final gx = x - 1;
        final gy = y - 1;
        var outlined = false;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            if (inked(gx + dx, gy + dy)) outlined = true;
          }
        }
        final i = (y * width + index * cellWidth + x) * 3;
        pixels
          ..[i] = inked(gx, gy) ? 255 : 0
          ..[i + 1] = outlined ? 255 : 0
          ..[i + 2] = 0;
      }
    }
    index++;
  }
  final out = File('assets/effects/date_stamp_glyphs.png')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(encodePng(pixels, width, cellHeight));
  stdout.writeln('Wrote ${out.path}');
}
