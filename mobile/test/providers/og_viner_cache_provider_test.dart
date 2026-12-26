// ABOUTME: Tests Riverpod provider wiring for the OG Viner local cache.
// ABOUTME: Ensures optional badge state can be read without network calls.

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/og_viner_cache_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/og_viner_cache_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  const ogPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

  group('ogVinerCacheProvider', () {
    test('reads cached OG Viner pubkeys from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        ogVinerPubkeysCacheKey: jsonEncode([ogPubkey]),
      });
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final service = container.read(ogVinerCacheServiceProvider);

      expect(service.isOgViner(ogPubkey), isTrue);
    });

    test(
      'reads the set learned against the environment the app points at',
      () async {
        SharedPreferences.setMockInitialValues({
          ogVinerPubkeysCacheKey: jsonEncode([ogPubkey]),
        });
        final prefs = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            currentEnvironmentProvider.overrideWithValue(
              const EnvironmentConfig(environment: AppEnvironment.staging),
            ),
          ],
        );
        addTearDown(container.dispose);

        final service = container.read(ogVinerCacheServiceProvider);

        expect(service.isOgViner(ogPubkey), isFalse);
      },
    );

    test('falls back to an in-memory cache when prefs are not wired', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final service = container.read(ogVinerCacheServiceProvider);
      expect(service.isOgViner(ogPubkey), isFalse);

      await service.learnFromVideos([
        _archiveVine(id: 'archive-1', pubkey: ogPubkey),
      ]);

      expect(service.isOgViner(ogPubkey), isTrue);
    });

    test('learns from the archived Vines a video list shows', () async {
      final container = ProviderContainer(
        overrides: getStandardTestOverrides().cast(),
      );
      addTearDown(container.dispose);
      final blockedPubkey = 'd' * 64;
      await container
          .read(contentBlocklistRepositoryProvider)
          .blockUser(blockedPubkey);

      final shown = container
          .read(videosRepositoryProvider)
          .applyContentPreferences([
            _archiveVine(id: 'archive-1', pubkey: ogPubkey),
            _archiveVine(id: 'archive-2', pubkey: blockedPubkey),
          ]);
      await pumpEventQueue();

      expect(shown.map((video) => video.id), equals(['archive-1']));
      final service = container.read(ogVinerCacheServiceProvider);
      expect(service.isOgViner(ogPubkey), isTrue);
      expect(service.isOgViner(blockedPubkey), isFalse);
    });

    test('learns from the archived Vines an opened list reads', () async {
      final videoId = '1' * 64;
      final funnelcake = _MockFunnelcakeApiClient();
      when(() => funnelcake.isAvailable).thenReturn(true);
      when(() => funnelcake.getVideosByIds([videoId])).thenAnswer(
        (_) async => [
          VideoStats(
            id: videoId,
            pubkey: ogPubkey,
            createdAt: DateTime.utc(2016),
            kind: NIP71VideoKinds.addressableShortVideo,
            dTag: 'archive-1',
            title: 'archive vine',
            thumbnail: '',
            videoUrl: 'https://media.divine.video/archive-1',
            reactions: 0,
            comments: 0,
            reposts: 0,
            engagementScore: 0,
            isVerifiedArchive: true,
          ),
        ],
      );
      final container = ProviderContainer(
        overrides: [
          ...getStandardTestOverrides().cast(),
          funnelcakeApiClientProvider.overrideWithValue(funnelcake),
        ],
      );
      addTearDown(container.dispose);

      final opened = container.listen(
        videoEventsByIdsProvider([videoId]),
        (_, _) {},
      );
      await pumpEventQueue();

      expect(opened.read().value?.map((video) => video.id), [videoId]);
      expect(
        container.read(ogVinerCacheServiceProvider).isOgViner(ogPubkey),
        isTrue,
      );
    });
  });
}

VideoEvent _archiveVine({required String id, required String pubkey}) {
  return VideoEvent(
    id: id,
    pubkey: pubkey,
    createdAt: 1700000000,
    content: 'archive vine',
    timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    videoUrl: 'https://media.divine.video/$id',
    rawTags: const {'platform': 'vine'},
    originalLoops: 1234,
    isVerifiedArchive: true,
  );
}
