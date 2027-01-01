import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart' show kHqPubkeyHex;
import 'package:openvine/models/permalink_playback.dart';

import '../test_data/video_test_data.dart';

void main() {
  group(PermalinkPlayback, () {
    final film = createTestVideoEvent(
      pubkey: kHqPubkeyHex,
      eventKind: NIP71VideoKinds.addressableShortVideo,
      duration: 136,
    );

    test('both addressable kinds can play a full HQ original', () {
      for (final kind in [
        NIP71VideoKinds.addressableShortVideo,
        NIP71VideoKinds.addressableNormalVideo,
      ]) {
        expect(
          PermalinkPlayback.forVideo(film.copyWith(eventKind: kind)),
          PermalinkPlayback.divineHq,
        );
      }
    });

    test('the author must be HQ even when HQ reposts the film', () {
      final other = film.copyWith(pubkey: 'a' * 64);
      expect(PermalinkPlayback.forVideo(other), PermalinkPlayback.loop);
      expect(
        PermalinkPlayback.forVideo(
          other.copyWith(isRepost: true, reposterPubkey: kHqPubkeyHex),
        ),
        PermalinkPlayback.loop,
      );
      expect(
        PermalinkPlayback.forVideo(film.copyWith(isRepost: true)),
        PermalinkPlayback.loop,
      );
    });

    test('short, unknown-length and legacy HQ clips keep normal playback', () {
      for (final video in [
        film.copyWith(duration: 7),
        createTestVideoEvent(pubkey: kHqPubkeyHex),
        film.copyWith(eventKind: NIP71VideoKinds.shortVideo),
      ]) {
        expect(PermalinkPlayback.forVideo(video), PermalinkPlayback.loop);
      }
    });
  });
}
