// ABOUTME: Pins that a route opens a video reply that is kept out of feeds.
// ABOUTME: A notification or link names one video; refusing it dead-ends.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {
  // A live client reports false; an unstubbed mock getter would return null.
  @override
  bool isDisposed = false;
}

const _pubkey =
    'd95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
const _rootPubkey =
    'e95aa8fc0eff8e488952495b8064991d27fb96ed8652f12cdedc5a4e8b5ae540';
const _dTag =
    '7465a9b8a671506e748391248e6ce7538608f0d430458daa5a0b38aa3a01c180';
const _eventId =
    '72440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
const _rootEventId =
    'b2440ed755f6a4ccabf91adaa28e90a3940fdabd2537110ad945f8d41b2e22e1';
const _route = '34236:$_pubkey:$_dTag';

/// A video posted as a reply without "Also share to my feed": root and parent
/// tags, and no `divine:reply_visibility feed` tag.
Event _videoReply() => Event.fromJson({
  'id': _eventId,
  'pubkey': _pubkey,
  'created_at': 1765250795,
  'kind': 34236,
  'content': '',
  'sig': 'a' * 128,
  'tags': [
    ['d', _dTag],
    ['E', _rootEventId, '', _rootPubkey],
    ['K', '34236'],
    ['P', _rootPubkey],
    ['e', _rootEventId, '', _rootPubkey],
    ['k', '34236'],
    ['p', _rootPubkey],
    [
      'imeta',
      'url https://media.divine.video/$_dTag',
      'm video/mp4',
    ],
    ['title', 'a video reply'],
  ],
});

void main() {
  setUpAll(() => registerFallbackValue(<Filter>[]));

  group('lookupVideoForRouteId', () {
    late _MockNostrClient nostr;
    late _MockFunnelcakeApiClient funnelcake;

    setUp(() {
      nostr = _MockNostrClient();
      funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(false);
      when(() => nostr.queryEvents(any())).thenAnswer((_) async => []);
      when(
        () => funnelcake.getBulkVideoStats(any()),
      ).thenThrow(const FunnelcakeException('no stats'));
    });

    VideosRepository build() =>
        VideosRepository(nostrClient: nostr, funnelcakeApiClient: funnelcake);

    test('opens a video reply that Funnelcake returns', () async {
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(
        () => funnelcake.getVideoEvent(_dTag),
      ).thenAnswer((_) async => _videoReply());

      final result = await build().lookupVideoForRouteId(_route);

      expect(result, isA<VideoRouteFound>());
      expect((result as VideoRouteFound).video.id, equals(_eventId));
    });

    test('opens a video reply that only a relay returns', () async {
      when(
        () => nostr.queryEvents(any()),
      ).thenAnswer((_) async => [_videoReply()]);

      final result = await build().lookupVideoForRouteId(_route);

      expect(result, isA<VideoRouteFound>());
      expect((result as VideoRouteFound).video.id, equals(_eventId));
    });
  });
}
