import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/profile_feed/profile_video_metadata_cache.dart';

void main() {
  group(ProfileVideoMetadataCache, () {
    group('apply', () {
      VideoEvent video({int? liveLoops}) => VideoEvent(
        id: 'a' * 64,
        pubkey: 'd' * 64,
        createdAt: 1700000000,
        content: '',
        timestamp: DateTime.utc(2026),
        liveLoops: liveLoops,
      );

      test('gives a relay copy the live loops the API reported', () {
        final cache = ProfileVideoMetadataCache()
          ..cache([video(liveLoops: 400)]);

        expect(cache.apply([video()]).single.totalLoops, 400);
      });

      test('leaves live loops a video already has', () {
        final cache = ProfileVideoMetadataCache()
          ..cache([video(liveLoops: 400)]);

        expect(cache.apply([video(liveLoops: 7)]).single.totalLoops, 7);
      });
    });
  });
}
