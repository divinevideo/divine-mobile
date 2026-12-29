import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/extensions/song_tracks_extensions.dart';

AudioEvent _track(
  String id, {
  String? url,
  String? originalUrl,
  String? anchorClipId,
}) => AudioEvent(
  id: id,
  pubkey: 'p',
  createdAt: 1,
  url: url ?? '/$id.mp3',
  originalUrl: originalUrl,
  anchorClipId: anchorClipId,
);

void main() {
  final first = _track('first-1');
  final second = _track('second-2');
  final voiceOver = _track('${AudioEvent.voiceOverIdPrefix}_3');
  final clipSound = _track('${AudioEvent.localExtractedMarker}_4');

  group('lastSong', () {
    test('is the song added last', () {
      expect([first, second].lastSong, equals(second));
    });

    test('passes over voice-overs and the sound of the clips', () {
      final anchored = _track('video_5', anchorClipId: 'clip');

      expect(
        [first, voiceOver, clipSound, anchored].lastSong,
        equals(first),
      );
      expect([voiceOver, clipSound, anchored].lastSong, isNull);
    });
  });

  group('withoutSong', () {
    test('drops only the song, wherever it is', () {
      expect(
        [first, voiceOver, second].withoutSong(first),
        equals([voiceOver, second]),
      );
    });

    test('drops every piece the song was split into', () {
      final piece = _track('first-1_copy_9', url: first.url);
      final withEffect = _track(
        'first-1_copy_9_fx1',
        url: '/processed.m4a',
        originalUrl: first.url,
      );

      expect(
        [first, piece, withEffect, second].withoutSong(piece),
        equals([second]),
      );
      expect(
        [first, piece, withEffect, second].withoutSong(withEffect),
        equals([second]),
      );
    });
  });

  group('playsSameSoundAs', () {
    test('keeps two sounds without an address apart', () {
      final a = AudioEvent(id: 'a', pubkey: 'p', createdAt: 1);
      final b = AudioEvent(id: 'b', pubkey: 'p', createdAt: 1);

      expect(a.playsSameSoundAs(a), isTrue);
      expect(a.playsSameSoundAs(b), isFalse);
    });
  });
}
