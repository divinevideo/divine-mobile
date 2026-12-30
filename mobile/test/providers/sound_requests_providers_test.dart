// ABOUTME: Tests how sound requests read the video a sound comes from.
// ABOUTME: The feed's shape setting must not decide which sounds can be asked for.

import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:media_cache/media_cache.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sound_requests_providers.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/openvine_media_cache.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sounds_repository/sounds_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_pubkeys.dart';
import '../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockSoundRequestStateDao extends Mock implements SoundRequestStateDao {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockSoundsRepository extends Mock implements SoundsRepository {}

class _MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class _MockMediaCacheManager extends Mock implements MediaCacheManager {}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

void main() {
  final viewer = testPubkeyFromSeed(1);
  final creator = testPubkeyFromSeed(2);

  group('soundRequestsRepositoryProvider', () {
    test('lets a viewer with "Square videos only" on ask for the sound of a '
        'portrait video', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final feedShape = FeedAspectRatioPreferenceService(prefs);
      addTearDown(feedShape.dispose);
      await feedShape.setPreference(FeedAspectRatioPreference.squareOnly);

      final nostrClient = _MockNostrClient();
      when(() => nostrClient.hasKeys).thenReturn(true);
      when(() => nostrClient.publicKey).thenReturn(viewer);
      when(() => nostrClient.queryEvents(any())).thenAnswer(
        (_) async => [
          Event.fromJson({
            'id': 'd' * 64,
            'pubkey': creator,
            'created_at': 101,
            'kind': EventKind.videoVertical,
            'tags': [
              ['d', 'portrait'],
              ['url', 'https://cdn.example.com/video.mp4'],
              ['dim', '720x1280'],
            ],
            'content': '',
            'sig': '',
          }),
        ],
      );
      final funnelcakeClient = _MockFunnelcakeApiClient();
      when(() => funnelcakeClient.isAvailable).thenReturn(true);
      when(
        () => funnelcakeClient.getBulkVideoStats(any()),
      ).thenAnswer((_) async => const BulkVideoStatsResponse(stats: {}));
      when(
        () => funnelcakeClient.getVideosByAuthor(pubkey: creator),
      ).thenAnswer((_) async => const VideosByAuthorResponse(videos: []));
      when(
        () => funnelcakeClient.refreshAudioReusePolicy(
          kind: EventKind.videoVertical,
          pubkey: creator,
          dTag: 'portrait',
        ),
      ).thenAnswer((_) async => const AudioReusePolicy(allowAudioReuse: false));

      final authService = _MockAuthService();
      when(() => authService.currentPublicKeyHex).thenReturn(viewer);
      final database = _MockAppDatabase();
      when(
        () => database.soundRequestStateDao,
      ).thenReturn(_MockSoundRequestStateDao());

      final container = ProviderContainer(
        overrides: [
          nostrSessionProvider.overrideWith(
            () => _TestNostrSession(
              NostrSessionReadiness.nostrReady(
                pubkey: viewer,
                client: nostrClient,
              ),
            ),
          ),
          authServiceProvider.overrideWithValue(authService),
          dmRepositoryProvider.overrideWithValue(_MockDmRepository()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          videosRepositoryProvider.overrideWithValue(
            VideosRepository(
              nostrClient: nostrClient,
              funnelcakeApiClient: funnelcakeClient,
              visibilityPolicy: testVideoVisibilityPolicy(
                feedAspectRatioPreferenceService: feedShape,
              ),
            ),
          ),
          soundsRepositoryProvider.overrideWithValue(_MockSoundsRepository()),
          videoEventPublisherProvider.overrideWithValue(
            _MockVideoEventPublisher(),
          ),
          mediaCacheProvider.overrideWithValue(_MockMediaCacheManager()),
          databaseProvider.overrideWithValue(database),
        ],
      );
      addTearDown(container.dispose);

      final requests = container.read(soundRequestsRepositoryProvider)!;

      expect(await requests.canRequest('34236:$creator:portrait'), isTrue);
    });
  });
}
