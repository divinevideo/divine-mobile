import 'package:divine_text_looks/src/letter_stand_in.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/letter_content.dart';

void main() {
  group('letterStandIn', () {
    /// Everything shown over a while in place of the letter at [index].
    Set<String?> shown(String text, int index) {
      final letters = LetterContent(text).letters;
      return {
        for (var step = 0; step < 60; step++)
          letterStandIn(letters[index], letters, step),
      };
    }

    test('stays in the script of the letter in a mixed text', () {
      expect(shown('abc1дя', 4), {'д', 'я'});
    });

    test('leaves signs and emoji as they are', () {
      expect(shown('a,😀', 1), {null});
      expect(shown('a,😀', 2), {null});
    });
  });

  group('isSign', () {
    test('tells letters and digits from signs and emoji', () {
      for (final text in ['a', 'Z', '7', 'é', 'я', '字']) {
        expect(isSign(text), isFalse, reason: text);
      }
      for (final text in [',', '!', ' ', '…', '。', '！', '؟', '😀']) {
        expect(isSign(text), isTrue, reason: text);
      }
    });
  });
}
