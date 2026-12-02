// ABOUTME: Tests the sheet a crew sticker on a playing video opens: everyone it
// ABOUTME: names, in order, each with a follow button that follows them.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:openvine/widgets/video_feed_item/crew_sticker_sheet.dart';
import 'package:openvine/widgets/video_feed_item/video_sticker_tap_areas.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(CrewStickerPeople, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final anna = testPubkeyFromSeed(1);
    final tom = testPubkeyFromSeed(2);
    final lia = testPubkeyFromSeed(3);
    final names = {anna: 'Anna', tom: 'Tom', lia: 'Lia'};

    late MockFollowRepository followRepository;
    late _MockContentBlocklistRepository blocklistRepository;

    setUp(() {
      // The viewer follows Tom already.
      followRepository = createMockFollowRepository(followingPubkeys: [tom]);
      when(
        () => followRepository.followWithResult(any()),
      ).thenAnswer((_) async => FollowOutcome.queued);
      blocklistRepository = _MockContentBlocklistRepository();
      when(() => blocklistRepository.isBlocked(any())).thenReturn(false);
    });

    VideoStickerRegion crewOf(List<String> pubkeys) => VideoStickerRegion(
      kind: VideoStickerKind.crew,
      target: pubkeys.join(' '),
      centerX: 0.5,
      centerY: 0.5,
      width: 0.4,
      height: 0.1,
      label: pubkeys.map((pubkey) => names[pubkey]).join('\n'),
    );

    /// Opens [region] the way a tap on it in the player does, for a viewer
    /// from whom the content policy hides the [hidden] pubkeys.
    Future<void> open(
      WidgetTester tester,
      VideoStickerRegion region, {
      Set<String> hidden = const {},
    }) async {
      await tester.pumpWidget(
        testMaterialApp(
          mockFollowRepository: followRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(
              blocklistRepository,
            ),
            hiddenAuthorFilterProvider.overrideWithValue(hidden.contains),
            for (final MapEntry(key: pubkey, value: name) in names.entries) ...[
              userProfileReactiveProvider(pubkey).overrideWith(
                (ref) => Stream.value(
                  UserProfile(
                    pubkey: pubkey,
                    displayName: name,
                    rawData: const {},
                    createdAt: DateTime(2026),
                    eventId: 'e' * 64,
                  ),
                ),
              ),
              followRelationshipProvider(
                pubkey,
              ).overrideWith((ref) => Stream.value(FollowRelationship.none)),
            ],
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => openVideoSticker(
                  context,
                  region,
                  VideoEvent(
                    id: 'c' * 64,
                    pubkey: testPubkeyFromSeed(9),
                    createdAt: 1778120201,
                    content: '',
                    timestamp: DateTime.utc(2026),
                    stickerRegions: [region],
                  ),
                ),
                child: const Text('tap'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('tap'));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('everyone a crew sticker names, in the order it names them', (
        tester,
      ) async {
        await open(tester, crewOf([lia, anna, tom]));

        expect(find.text(l10n.videoStickerCrewSheetTitle), findsOneWidget);
        final rows = tester
            .widgetList<UserProfileTile>(find.byType(UserProfileTile))
            .map((tile) => tile.pubkey);
        expect(rows, equals([lia, anna, tom]));
        expect(find.text('Lia'), findsOneWidget);
      });

      testWidgets('no one the content policy hides from the viewer', (
        tester,
      ) async {
        await open(tester, crewOf([anna, tom, lia]), hidden: {tom});

        final rows = tester
            .widgetList<UserProfileTile>(find.byType(UserProfileTile))
            .map((tile) => tile.pubkey);
        expect(rows, equals([anna, lia]));
        expect(find.text('Tom'), findsNothing);
      });

      testWidgets('that no one is left to show when all of them are hidden', (
        tester,
      ) async {
        await open(tester, crewOf([anna, tom]), hidden: {anna, tom});

        expect(find.byType(UserProfileTile), findsNothing);
        expect(find.text(l10n.videoStickerCrewSheetEmpty), findsOneWidget);
      });

      testWidgets('whom the viewer follows already', (tester) async {
        await open(tester, crewOf([anna, tom]));

        expect(
          find.bySemanticsLabel(l10n.followUserIndexedSemanticLabel('0')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.unfollowUserIndexedSemanticLabel('1')),
          findsOneWidget,
        );
      });
    });

    group('interactions', () {
      testWidgets('follows someone from their row', (tester) async {
        await open(tester, crewOf([anna, tom]));

        await tester.tap(
          find.bySemanticsLabel(l10n.followUserIndexedSemanticLabel('0')),
        );
        await tester.pumpAndSettle();

        verify(() => followRepository.followWithResult(anna)).called(1);
      });
    });
  });
}
