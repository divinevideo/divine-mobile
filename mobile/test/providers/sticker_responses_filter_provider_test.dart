// ABOUTME: Pins which responses an Add yours or replies sticker shows: replies
// ABOUTME: kept in their thread too, but none that a feed's filters hide.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/sticker_responses_filter_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

final String _blockedAuthor = testPubkeyFromSeed(2);

/// A response to a sticker: a reply its creator did not share to feeds.
VideoEvent _response(
  String digit, {
  String? pubkey,
  String host = 'media.divine.video',
}) => VideoEvent(
  id: digit * 64,
  pubkey: pubkey ?? testPubkeyFromSeed(1),
  createdAt: 1790000000,
  timestamp: DateTime.utc(2026, 9, 21),
  content: '',
  videoUrl: 'https://$host/$digit.mp4',
  eventKind: EventKind.videoVertical,
  dimensions: '720x1280',
  rawTags: {'E': 'a' * 64, 'e': 'a' * 64},
);

void main() {
  group('stickerResponsesFilterProvider', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides(),
          videosRepositoryProvider.overrideWithValue(
            VideosRepository(
              nostrClient: _MockNostrClient(),
              visibilityPolicy: VideoVisibilityPolicy(
                isAuthorBlocked: (pubkey) => pubkey == _blockedAuthor,
                isUnavailable: (id) => id == '4' * 64,
                isSourceHidden: (video) => video.videoUrl!.contains('example'),
                isShapeHidden: (video) => video.width != video.height,
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    test('shows a reply kept in its thread, whatever its shape', () {
      final shown = container.read(stickerResponsesFilterProvider)([
        _response('1'),
        _response('2', pubkey: _blockedAuthor),
        _response('3', host: 'example.com'),
        _response('4'),
      ]);

      expect(shown, equals([_response('1')]));
    });

    // An open sticker reads its responses again when it gets a new filter.
    test('hands out a new filter after a block', () {
      final before = container.read(stickerResponsesFilterProvider);

      container.read(blocklistVersionProvider.notifier).increment();

      expect(
        container.read(stickerResponsesFilterProvider),
        isNot(same(before)),
      );
    });

    test('hands out a new filter after a deletion', () async {
      // The 18+ confirmation loads after the first read and changes it too.
      container.read(stickerResponsesFilterProvider);
      await pumpEventQueue();
      final before = container.read(stickerResponsesFilterProvider);

      container
          .read(videoEventServiceProvider)
          .removeVideoEventCompletely(_response('1'));
      await pumpEventQueue();

      expect(
        container.read(stickerResponsesFilterProvider),
        isNot(same(before)),
      );
    });
  });
}
