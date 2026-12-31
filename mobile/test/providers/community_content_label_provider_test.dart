// ABOUTME: Tests how the community content-label repository is wired.
// ABOUTME: Label authors must be checked against the profile repository.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:profile_repository/profile_repository.dart';

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(QueryPriority.normal);
  });

  group('communityContentLabelRepositoryProvider', () {
    test('counts only authors the profile repository resolves', () async {
      final video = VideoEvent(
        id: '1' * 64,
        pubkey: testPubkeyFromSeed(1),
        createdAt: 1,
        timestamp: DateTime(2026),
        content: '',
      );
      final authors = [for (var i = 2; i < 12; i++) testPubkeyFromSeed(i)];
      final client = _MockNostrClient();
      when(
        () => client.readEvents(
          any(),
          timeout: any(named: 'timeout'),
          requireAllRelaysSettled: true,
          priority: any(named: 'priority'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [
            for (final author in authors)
              for (final label in ['nudity', if (author != authors[0]) 'gore'])
                Event(author, EventKind.label, [
                  ['L', 'content-warning'],
                  ['l', label, 'content-warning'],
                  ['e', video.id],
                ], ''),
          ],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      final profiles = _MockProfileRepository();
      when(
        () => profiles.resolveDivineIdentity(any()),
      ).thenAnswer((_) async => false);
      final container = ProviderContainer.test(
        overrides: [
          nostrServiceProvider.overrideWithValue(client),
          profileRepositoryProvider.overrideWithValue(profiles),
        ],
      );
      final repository = container.read(
        communityContentLabelRepositoryProvider,
      )!;

      expect(await repository.communityLabelsForVideo(video), isEmpty);

      when(
        () => profiles.resolveDivineIdentity(any()),
      ).thenAnswer((_) async => true);
      expect(await repository.communityLabelsForVideo(video), isNotEmpty);
    });
  });
}
