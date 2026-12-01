// ABOUTME: Tests that FollowingScreenRouter opens the viewer's own list from
// ABOUTME: the session owner, even before the client's key cache fills (#8321).

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/widgets/following_screen_router.dart';
import 'package:openvine/screens/following/my_following_screen.dart';
import 'package:openvine/screens/following/others_following_screen.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(FollowingScreenRouter, () {
    final viewer = testPubkeyFromSeed(1);
    final otherAccount = testPubkeyFromSeed(2);

    late _MockContentBlocklistRepository blocklist;

    setUp(() {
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
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          ],
          home: FollowingScreenRouter(pubkey: pubkey),
        ),
      );
    }

    testWidgets("opens the viewer's own following list while the client key "
        'cache is still empty', (tester) async {
      await pumpRouter(tester, pubkey: viewer);

      expect(find.byType(MyFollowingScreen), findsOneWidget);
      expect(find.byType(OthersFollowingScreen), findsNothing);
    });

    testWidgets("opens another account's following list", (tester) async {
      await pumpRouter(tester, pubkey: otherAccount);

      expect(find.byType(OthersFollowingScreen), findsOneWidget);
      expect(find.byType(MyFollowingScreen), findsNothing);
    });
  });
}
