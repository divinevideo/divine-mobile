// ABOUTME: Tests for the sounds the app no longer ships as files: each
// ABOUTME: names its published copy and the event publishing it.

import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  group('movedBundledSounds', () {
    final hash = RegExp(r'^[0-9a-f]{64}$');

    test("names a file on Divine's media server by its hash", () {
      for (final MapEntry(key: id, value: sound)
          in movedBundledSounds.entries) {
        final url = Uri.parse(sound.url);
        expect(url.isScheme('https'), isTrue, reason: id);
        expect(url.host, 'media.divine.video', reason: id);
        expect(url.pathSegments.single, matches(hash), reason: id);
      }
    });

    test('ties each to the event that publishes it', () {
      for (final MapEntry(key: id, value: sound)
          in movedBundledSounds.entries) {
        expect(NostrHexUtils.isValidEventId(sound.eventId), isTrue, reason: id);
      }
    });

    test('names a different file and event for each sound', () {
      final sounds = movedBundledSounds.values;

      expect(
        sounds.map((sound) => sound.url).toSet(),
        hasLength(sounds.length),
      );
      expect(
        sounds.map((sound) => sound.eventId).toSet(),
        hasLength(sounds.length),
      );
    });
  });
}
