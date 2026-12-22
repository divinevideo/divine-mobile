import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group(BadgeRelaysUnansweredException, () {
    test('keeps relay addresses out of its text, which gets logged', () {
      const private = 'wss://me:hunter2@nos.lol/?key=hunter2';

      final refusal = BadgeRelaysUnansweredException(const [private]);

      expect(refusal.relays, const [private]);
      expect(refusal.toString(), contains('No complete answer from 1 '));
      expect(refusal.toString(), isNot(contains('hunter2')));
    });
  });
}
