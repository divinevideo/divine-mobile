// ABOUTME: Pins UserProfileTile to the vanished-account substitution.
// ABOUTME: This is the row the badge screens, follower/following lists and
// ABOUTME: engagement lists all render, so the picker and the screens it feeds
// ABOUTME: have to agree about who an account is (#8421 adjacent).

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/recent_user_profiles_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_indicator_line.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../helpers/finders.dart';
import '../helpers/test_provider_overrides.dart';

void main() {
  const pubkey =
      'b75b9a3131f4263add94ba20beb352a1'
      '1032684f2dac07a7e1af827c6f3c1505';

  late AppLocalizations l10n;

  setUp(() {
    l10n = lookupAppLocalizations(const Locale('en'));
  });

  UserProfile profileWith({String? nip05}) => UserProfile(
    pubkey: pubkey,
    displayName: 'Aeontropy',
    nip05: nip05,
    picture: 'https://example.invalid/aeontropy.png',
    rawData: const {},
    createdAt: DateTime(2026),
    eventId: 'e' * 64,
  );

  Future<void> pumpTile(
    WidgetTester tester, {
    required bool isVanished,
    UserProfile? profile,
    FollowRelationship relationship = FollowRelationship.none,
    int? videoCount,
    DateTime? lastPostedAt,
    VoidCallback? onTap,
  }) async {
    await tester.pumpWidget(
      testMaterialApp(
        additionalOverrides: [
          // Overridden directly rather than through
          // `vanishedProfilePubkeysProvider`: the derived provider reads
          // `.value`, which is null until the source stream's first microtask,
          // and that window outlives the pump.
          profileVanishedProvider(pubkey).overrideWith((ref) => isVanished),
          followRelationshipProvider(
            pubkey,
          ).overrideWith((ref) => Stream.value(relationship)),
          if (profile != null)
            userProfileReactiveProvider(
              pubkey,
            ).overrideWith((ref) => Stream.value(profile)),
        ],
        home: Scaffold(
          body: UserProfileTile(
            pubkey: pubkey,
            showFollowButton: false,
            videoCount: videoCount,
            lastPostedAt: lastPostedAt,
            onTap: onTap,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group(UserProfileTile, () {
    group('renders', () {
      testWidgets('names a live account from its profile', (tester) async {
        await pumpTile(tester, isVanished: false, profile: profileWith());

        expect(find.text('Aeontropy'), findsOneWidget);
        expect(find.text(l10n.profileDeletedAccountName), findsNothing);
      });

      testWidgets('names a vanished account "Deleted account"', (tester) async {
        await pumpTile(tester, isVanished: true, profile: profileWith());

        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
        expect(find.text('Aeontropy'), findsNothing);
      });

      testWidgets('is announced as a button only when a tap opens something', (
        tester,
      ) async {
        final tile = find.bySemanticsIdentifier('user_profile_tile_$pubkey');

        await pumpTile(
          tester,
          isVanished: false,
          profile: profileWith(),
          onTap: () {},
        );
        expect(
          tester.getSemantics(tile),
          isSemantics(label: 'Aeontropy', isButton: true, hasTapAction: true),
        );

        await pumpTile(tester, isVanished: false, profile: profileWith());
        expect(
          tester.getSemantics(tile),
          isSemantics(isButton: false, hasTapAction: false),
        );
      });

      testWidgets("loads a live account's photo", (tester) async {
        // The control for the case below: without it a green findsNothing
        // there could mean the finder is dead rather than the branch taken.
        await pumpTile(tester, isVanished: false, profile: profileWith());

        expect(find.byType(VineCachedImage), findsOneWidget);
      });

      testWidgets("drops a vanished account's photo", (tester) async {
        await pumpTile(tester, isVanished: true, profile: profileWith());

        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets("hides a vanished account's NIP-05", (tester) async {
        await pumpTile(
          tester,
          isVanished: true,
          profile: profileWith(nip05: '_@aeontropy.divine.video'),
        );

        expect(find.text('@aeontropy'), findsNothing);
      });

      testWidgets(
        "drops the whole second line, not just a vanished account's NIP-05",
        (tester) async {
          // `resolveUserIdentifierLine` falls through to relationship and
          // follower count when it has no handle, so nulling only the handle
          // swaps "@aeontropy" for social proof about the deleted account
          // rather than removing the line. The mutual relationship is what
          // makes that fall-through reachable here.
          await pumpTile(
            tester,
            isVanished: true,
            profile: profileWith(nip05: '_@aeontropy.divine.video'),
            relationship: FollowRelationship.mutual,
            videoCount: 18,
            lastPostedAt: clock.now(),
          );

          // Activity would join the same line, so exact-text checks alone
          // could not see a relationship, handle or count that still renders.
          expect(find.byType(UserIndicatorLine), findsNothing);
          expect(find.text(l10n.socialProofMutual), findsNothing);
          expect(find.text('@aeontropy'), findsNothing);
        },
      );

      testWidgets('keeps the relationship line on a live account', (
        tester,
      ) async {
        // The control: without it the assertion above could pass because the
        // line never renders, rather than because the vanish branch drops it.
        await pumpTile(
          tester,
          isVanished: false,
          profile: profileWith(),
          relationship: FollowRelationship.mutual,
        );

        expect(find.text(l10n.socialProofMutual), findsOneWidget);
      });

      testWidgets("keeps a live account's NIP-05", (tester) async {
        await pumpTile(
          tester,
          isVanished: false,
          profile: profileWith(nip05: '_@aeontropy.divine.video'),
        );

        expect(find.text('@aeontropy'), findsOneWidget);
      });
    });

    group('while the profile loads', () {
      Finder generatedAvatarFigure() => find.descendant(
        of: find.byType(UserAvatar),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient != null,
          description: 'generated avatar figure',
        ),
      );

      Future<void> pumpWithProfiles(
        WidgetTester tester,
        Stream<UserProfile?> profiles, {
        required bool resolving,
        bool isVanished = false,
        RecentUserProfiles? recent,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              if (recent != null)
                recentUserProfilesProvider.overrideWithValue(recent),
              profileVanishedProvider(
                pubkey,
              ).overrideWith((ref) => isVanished),
              followRelationshipProvider(
                pubkey,
              ).overrideWith((ref) => Stream.value(FollowRelationship.none)),
              userProfileReactiveProvider(
                pubkey,
              ).overrideWith((ref) => profiles),
              profileIdentityResolvingProvider(
                pubkey,
              ).overrideWith((ref) => resolving),
            ],
            // In a list, as on the follower screens, so the row is only as
            // tall as its content.
            home: Scaffold(
              body: ListView(
                children: const [
                  UserProfileTile(
                    pubkey: pubkey,
                    showFollowButton: false,
                    videoCount: 18,
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
      }

      testWidgets(
        'shows a name skeleton while a cache miss is still being fetched',
        (tester) async {
          // A cache miss: the stream reports no profile while the fresh
          // fetch for it is still running.
          final profiles = StreamController<UserProfile?>();
          addTearDown(profiles.close);
          await pumpWithProfiles(tester, profiles.stream, resolving: true);
          profiles.add(null);
          await tester.pump();
          // The name is the first line; the second is a bone drawn from the
          // same text.
          final loadingNameTop = tester
              .getTopLeft(
                find.text(UserProfile.defaultDisplayNameFor(pubkey)).first,
              )
              .dy;

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            tester.getSemantics(find.byType(UserProfileTile)).label,
            contains(l10n.commonLoading),
          );
          expect(
            tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
            isTrue,
          );
          expect(find.byType(UserIndicatorLine), findsNothing);

          profiles.add(profileWith());
          await tester.pumpAndSettle();

          expect(find.text('Aeontropy'), findsOneWidget);
          expect(
            tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
            isFalse,
          );
          expect(find.byType(UserIndicatorLine), findsOneWidget);
          // The second-line bone held its place, so the name stays put.
          expect(
            tester.getTopLeft(find.text('Aeontropy')).dy,
            moreOrLessEquals(loadingNameTop, epsilon: 1),
          );
        },
      );

      testWidgets("shows the account's generated figure as its avatar", (
        tester,
      ) async {
        // Nothing has come back yet, not even the cache read.
        final profiles = StreamController<UserProfile?>();
        addTearDown(profiles.close);
        await pumpWithProfiles(tester, profiles.stream, resolving: true);
        await tester.pump();

        expect(generatedAvatarFigure(), findsAtLeastNWidgets(1));
      });

      testWidgets(
        'draws the profile it showed before while it reads it again',
        (tester) async {
          // The row left the screen, and its provider with it; the new one
          // has not read the profile back yet.
          final recent = RecentUserProfiles()..remember(pubkey, profileWith());
          final profiles = StreamController<UserProfile?>();
          addTearDown(profiles.close);
          await pumpWithProfiles(
            tester,
            profiles.stream,
            resolving: true,
            recent: recent,
          );

          expect(find.text('Aeontropy'), findsOneWidget);
          expect(
            tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
            isFalse,
          );
          // The picture is in the image cache by then; the test cannot load
          // it, so check the row asks for it.
          expect(
            tester.widget<UserAvatar>(find.byType(UserAvatar)).imageUrl,
            'https://example.invalid/aeontropy.png',
          );
        },
      );

      testWidgets('remembers the profile it draws', (tester) async {
        final recent = RecentUserProfiles();
        final profile = profileWith();
        await pumpWithProfiles(
          tester,
          Stream.value(profile),
          resolving: false,
          recent: recent,
        );
        await tester.pump();

        expect(recent.profileOf(pubkey), same(profile));
      });

      testWidgets('shows the generated name once it is known there is none', (
        tester,
      ) async {
        await pumpWithProfiles(tester, Stream.value(null), resolving: false);

        expect(
          find.text(UserProfile.defaultDisplayNameFor(pubkey)),
          findsOneWidget,
        );
      });

      testWidgets(
        'renders a vanished account immediately while profile resolution runs',
        (tester) async {
          final profiles = StreamController<UserProfile?>();
          addTearDown(profiles.close);
          await pumpWithProfiles(
            tester,
            profiles.stream,
            resolving: true,
            isVanished: true,
          );
          profiles.add(null);
          await tester.pump();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
          expect(
            tester.widget<Skeletonizer>(find.bySubtype<Skeletonizer>()).enabled,
            isFalse,
          );
          expect(
            tester.getSemantics(find.byType(UserProfileTile)).label,
            contains(l10n.profileDeletedAccountName),
          );
          expect(
            tester.getSemantics(find.byType(UserProfileTile)).label,
            isNot(contains(l10n.commonLoading)),
          );
          expect(find.byType(UserIndicatorLine), findsNothing);
        },
      );
    });

    group('follow button', () {
      late int follows;
      late int unfollows;
      late ValueNotifier<bool> following;

      setUp(() {
        follows = 0;
        unfollows = 0;
        following = ValueNotifier(false);
      });

      tearDown(() => following.dispose());

      Finder icon(DivineIconName name) =>
          find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

      Future<void> pumpFollowTile(
        WidgetTester tester, {
        VoidCallback? onTap,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              profileVanishedProvider(pubkey).overrideWith((ref) => false),
              followRelationshipProvider(
                pubkey,
              ).overrideWith((ref) => Stream.value(FollowRelationship.none)),
            ],
            home: Scaffold(
              body: ValueListenableBuilder<bool>(
                valueListenable: following,
                builder: (context, isFollowing, _) => UserProfileTile(
                  pubkey: pubkey,
                  isFollowing: isFollowing,
                  onFollow: () => follows++,
                  onUnfollow: () => unfollows++,
                  onTap: onTap,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('stays a button of its own in a tappable row', (
        tester,
      ) async {
        await pumpFollowTile(tester, onTap: () {});

        final tile = tester.getSemantics(
          find.bySemanticsIdentifier('user_profile_tile_$pubkey'),
        );
        for (final action in [
          find.bySemanticsIdentifier('follow_user'),
          findByTooltip(l10n.peopleListsAddToList),
        ]) {
          final node = tester.getSemantics(action);
          expect(node, isSemantics(isButton: true, hasTapAction: true));
          expect(node.id, isNot(tile.id));
        }
      });

      testWidgets('tapping Follow calls onFollow, never onUnfollow', (
        tester,
      ) async {
        await pumpFollowTile(tester);

        await tester.tap(icon(DivineIconName.userPlus));
        await tester.pump();

        expect(follows, equals(1));
        expect(unfollows, equals(0));
      });

      testWidgets(
        'confirming Unfollow calls onUnfollow even if the row stops showing '
        'Following while the sheet is open',
        (tester) async {
          following.value = true;
          await pumpFollowTile(tester);

          await tester.tap(icon(DivineIconName.userMinus));
          await tester.pumpAndSettle();
          following.value = false;
          await tester.pump();
          await tester.tap(find.text(l10n.unfollowConfirmButton));
          await tester.pumpAndSettle();

          expect(unfollows, equals(1));
          expect(follows, equals(0));
        },
      );

      testWidgets('cancelling the Unfollow sheet calls neither', (
        tester,
      ) async {
        following.value = true;
        await pumpFollowTile(tester);

        await tester.tap(icon(DivineIconName.userMinus));
        await tester.pumpAndSettle();
        expect(find.text(l10n.unfollowConfirmButton), findsOneWidget);
        await tester.tap(find.text(l10n.commonCancel));
        await tester.pumpAndSettle();

        expect(unfollows, equals(0));
        expect(follows, equals(0));
      });
    });

    group('row actions', () {
      /// Leaves [showAddToListButton] to the tile's own default when omitted,
      /// so the default itself is what the first test pins.
      Future<void> pumpActions(
        WidgetTester tester, {
        bool? showAddToListButton,
        Widget? trailing,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              profileVanishedProvider(pubkey).overrideWith((ref) => false),
              followRelationshipProvider(
                pubkey,
              ).overrideWith((ref) => Stream.value(FollowRelationship.none)),
              userProfileReactiveProvider(
                pubkey,
              ).overrideWith((ref) => Stream.value(profileWith())),
            ],
            home: Scaffold(
              body: showAddToListButton == null
                  ? UserProfileTile(
                      pubkey: pubkey,
                      showFollowButton: false,
                      trailing: trailing,
                    )
                  : UserProfileTile(
                      pubkey: pubkey,
                      showFollowButton: false,
                      showAddToListButton: showAddToListButton,
                      trailing: trailing,
                    ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('shows the add-to-list action by default', (tester) async {
        // Nothing passed: this is the constructor default every Following
        // screen rides, and the control for the case below.
        await pumpActions(tester);

        expect(findByTooltip(l10n.peopleListsAddToList), findsOneWidget);
      });

      testWidgets('hides the add-to-list action when told to', (tester) async {
        await pumpActions(tester, showAddToListButton: false);

        expect(findByTooltip(l10n.peopleListsAddToList), findsNothing);
      });

      testWidgets('renders a trailing action at the end of the row', (
        tester,
      ) async {
        await pumpActions(
          tester,
          showAddToListButton: false,
          trailing: const Text('row action'),
        );

        final name = tester.getTopRight(find.text('Aeontropy')).dx;
        final action = tester.getTopLeft(find.text('row action')).dx;
        expect(action, greaterThan(name));
      });
    });
  });
}
