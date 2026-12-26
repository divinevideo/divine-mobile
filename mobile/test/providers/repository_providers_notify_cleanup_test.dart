// ABOUTME: Tests that the new-post subscription cleanup starts for the
// ABOUTME: signed-in account even when the client's key cache fills late.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

void main() {
  group('notifySubscriptionsUnfollowCleanupProvider', () {
    final owner = testPubkeyFromSeed(1);

    late _MockNostrClient client;
    late _MockFollowRepository followRepository;
    late _MockNotifySubscriptionsRepository notifySubscriptionsRepository;
    late String cachedKey;

    setUp(() {
      client = _MockNostrClient();
      followRepository = _MockFollowRepository();
      notifySubscriptionsRepository = _MockNotifySubscriptionsRepository();
      cachedKey = '';

      when(() => client.publicKey).thenAnswer((_) => cachedKey);
      when(() => client.hasKeys).thenAnswer((_) => cachedKey.isNotEmpty);
      when(
        () => followRepository.confirmedUnfollowStream,
      ).thenAnswer((_) => const Stream<String>.empty());
      when(() => followRepository.initialized).thenAnswer((_) async {});
      // Skips the reconcile read, so the test needs no subscription stubs.
      when(
        () => followRepository.isFollowingConfirmedByRelay,
      ).thenReturn(false);
    });

    ProviderContainer createContainer(NostrSessionReadiness session) {
      final container = ProviderContainer(
        overrides: [
          nostrServiceProvider.overrideWithValue(client),
          nostrSessionProvider.overrideWith(() => FixedNostrSession(session)),
          followRepositoryProvider.overrideWithValue(followRepository),
          notifySubscriptionsRepositoryProvider.overrideWithValue(
            notifySubscriptionsRepository,
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(notifySubscriptionsUnfollowCleanupProvider, (_, _) {});
      return container;
    }

    test('starts when the client already holds the key', () {
      cachedKey = owner;

      final container = createContainer(
        NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
      );

      expect(
        container.read(notifySubscriptionsUnfollowCleanupProvider),
        isNotNull,
      );
    });

    test('starts once the session is ready, even though the client was '
        'published before its key cache filled', () async {
      final container = createContainer(
        NostrSessionReadiness.identityKnown(pubkey: owner),
      );

      // NostrService initializes the client it already published: the key
      // cache fills, then the session advances to nostrReady.
      cachedKey = owner;
      expect(
        container.read(notifySubscriptionsUnfollowCleanupProvider),
        isNull,
      );

      container
          .read(nostrSessionProvider.notifier)
          .update(
            NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
          );
      await pumpEventQueue();

      expect(
        container.read(notifySubscriptionsUnfollowCleanupProvider),
        isNotNull,
      );
    });

    test('stays off while signed out', () {
      final container = createContainer(
        const NostrSessionReadiness.signedOut(),
      );

      expect(
        container.read(notifySubscriptionsUnfollowCleanupProvider),
        isNull,
      );
    });
  });
}
