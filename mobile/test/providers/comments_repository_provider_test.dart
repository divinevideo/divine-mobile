// ABOUTME: Tests session ownership in the comments repository's block filter.

import 'package:comments_repository/comments_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/stub_blocklist_mute_subscription.dart';
import '../helpers/test_provider_overrides.dart' show FixedNostrSession;
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

void main() {
  group('commentsRepositoryProvider', () {
    final owner = testPubkeyFromSeed(1);
    final blocked = testPubkeyFromSeed(2);
    final address = '34236:$owner:video-d';
    final rootId = 'e' * 64;
    late _MockAuthService auth;
    late ProviderContainer container;

    setUpAll(() => registerFallbackValue(<Filter>[]));

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final blocklistRepository = ContentBlocklistRepository(
        prefs: await SharedPreferences.getInstance(),
      );
      addTearDown(blocklistRepository.dispose);
      final listClient = _MockNostrClient();
      when(() => listClient.publicKey).thenReturn(owner);
      stubBlocklistMuteSubscription(listClient);
      when(
        () => listClient.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());
      await blocklistRepository.syncMuteListsInBackground(listClient, owner);
      await blocklistRepository.blockUser(blocked, ourPubkey: owner);

      final comment = Event(blocked, 1111, [
        ['E', rootId],
        ['A', address],
        ['K', '34236'],
        ['P', owner],
        ['e', rootId],
        ['k', '34236'],
        ['p', owner],
      ], 'nice one');
      final client = _MockNostrClient();
      when(() => client.publicKey).thenReturn('');
      when(
        () => client.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
          onEose: any(named: 'onEose'),
        ),
      ).thenAnswer((_) => Stream.value(comment));
      auth = _MockAuthService();
      container = ProviderContainer(
        overrides: [
          nostrServiceProvider.overrideWithValue(client),
          authServiceProvider.overrideWithValue(auth),
          nostrSessionProvider.overrideWith(
            () => FixedNostrSession(
              NostrSessionReadiness.identityKnown(pubkey: owner),
            ),
          ),
          funnelcakeApiClientProvider.overrideWithValue(
            FunnelcakeApiClient(baseUrl: ''),
          ),
          contentBlocklistRepositoryProvider.overrideWithValue(
            blocklistRepository,
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    Stream<Comment> watchComments(CommentsRepository repository) =>
        repository.watchComments(
          rootEventId: rootId,
          rootEventKind: 34236,
          rootAddressableId: address,
        );

    test("keeps a blocked author's comment on the signed-in owner's own "
        "video while the client's key cache is still empty", () async {
      when(() => auth.currentPublicKeyHex).thenReturn(null);

      final repository = container.read(commentsRepositoryProvider);
      final comments = await watchComments(repository).toList();

      expect(comments.map((c) => c.authorPubkey), equals([blocked]));
    });

    test('an instance kept after the provider rebuilt still keeps a blocked '
        "author's comment on the owner's own video", () async {
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      final kept = container.read(commentsRepositoryProvider);
      container.invalidate(commentsRepositoryProvider);
      expect(container.read(commentsRepositoryProvider), isNot(same(kept)));

      final comments = await watchComments(kept).toList();

      expect(comments.map((c) => c.authorPubkey), equals([blocked]));
    });
  });
}
