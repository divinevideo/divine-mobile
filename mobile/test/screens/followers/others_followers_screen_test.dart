// ABOUTME: Widget tests for OthersFollowersScreen startup behavior
// ABOUTME: Ensures the followers list renders correctly with CacheSync integration

import 'dart:async';

import 'package:cache_sync/cache_sync.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/followers/others_followers_screen.dart';
import 'package:openvine/widgets/user_profile_tile.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeCacheDao implements CacheDao {
  @override
  Future<CacheEntry?> readEntry(String key) async => null;

  @override
  Future<void> write({
    required String key,
    required String payload,
    Duration? ttl,
  }) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> deletePrefix(String prefix) async {}

  @override
  Future<int> totalPayloadBytes() async => 0;

  @override
  Future<void> evictOldest(int bytesToFree) async {}
}

Finder _rowIcon(String pubkey, DivineIconName icon) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is UserProfileTile && w.pubkey == pubkey,
  ),
  matching: find.byWidgetPredicate((w) => w is DivineIcon && w.icon == icon),
);

void main() {
  const targetPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const followerPubkey =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
  const currentUserPubkey =
      'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

  group(OthersFollowersScreen, () {
    late _MockFollowRepository mockFollowRepository;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockNostrClient mockNostrClient;

    setUp(() async {
      await CacheSync.init(dao: _FakeCacheDao());

      mockFollowRepository = _MockFollowRepository();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockNostrClient = _MockNostrClient();

      when(() => mockBlocklistRepository.isBlocked(any())).thenReturn(false);
      when(() => mockFollowRepository.isFollowing(any())).thenReturn(false);
      when(() => mockFollowRepository.followingPubkeys).thenReturn(const []);
      when(
        () => mockFollowRepository.followingStream,
      ).thenAnswer((_) => Stream<List<String>>.value(const []));
      when(() => mockNostrClient.publicKey).thenReturn(currentUserPubkey);
      when(() => mockFollowRepository.watchMyFollowingCached()).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowingSnapshot(pubkeys: <String>[], count: 0),
          ),
        ),
      );
    });

    testWidgets('renders follower tiles after followers load', (tester) async {
      when(
        () => mockFollowRepository.watchOthersFollowersCached(
          targetPubkey,
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowersSnapshot(pubkeys: [followerPubkey], count: 1),
          ),
        ),
      );

      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowersScreen(
            pubkey: targetPubkey,
            displayName: 'Alice',
          ),
          mockProfileRepository: createMockProfileRepository(),
          nostrSession: const NostrSessionReadiness.identityKnown(
            pubkey: currentUserPubkey,
          ),
          mockNostrService: mockNostrClient,
          mockFollowRepository: mockFollowRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(UserProfileTile), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('shows one progress bar while a search runs during a refresh', (
      tester,
    ) async {
      // A cached list whose background refresh is still running.
      final followers = StreamController<CacheResult<FollowersSnapshot>>();
      // Not awaited: a stream nobody listened to never finishes closing.
      addTearDown(() => unawaited(followers.close()));
      when(
        () => mockFollowRepository.watchOthersFollowersCached(
          targetPubkey,
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => followers.stream);
      when(
        () => mockFollowRepository.searchFollowList(
          pubkey: any(named: 'pubkey'),
          query: any(named: 'query'),
          kind: FollowListKind.followers,
        ),
      ).thenAnswer((_) => Completer<List<String>?>().future);

      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowersScreen(
            pubkey: targetPubkey,
            displayName: 'Alice',
          ),
          mockProfileRepository: createMockProfileRepository(),
          nostrSession: const NostrSessionReadiness.identityKnown(
            pubkey: currentUserPubkey,
          ),
          mockNostrService: mockNostrClient,
          mockFollowRepository: mockFollowRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
          ],
        ),
      );
      followers.add(
        const CacheResult.cached(
          FollowersSnapshot(pubkeys: [followerPubkey], count: 1),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(UserProfileTile), findsOneWidget);
      expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();

      expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);
    });

    testWidgets("hides the viewer's own row once the session learns who the "
        'viewer is', (tester) async {
      // The viewer does not follow the target, so a follower row for the
      // viewer is stale and hidden (filterOtherFollowerPubkeys).
      when(
        () => mockFollowRepository.watchOthersFollowersCached(
          targetPubkey,
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowersSnapshot(
              pubkeys: [followerPubkey, currentUserPubkey],
              count: 2,
            ),
          ),
        ),
      );
      final viewerRow = find.byWidgetPredicate(
        (w) => w is UserProfileTile && w.pubkey == currentUserPubkey,
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowersScreen(
            pubkey: targetPubkey,
            displayName: 'Alice',
          ),
          mockProfileRepository: createMockProfileRepository(),
          nostrSession: const NostrSessionReadiness.signedOut(),
          mockNostrService: mockNostrClient,
          mockFollowRepository: mockFollowRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();
      // With nobody signed in there is no viewer to hide.
      expect(viewerRow, findsOneWidget);

      ProviderScope.containerOf(
            tester.element(find.byType(OthersFollowersScreen)),
          )
          .read(nostrSessionProvider.notifier)
          .update(
            const NostrSessionReadiness.identityKnown(
              pubkey: currentUserPubkey,
            ),
          );
      await tester.pump();
      await tester.pump();

      expect(viewerRow, findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is UserProfileTile && w.pubkey == followerPubkey,
        ),
        findsOneWidget,
      );
    });

    testWidgets('tapping Follow on a row follows it, never unfollows it', (
      tester,
    ) async {
      when(() => mockFollowRepository.followWithResult(any()))
          .thenAnswer((_) async => FollowOutcome.published);
      when(
        () => mockFollowRepository.unfollow(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockFollowRepository.watchOthersFollowersCached(
          targetPubkey,
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowersSnapshot(pubkeys: [followerPubkey], count: 1),
          ),
        ),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowersScreen(
            pubkey: targetPubkey,
            displayName: 'Alice',
          ),
          mockProfileRepository: createMockProfileRepository(),
          nostrSession: const NostrSessionReadiness.identityKnown(
            pubkey: currentUserPubkey,
          ),
          mockNostrService: mockNostrClient,
          mockFollowRepository: mockFollowRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              mockBlocklistRepository,
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();

      // The follow list gains the account after the row drew Follow; the tap
      // must still follow rather than decide again from the list.
      when(() => mockFollowRepository.isFollowing(any())).thenReturn(true);
      await tester.tap(_rowIcon(followerPubkey, DivineIconName.userPlus));
      await tester.pump();

      verify(() => mockFollowRepository.followWithResult(followerPubkey))
          .called(1);
      verifyNever(() => mockFollowRepository.unfollow(any()));
    });
  });
}
