// ABOUTME: Tests GroupConversationAvatar: how many members it draws, where,
// ABOUTME: the overflow count, and whose picture a tile may show.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/widgets/user_avatar.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(GroupConversationAvatar, () {
    final members = [
      for (var seed = 1; seed <= 6; seed++) testPubkeyFromSeed(seed),
    ];
    late _MockContentBlocklistRepository blocklist;

    setUp(() {
      blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.shouldFilterFromDms(any())).thenReturn(false);
    });

    String pictureOf(String pubkey) => 'https://example.com/$pubkey.jpg';

    Widget buildSubject(
      List<String> memberPubkeys, {
      Set<String> vanished = const {},
    }) => testMaterialApp(
      additionalOverrides: [
        contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
        for (final pubkey in vanished)
          profileVanishedProvider(pubkey).overrideWithValue(true),
        for (final pubkey in memberPubkeys)
          fetchUserProfileProvider(pubkey).overrideWith(
            (ref) async => UserProfile(
              pubkey: pubkey,
              picture: pictureOf(pubkey),
              rawData: const {},
              createdAt: DateTime(2026),
              eventId: 'c' * 64,
            ),
          ),
      ],
      home: Center(
        child: GroupConversationAvatar(memberPubkeys: memberPubkeys),
      ),
    );

    List<UserAvatar> tiles(WidgetTester tester) =>
        tester.widgetList<UserAvatar>(find.byType(UserAvatar)).toList();

    Offset tileOffset(WidgetTester tester, int index) {
      final grid = tester.getTopLeft(find.byType(GroupConversationAvatar));
      return tester.getTopLeft(find.byType(UserAvatar).at(index)) - grid;
    }

    group('renders', () {
      testWidgets('every member of a room of four', (tester) async {
        await tester.pumpWidget(buildSubject(members.take(4).toList()));
        await tester.pumpAndSettle();

        expect(
          tiles(tester).map((tile) => tile.placeholderSeed),
          equals(members.take(4)),
        );
        expect(find.textContaining('+'), findsNothing);
      });

      testWidgets('three members and the count of the rest past four', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(members.take(5).toList()));
        await tester.pumpAndSettle();

        expect(
          tiles(tester).map((tile) => tile.placeholderSeed),
          equals(members.take(3)),
        );
        expect(find.text('+2'), findsOneWidget);
      });

      testWidgets('the count grows with the room', (tester) async {
        await tester.pumpWidget(buildSubject(members));
        await tester.pumpAndSettle();

        expect(tiles(tester), hasLength(3));
        expect(find.text('+3'), findsOneWidget);
      });

      testWidgets('two members on the diagonal', (tester) async {
        await tester.pumpWidget(buildSubject(members.take(2).toList()));
        await tester.pumpAndSettle();

        expect(tiles(tester), hasLength(2));
        // 40pt grid of 18pt tiles 4pt apart.
        expect(tileOffset(tester, 0), equals(Offset.zero));
        expect(tileOffset(tester, 1), equals(const Offset(22, 22)));
      });

      testWidgets('three members leave the last tile empty', (tester) async {
        await tester.pumpWidget(buildSubject(members.take(3).toList()));
        await tester.pumpAndSettle();

        expect(tileOffset(tester, 0), equals(Offset.zero));
        expect(tileOffset(tester, 1), equals(const Offset(22, 0)));
        expect(tileOffset(tester, 2), equals(const Offset(0, 22)));
      });

      testWidgets("each member's picture", (tester) async {
        await tester.pumpWidget(buildSubject(members.take(2).toList()));
        await tester.pumpAndSettle();

        expect(
          tiles(tester).map((tile) => tile.imageUrl),
          equals(members.take(2).map(pictureOf)),
        );
      });

      testWidgets('nothing to assistive tech', (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(buildSubject(members.take(2).toList()));
        await tester.pumpAndSettle();

        expect(find.bySemanticsLabel(RegExp('avatar')), findsNothing);
        semantics.dispose();
      });
    });

    group('withholds a picture', () {
      testWidgets('of a member the viewer hides', (tester) async {
        when(() => blocklist.shouldFilterFromDms(members[1])).thenReturn(true);
        await tester.pumpWidget(buildSubject(members.take(2).toList()));
        await tester.pumpAndSettle();

        expect(
          tiles(tester).map((tile) => tile.imageUrl),
          equals([pictureOf(members[0]), null]),
        );
      });

      testWidgets('of a vanished account', (tester) async {
        await tester.pumpWidget(
          buildSubject(members.take(2).toList(), vanished: {members[0]}),
        );
        await tester.pumpAndSettle();

        expect(
          tiles(tester).map((tile) => tile.imageUrl),
          equals([null, pictureOf(members[1])]),
        );
      });

      // #10151: anyone can list the moderation key in a room they start.
      testWidgets("of the moderation account, and Divine's wordmark", (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject([kModerationPubkeyHex, members[0]]),
        );
        await tester.pumpAndSettle();

        final moderationTile = tiles(tester).first;
        expect(moderationTile.placeholderSeed, kModerationPubkeyHex);
        expect(moderationTile.imageUrl, isNull);
        expect(moderationTile.contentOverride, isNull);
      });
    });
  });
}
