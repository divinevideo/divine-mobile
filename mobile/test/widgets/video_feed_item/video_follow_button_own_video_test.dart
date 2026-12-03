// ABOUTME: Tests that the viewer's own video never offers a Follow button,
// ABOUTME: including while the client's key cache is still empty (#8321).

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/widgets/video_feed_item/video_follow_button.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(VideoFollowButton, () {
    group('own video', () {
      final viewer = testPubkeyFromSeed(1);
      final otherAuthor = testPubkeyFromSeed(2);

      late _MockContentBlocklistRepository blocklist;

      setUp(() {
        blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.hasBlockedUs(any())).thenReturn(false);
        when(() => blocklist.isBlocked(any())).thenReturn(false);
        when(() => blocklist.isFollowSevered(any())).thenReturn(false);
        when(
          () => blocklist.currentState,
        ).thenReturn(ContentPolicyState.empty());
      });

      /// [cachedKey] is what `NostrClient.publicKey` returns: `''` from client
      /// creation until its key refresh, which notifies nobody when it fills.
      Widget buildApp({
        required String author,
        required String cachedKey,
        required NostrSessionReadiness session,
      }) {
        final nostr = createMockNostrService();
        when(() => nostr.publicKey).thenReturn(cachedKey);
        when(() => nostr.hasKeys).thenReturn(cachedKey.isNotEmpty);
        return testMaterialApp(
          mockNostrService: nostr,
          nostrSession: session,
          home: Scaffold(
            body: VideoFollowButton(pubkey: author, videoId: 'video-id'),
          ),
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          ],
        );
      }

      testWidgets("shows the Follow button on another author's video", (
        tester,
      ) async {
        await tester.pumpWidget(
          buildApp(
            author: otherAuthor,
            cachedKey: '',
            session: NostrSessionReadiness.identityKnown(pubkey: viewer),
          ),
        );
        await tester.pump();

        expect(find.byType(VideoFollowButtonView), findsOneWidget);
      });

      testWidgets('shows no Follow button when the key is already cached', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildApp(
            author: viewer,
            cachedKey: viewer,
            session: NostrSessionReadiness.identityKnown(pubkey: viewer),
          ),
        );
        await tester.pump();

        expect(find.byType(VideoFollowButtonView), findsNothing);
      });

      testWidgets('shows no Follow button while the session knows the viewer '
          'and the client key cache is still empty', (tester) async {
        await tester.pumpWidget(
          buildApp(
            author: viewer,
            cachedKey: '',
            session: NostrSessionReadiness.identityKnown(pubkey: viewer),
          ),
        );
        await tester.pump();

        expect(find.byType(VideoFollowButtonView), findsNothing);
      });

      testWidgets('hides the Follow button once the session learns the viewer '
          'after the item was built', (tester) async {
        await tester.pumpWidget(
          buildApp(
            author: viewer,
            cachedKey: '',
            session: const NostrSessionReadiness.signedOut(),
          ),
        );
        await tester.pump();
        expect(find.byType(VideoFollowButtonView), findsOneWidget);

        ProviderScope.containerOf(
              tester.element(find.byType(VideoFollowButton)),
            )
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.identityKnown(pubkey: viewer),
            );
        await tester.pump();

        expect(find.byType(VideoFollowButtonView), findsNothing);
      });
    });
  });
}
