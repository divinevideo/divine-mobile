// ABOUTME: Widget tests for OthersFollowingScreen loading behavior
// ABOUTME: Ensures retained following content stays visible during reloads

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/others_following/others_following_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/following/others_following_screen.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/user_profile_tile.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

Finder _rowIcon(String pubkey, DivineIconName icon) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is UserProfileTile && w.pubkey == pubkey,
  ),
  matching: find.byWidgetPredicate((w) => w is DivineIcon && w.icon == icon),
);

void main() {
  const targetPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const followingOne =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
  const followingTwo =
      'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
  const currentUserPubkey =
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

  group(OthersFollowingScreen, () {
    late _MockFollowRepository mockFollowRepository;
    late _MockContentBlocklistRepository mockBlocklistRepository;
    late _MockNostrClient mockNostrClient;

    setUp(() {
      mockFollowRepository = _MockFollowRepository();
      mockBlocklistRepository = _MockContentBlocklistRepository();
      mockNostrClient = _MockNostrClient();

      when(() => mockBlocklistRepository.isBlocked(any())).thenReturn(false);
      when(() => mockFollowRepository.followingPubkeys).thenReturn(const []);
      when(
        () => mockFollowRepository.followingStream,
      ).thenAnswer((_) => Stream<List<String>>.value([]));
      when(() => mockFollowRepository.isInitialized).thenReturn(true);
      when(() => mockFollowRepository.followingCount).thenReturn(0);
      when(() => mockFollowRepository.isFollowing(any())).thenReturn(false);
      when(() => mockFollowRepository.watchMyFollowingCached()).thenAnswer(
        (_) => const Stream<CacheResult<FollowingSnapshot>>.empty(),
      );
      when(() => mockNostrClient.publicKey).thenReturn(currentUserPubkey);
    });

    testWidgets('keeps following tiles visible while a reload is pending', (
      tester,
    ) async {
      final reloadController =
          StreamController<CacheResult<FollowingSnapshot>>();
      var callCount = 0;

      when(
        () => mockFollowRepository.watchOthersFollowingCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) {
        callCount++;
        if (callCount == 1) {
          return Stream.value(
            const CacheResult.live(
              FollowingSnapshot(
                pubkeys: [followingOne, followingTwo],
                count: 2,
              ),
            ),
          );
        }
        reloadController.add(
          const CacheResult.cached(
            FollowingSnapshot(
              pubkeys: [followingOne, followingTwo],
              count: 2,
            ),
          ),
        );
        return reloadController.stream;
      });

      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowingScreen(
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

      expect(find.byType(UserProfileTile), findsNWidgets(2));

      final listContext = tester.element(find.byType(ListView));
      listContext.read<OthersFollowingBloc>().add(
        const OthersFollowingListLoadRequested(targetPubkey),
      );
      await tester.pump();

      expect(find.byType(UserProfileTile), findsNWidgets(2));
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await reloadController.close();
    });

    testWidgets("hides the viewer's own row once the session learns who the "
        'viewer is', (tester) async {
      // The viewer blocked the target, so the target's list must not show
      // the viewer (OthersFollowingBloc._filterPubkeys).
      when(
        () => mockBlocklistRepository.isBlocked(targetPubkey),
      ).thenReturn(true);
      when(
        () => mockFollowRepository.watchOthersFollowingCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowingSnapshot(
              pubkeys: [followingOne, currentUserPubkey],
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
          home: const OthersFollowingScreen(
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
            tester.element(find.byType(OthersFollowingScreen)),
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
          (w) => w is UserProfileTile && w.pubkey == followingOne,
        ),
        findsOneWidget,
      );
    });

    testWidgets('says the list could not load, without a count, and loads it '
        'on Retry', (tester) async {
      final retry = StreamController<CacheResult<FollowingSnapshot>>();
      // Not awaited: its future waits for a listener, which a failure before
      // the tap never adds.
      addTearDown(() => unawaited(retry.close()));
      var loads = 0;
      when(
        () => mockFollowRepository.watchOthersFollowingCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) {
        loads++;
        return loads == 1
            ? Stream.error(const IncompleteFollowingLookupException())
            : retry.stream;
      });
      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowingScreen(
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
      final l10n = lookupAppLocalizations(const Locale('en'));

      expect(find.text(l10n.followingFailedToLoadList), findsOneWidget);
      expect(find.text(l10n.followingEmptyTitle), findsNothing);
      expect(find.text(l10n.profileFollowerCountUsers(0)), findsNothing);

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();

      expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      expect(find.text(l10n.followingFailedToLoadList), findsNothing);
      expect(find.text(l10n.profileFollowerCountUsers(0)), findsNothing);

      retry.add(
        const CacheResult.live(
          FollowingSnapshot(pubkeys: [followingOne, followingTwo], count: 2),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(UserProfileTile), findsNWidgets(2));
      expect(find.text(l10n.profileFollowerCountUsers(2)), findsOneWidget);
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
        () => mockFollowRepository.watchOthersFollowingCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          const CacheResult.live(
            FollowingSnapshot(pubkeys: [followingOne, followingTwo], count: 2),
          ),
        ),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: const OthersFollowingScreen(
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
      await tester.tap(_rowIcon(followingOne, DivineIconName.userPlus));
      await tester.pump();

      verify(() => mockFollowRepository.followWithResult(followingOne))
          .called(1);
      verifyNever(() => mockFollowRepository.unfollow(any()));
    });
  });
}
