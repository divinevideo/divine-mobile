import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('font assets', () {
    for (final path in _fontPaths) {
      test('$path contains a valid font signature', () async {
        final file = File(path);
        final bytes = await file.readAsBytes();

        expect(
          bytes.length,
          greaterThanOrEqualTo(4),
          reason: '$path should contain at least a font header.',
        );
        expect(
          _hasKnownFontSignature(bytes),
          isTrue,
          reason: '$path is not a valid TTF/OTF/TTC font file.',
        );
      });

      // A font's own glyph wins over the phone's emoji font, so a heart in it
      // is drawn in the text color instead of red.
      test('$path leaves emoji to the emoji font', () {
        final characters = _mappedCharacters(File(path).readAsBytesSync());
        expect(characters, contains('A'));

        expect(
          characters.where(
            (character) =>
                _emoji.hasMatch(character) && !_textEmoji.hasMatch(character),
          ),
          isEmpty,
          reason: 'Run scripts/strip_font_emoji.py on $path.',
        );
      });
    }
  });
}

const _fontPaths = <String>[
  'assets/fonts/BricolageGrotesque-Bold.ttf',
  'assets/fonts/BricolageGrotesque-ExtraBold.ttf',
  'assets/fonts/ChivoMono-Light.ttf',
  'assets/fonts/Inter-Regular.ttf',
  'assets/fonts/Inter-SemiBold.ttf',
  'assets/fonts/Pacifico-Regular.ttf',
];

// `flutter analyze` rejects this property, but the test runner knows it.
// ignore: valid_regexps
final _emoji = RegExp(r'\p{Extended_Pictographic}', unicode: true);

/// Characters Unicode counts as emoji that people also type as text.
final _textEmoji = RegExp('[©®™↔-↙↩↪▪]');

/// Every character the font has a glyph for, from its `cmap` table.
Set<String> _mappedCharacters(Uint8List font) {
  final data = ByteData.sublistView(font);
  final tableCount = data.getUint16(4);
  final cmap = [
    for (var i = 0; i < tableCount; i++)
      if (String.fromCharCodes(font, 12 + i * 16, 16 + i * 16) == 'cmap')
        data.getUint32(20 + i * 16),
  ].single;

  final characters = <String>{};
  void addRange(int first, int last) {
    for (var code = first; code <= last && code != 0xFFFF; code++) {
      characters.add(String.fromCharCode(code));
    }
  }

  for (var i = 0; i < data.getUint16(cmap + 2); i++) {
    final subtable = cmap + data.getUint32(cmap + 8 + i * 8);
    switch (data.getUint16(subtable)) {
      case 4:
        final segments = data.getUint16(subtable + 6) ~/ 2;
        for (var s = 0; s < segments; s++) {
          final end = subtable + 14 + s * 2;
          final start = end + segments * 2 + 2;
          addRange(data.getUint16(start), data.getUint16(end));
        }
      case 12:
        for (var g = 0; g < data.getUint32(subtable + 12); g++) {
          final group = subtable + 16 + g * 12;
          addRange(data.getUint32(group), data.getUint32(group + 4));
        }
    }
  }
  return characters;
}

bool _hasKnownFontSignature(List<int> bytes) {
  final header = bytes.take(4).toList(growable: false);

  return _matches(header, const [0x00, 0x01, 0x00, 0x00]) ||
      _matches(header, const [0x4F, 0x54, 0x54, 0x4F]) ||
      _matches(header, const [0x74, 0x74, 0x63, 0x66]) ||
      _matches(header, const [0x74, 0x72, 0x75, 0x65]);
}

bool _matches(List<int> actual, List<int> expected) {
  if (actual.length != expected.length) {
    return false;
  }

  for (var index = 0; index < actual.length; index++) {
    if (actual[index] != expected[index]) {
      return false;
    }
  }

  return true;
}
