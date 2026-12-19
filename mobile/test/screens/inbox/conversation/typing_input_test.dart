// ABOUTME: Tests for isTypingInput, the rule that decides which composer
// ABOUTME: text changes count as the person typing a message.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/screens/inbox/conversation/typing_input.dart';

void main() {
  group('isTypingInput', () {
    test('is true when a character is added to empty text', () {
      expect(isTypingInput(previous: '', current: 'h'), isTrue);
    });

    test('is true when text grows', () {
      expect(isTypingInput(previous: 'hel', current: 'hell'), isTrue);
    });

    test('is true when pasted text lengthens the draft', () {
      expect(isTypingInput(previous: 'hi ', current: 'hi there'), isTrue);
    });

    test('is true when a space is appended', () {
      expect(isTypingInput(previous: 'hello', current: 'hello '), isTrue);
    });

    test('is false when a character is replaced by another', () {
      expect(isTypingInput(previous: 'abc', current: 'abd'), isFalse);
    });

    test('is false when a character is deleted', () {
      expect(isTypingInput(previous: 'hell', current: 'hel'), isFalse);
    });

    test('is false when the composer is cleared', () {
      expect(isTypingInput(previous: 'hello', current: ''), isFalse);
    });

    test('is false when the text has not changed', () {
      expect(isTypingInput(previous: 'hello', current: 'hello'), isFalse);
    });

    test('is false when both are empty', () {
      expect(isTypingInput(previous: '', current: ''), isFalse);
    });

    test('is false when the text starts with a slash', () {
      expect(isTypingInput(previous: '', current: '/'), isFalse);
      expect(isTypingInput(previous: '/he', current: '/hel'), isFalse);
    });

    test('is true when a slash is not the first character', () {
      expect(isTypingInput(previous: 'and', current: 'and/'), isTrue);
    });
  });
}
