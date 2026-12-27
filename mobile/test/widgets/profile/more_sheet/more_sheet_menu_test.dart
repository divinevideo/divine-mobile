// ABOUTME: Widget tests for MoreSheetMenu — verifies which actions render
// ABOUTME: based on follow / block state and the optional add-to-list/report flags.

import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_menu.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  const displayName = 'Alice';

  Widget buildSubject({
    bool isFollowing = false,
    bool isBlocked = false,
    VoidCallback? onAddToList,
    VoidCallback? onReport,
    VoidCallback? onCopy,
    VoidCallback? onUnfollow,
    VoidCallback? onBlockTap,
    VoidCallback? onAwardBadge,
    String? forYouCreator,
    bool blockable = true,
    String name = displayName,
  }) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: MoreSheetMenu(
          displayName: name,
          forYouCreator: forYouCreator,
          isFollowing: isFollowing,
          isBlocked: isBlocked,
          onCopy: blockable ? (onCopy ?? () {}) : null,
          onUnfollow: onUnfollow ?? () {},
          onBlockTap: blockable ? (onBlockTap ?? () {}) : null,
          onAddToList: onAddToList,
          onReport: onReport,
          onAwardBadge: onAwardBadge,
        ),
      ),
    );
  }

  group(MoreSheetMenu, () {
    testWidgets('reduces and restores recommendations for just this viewer', (
      tester,
    ) async {
      final viewer = testPubkeyFromSeed(1);
      final creator = testPubkeyFromSeed(2);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
      );
      addTearDown(container.dispose);
      final session = container.read(nostrSessionProvider.notifier);
      session.update(NostrSessionReadiness.identityKnown(pubkey: viewer));
      final preferences = ForYouCreatorPreferences(prefs, viewer);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: buildSubject(forYouCreator: creator),
        ),
      );
      await tester.tap(find.text(l10n.profileShowLessForYou));
      await tester.pumpAndSettle();
      expect(preferences.contains(creator), isTrue);
      expect(
        find.text(l10n.profileBlockDisplayName(displayName)),
        findsOneWidget,
      );
      expect(find.text(l10n.profileRestoreForYou), findsOneWidget);

      session.update(
        NostrSessionReadiness.identityKnown(pubkey: testPubkeyFromSeed(3)),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.profileShowLessForYou), findsOneWidget);
      session.update(NostrSessionReadiness.identityKnown(pubkey: viewer));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.profileRestoreForYou));
      await tester.pumpAndSettle();
      expect(
        prefs.containsKey(ForYouCreatorPreferences.storageKey(viewer)),
        isFalse,
      );
      expect(find.text(l10n.profileShowLessForYou), findsOneWidget);

      session.update(NostrSessionReadiness.identityKnown(pubkey: creator));
      await tester.pumpAndSettle();
      expect(find.text(l10n.profileShowLessForYou), findsNothing);
      session.update(const NostrSessionReadiness.signedOut());
      await tester.pumpAndSettle();
      expect(find.text(l10n.profileShowLessForYou), findsNothing);
    });

    testWidgets('tells a screen reader which For You choice was saved', (
      tester,
    ) async {
      await tester.pumpWidget(
        testProviderScope(
          nostrSession: NostrSessionReadiness.identityKnown(
            pubkey: testPubkeyFromSeed(1),
          ),
          child: buildSubject(forYouCreator: testPubkeyFromSeed(2)),
        ),
      );

      for (final choice in [
        l10n.profileShowLessForYou,
        l10n.profileRestoreForYou,
      ]) {
        await tester.tap(find.text(choice));
        await tester.pumpAndSettle();

        expect(
          tester.takeAnnouncements().map((spoken) => spoken.message),
          [choice],
        );
      }
    });

    testWidgets('omits recommendation controls for blocked accounts', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildSubject(forYouCreator: testPubkeyFromSeed(2), isBlocked: true),
      );
      expect(find.text(l10n.profileShowLessForYou), findsNothing);
      expect(find.text(l10n.profileRestoreForYou), findsNothing);
    });

    testWidgets('omits recommendation controls for the moderation account', (
      tester,
    ) async {
      await tester.pumpWidget(
        testProviderScope(
          nostrSession: NostrSessionReadiness.identityKnown(
            pubkey: testPubkeyFromSeed(1),
          ),
          child: buildSubject(forYouCreator: kModerationPubkeyHex),
        ),
      );

      expect(find.byType(MoreSheetMenu), findsOneWidget);
      expect(find.text(l10n.profileShowLessForYou), findsNothing);
    });

    testWidgets('renders copy and block actions in default state', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());

      expect(find.text(l10n.profileCopyPublicKey), findsOneWidget);
      expect(
        find.text(l10n.profileBlockDisplayName(displayName)),
        findsOneWidget,
      );
    });

    // Mirrors the Report contract: a null callback hides the action. A group
    // DM thread passes null because block takes one account and the sheet
    // opened from a room cannot say which member that would be.
    testWidgets('hides Block when onBlockTap is null', (tester) async {
      await tester.pumpWidget(buildSubject(blockable: false));

      expect(
        find.text(l10n.profileBlockDisplayName(displayName)),
        findsNothing,
      );
      // Copy also targets one account, so it is hidden until the group menu
      // can offer an explicit member target.
      expect(find.text(l10n.profileCopyPublicKey), findsNothing);
    });

    testWidgets('hides Unblock when onBlockTap is null and blocked', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(blockable: false, isBlocked: true));

      expect(
        find.text(l10n.profileUnblockDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets('hides Unfollow when not following', (tester) async {
      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.profileUnfollowDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets('renders Unfollow when following', (tester) async {
      await tester.pumpWidget(buildSubject(isFollowing: true));

      expect(
        find.text(l10n.profileUnfollowDisplayName(displayName)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier(SemanticIds.profileUnfollowAction),
        findsOneWidget,
      );
    });

    testWidgets('drives Unfollow through its automation id', (tester) async {
      // The E2E flow taps this anchor rather than the localized label, so the
      // identifier has to sit on the node that carries the gesture. Asserting
      // it merely exists stays green even if it drifts onto an inert wrapper.
      var unfollowed = 0;
      await tester.pumpWidget(
        buildSubject(isFollowing: true, onUnfollow: () => unfollowed++),
      );

      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileUnfollowAction),
      );
      await tester.pump();

      expect(unfollowed, 1);
    });

    testWidgets('renders Unblock label when blocked', (tester) async {
      await tester.pumpWidget(buildSubject(isBlocked: true));

      expect(
        find.text(l10n.profileUnblockDisplayName(displayName)),
        findsOneWidget,
      );
      expect(
        find.text(l10n.profileBlockDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets('hides Report when onReport is null', (tester) async {
      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.profileReportDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets('renders Report when onReport is provided', (tester) async {
      await tester.pumpWidget(buildSubject(onReport: () {}));

      expect(
        find.text(l10n.profileReportDisplayName(displayName)),
        findsOneWidget,
      );
    });

    testWidgets('tapping Report invokes onReport', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(buildSubject(onReport: () => tapped++));

      await tester.tap(find.text(l10n.profileReportDisplayName(displayName)));
      await tester.pumpAndSettle();

      expect(tapped, equals(1));
    });

    testWidgets('Report action exposes button semantics', (tester) async {
      final semantics = tester.ensureSemantics();

      await tester.pumpWidget(buildSubject(onReport: () {}));

      final reportFinder = find.bySemanticsLabel(
        l10n.profileReportDisplayName(displayName),
      );
      expect(reportFinder, findsOneWidget);
      final semanticsNode = tester.getSemantics(reportFinder);
      final semanticsData = semanticsNode.getSemanticsData();
      expect(
        semanticsNode.label,
        equals(l10n.profileReportDisplayName(displayName)),
      );
      expect(semanticsData.flagsCollection.isButton, isTrue);
      expect(semanticsData.hasAction(ui.SemanticsAction.tap), isTrue);
      semantics.dispose();
    });

    testWidgets('hides Award a badge when onAwardBadge is null', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.profileAwardBadgeDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets('tapping Award a badge invokes onAwardBadge', (tester) async {
      var tapped = 0;
      await tester.pumpWidget(buildSubject(onAwardBadge: () => tapped++));

      await tester.tap(
        find.text(l10n.profileAwardBadgeDisplayName(displayName)),
      );
      await tester.pumpAndSettle();

      expect(tapped, equals(1));
    });

    testWidgets('wraps a label longer than the sheet is wide', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const longName = 'Alexandra Konstantinopoulou-Vandersteen';

      await tester.pumpWidget(
        buildSubject(name: longName, onAwardBadge: () {}),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text(l10n.profileAwardBadgeDisplayName(longName)),
        findsOneWidget,
      );
    });

    testWidgets('hides Add to list when onAddToList is null', (tester) async {
      await tester.pumpWidget(buildSubject());

      expect(
        find.text(l10n.profileAddToListDisplayName(displayName)),
        findsNothing,
      );
    });

    testWidgets(
      'renders Add to list, Copy, Report, and Block when all enabled',
      (tester) async {
        await tester.pumpWidget(
          buildSubject(onAddToList: () {}, onReport: () {}),
        );

        expect(
          find.text(l10n.profileAddToListDisplayName(displayName)),
          findsOneWidget,
        );
        expect(find.text(l10n.profileCopyPublicKey), findsOneWidget);
        expect(
          find.text(l10n.profileReportDisplayName(displayName)),
          findsOneWidget,
        );
        expect(
          find.text(l10n.profileBlockDisplayName(displayName)),
          findsOneWidget,
        );
      },
    );
  });

  // Exercises the two profile audiences through MoreSheetContent (rather
  // than MoreSheetMenu directly) so the showReport/showEmbedCode wiring
  // between the two widgets is pinned, not just MoreSheetMenu's own gating.
  group('MoreSheetContent audiences', () {
    Future<void> pumpContent(
      WidgetTester tester, {
      required bool showReport,
      required bool showEmbedCode,
      bool showBlock = true,
      bool showAwardBadge = false,
    }) async {
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: MoreSheetContent(
              userIdHex: 'a' * 64,
              displayName: displayName,
              isFollowing: false,
              isBlocked: false,
              showReport: showReport,
              showBlock: showBlock,
              showEmbedCode: showEmbedCode,
              showAwardBadge: showAwardBadge,
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets(
      'own profile shows Copy and Get embed code, hides Report and Block',
      (tester) async {
        await pumpContent(
          tester,
          showReport: false,
          showBlock: false,
          showEmbedCode: true,
        );

        expect(find.text(l10n.profileCopyPublicKey), findsOneWidget);
        expect(find.text(l10n.profileGetEmbedCode), findsOneWidget);
        expect(
          find.text(l10n.profileBlockDisplayName(displayName)),
          findsNothing,
        );
        expect(
          find.text(l10n.profileReportDisplayName(displayName)),
          findsNothing,
        );
        expect(
          find.text(l10n.profileAwardBadgeDisplayName(displayName)),
          findsNothing,
        );
      },
    );

    testWidgets(
      'other user shows Report, Block and Award a badge, hides Get embed code',
      (tester) async {
        await pumpContent(
          tester,
          showReport: true,
          showEmbedCode: false,
          showAwardBadge: true,
        );

        expect(
          find.text(l10n.profileAwardBadgeDisplayName(displayName)),
          findsOneWidget,
        );

        expect(
          find.text(l10n.profileReportDisplayName(displayName)),
          findsOneWidget,
        );
        expect(
          find.text(l10n.profileBlockDisplayName(displayName)),
          findsOneWidget,
        );
        expect(find.text(l10n.profileGetEmbedCode), findsNothing);
      },
    );
  });
}
