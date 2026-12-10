import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

const _pubkey =
    '0f1e20e4f53b27b62a3eb4fe7eb454c6a4d1040abfa279e7bb4a5222723541c9';

VideoEvent _parse(List<List<String>> warningTags) => VideoEvent.fromNostrEvent(
  Event(
    _pubkey,
    34236,
    [
      ['d', 'video-1'],
      ['url', 'https://media.divine.video/video.mp4'],
      ...warningTags,
    ],
    'a video',
    createdAt: 1700000000,
  ),
);

void main() {
  group('VideoEvent content warnings', () {
    test('records a bare content-warning tag as the generic label', () {
      final video = _parse(const [
        ['content-warning'],
      ]);

      expect(video.contentWarningLabels, equals(['content-warning']));
      expect(video.hasContentWarning, isTrue);
    });

    test('records a blank content-warning reason as the generic label', () {
      final video = _parse(const [
        ['content-warning', '  '],
      ]);

      expect(video.contentWarningLabels, equals(['content-warning']));
    });

    test('keeps a free-text reason as the creator wrote it', () {
      final video = _parse(const [
        ['content-warning', 'flashing images'],
      ]);

      expect(video.contentWarningLabels, equals(['flashing images']));
    });

    test('records the generic label once beside its own NIP-32 label', () {
      final video = _parse(const [
        ['content-warning'],
        ['L', 'content-warning'],
        ['l', 'content-warning', 'content-warning'],
      ]);

      expect(video.contentWarningLabels, equals(['content-warning']));
    });
  });
}
