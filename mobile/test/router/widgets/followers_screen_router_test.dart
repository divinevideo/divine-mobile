// ABOUTME: Tests that FollowersScreenRouter opens the viewer's own list from
// ABOUTME: the session owner, even before the client's key cache fills (#8321).

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/widgets/followers_screen_router.dart';
import 'package:openvine/screens/followers/my_followers_screen.dart';
import 'package:openvine/screens/followers/others_followers_screen.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(FollowersScreenRouter, () {
    final viewer = testPubkeyFromSeed(1);
    final otherAccount = testPubkeyFromSeed(2);

    late MockFollowRepository followRepository;
    late _MockContentBlocklistRepository blocklist;

    setUp(() {
      followRepository = createMockFollowRepository();
      when(
        followRepository.watchMyFollowersCached,
      ).thenAnswer((_) => const Stream<CacheResult<FollowersSnapshot>>.empty());
      when(
        () => followRepository.watchOthersFollowersCached(
          any(),
          forceRefresh: any(named: 'forceRefresh'),
        ),
      ).thenAnswer((_) => const Stream<CacheResult<FollowersSnapshot>>.empty());
      blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.isBlocked(any())).thenReturn(false);
      when(() => blocklist.isFollowSevered(any())).thenReturn(false);
    });

    /// The client's key cache is `''` from client creation until its key
    /// refresh, while the session already knows who is signed in.
    Future<void> pumpRouter(WidgetTester tester, {required String pubkey}) {
      final nostr = createMockNostrService();
      when(() => nostr.publicKey).thenReturn('');
      return tester.pumpWidget(
        testMaterialApp(
          mockNostrService: nostr,
          nostrSession: NostrSessionReadiness.identityKnown(pubkey: viewer),
          mockFollowRepository: followRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          ],
          home: FollowersScreenRouter(pubkey: pubkey),
        ),
      );
    }

    testWidgets("opens the viewer's own followers list while the client key "
        'cache is still empty', (tester) async {
      await pumpRouter(tester, pubkey: viewer);

      expect(find.byType(MyFollowersScreen), findsOneWidget);
      expect(find.byType(OthersFollowersScreen), findsNothing);
    });

    testWidgets("opens another account's followers list", (tester) async {
      await pumpRouter(tester, pubkey: otherAccount);

      expect(find.byType(OthersFollowersScreen), findsOneWidget);
      expect(find.byType(MyFollowersScreen), findsNothing);
    });
  });
}
