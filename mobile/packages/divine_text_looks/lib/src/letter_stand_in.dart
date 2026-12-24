import 'package:divine_text_looks/src/look_painting.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show TextLayerEffectLetter;

const String _upper = 'ABCDEFGHKLMNPRSTUVXYZ';
const String _lower = 'abcdeghknopqrsuvxyz';
const String _digits = '0123456789';

/// What a look that rattles through letters shows in place of [letter] at
/// [step]: a letter of its kind, or another one of [letters], those of the
/// whole text, for a script that has no kind here.
///
/// `null` for punctuation, other signs and emoji, which stay as they are.
String? letterStandIn(
  TextLayerEffectLetter letter,
  List<TextLayerEffectLetter> letters,
  int step,
) {
  final noise = steadyNoise(letter.index * 31 + step, 7);
  String pick(String from) => from[(noise * from.length).floor()];

  final text = letter.text;
  if (isSign(text)) return null;
  if (_isBetween(text, 'A', 'Z')) return pick(_upper);
  if (_isBetween(text, 'a', 'z')) return pick(_lower);
  if (_isBetween(text, '0', '9')) return pick(_digits);
  final others = [
    for (final other in letters)
      if (!_hasKind(other.text) && !isSign(other.text)) other.text,
  ];
  return others[(noise * others.length).floor()];
}

/// Punctuation and symbols of any script, such as the full stop of Chinese.
final RegExp _sign = RegExp(r'^[\p{P}\p{S}]', unicode: true);

/// Whether [text] is punctuation, another sign or an emoji.
bool isSign(String text) {
  final rune = text.runes.first;
  if (rune < 0xC0) return !_hasKind(text);
  return (rune >= 0x2000 && rune < 0x2C00) ||
      (rune >= 0x1F000 && rune < 0x20000) ||
      _sign.hasMatch(text);
}

/// Whether [text] is one of the letters and digits that are replaced by
/// others of their kind.
bool _hasKind(String text) =>
    _isBetween(text, 'A', 'Z') ||
    _isBetween(text, 'a', 'z') ||
    _isBetween(text, '0', '9');

bool _isBetween(String text, String first, String last) =>
    text.length == 1 && text.compareTo(first) >= 0 && text.compareTo(last) <= 0;
