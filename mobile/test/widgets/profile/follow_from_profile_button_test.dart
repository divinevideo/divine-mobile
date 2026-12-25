// ABOUTME: Tests for FollowFromProfileButton widget using MyFollowingBloc
// ABOUTME: Validates follow/unfollow button state, tap behavior, and visibility logic

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/widgets/profile/follow_from_profile_button.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockMyFollowingBloc extends MockBloc<MyFollowingEvent, MyFollowingState>
    implements MyFollowingBloc {}

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

void main() {
  group(FollowFromProfileButton, () {
    final viewer = testPubkeyFromSeed(1);
    final author = testPubkeyFromSeed(2);

    late _MockOthersFollowersBloc othersFollowersBloc;
    late _MockContentBlocklistRepository blocklist;
    late MockFollowRepository followRepository;

    setUpAll(() {
      registerFallbackValue(const OthersFollowersIncrementRequested(''));
    });

    setUp(() {
      othersFollowersBloc = _MockOthersFollowersBloc();
      when(() => othersFollowersBloc.state).thenReturn(
        const OthersFollowersState(status: OthersFollowersStatus.success),
      );
      blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.hasBlockedUs(any())).thenReturn(false);
      when(() => blocklist.isBlocked(any())).thenReturn(false);
      when(
        () => blocklist.currentState,
      ).thenReturn(ContentPolicyState.empty());
      followRepository = createMockFollowRepository();
      when(
        () => followRepository.followWithResult(any()),
      ).thenAnswer((_) async => FollowOutcome.published);
    });

    testWidgets('counts the session owner as the new follower while the '
        'client key cache is still empty', (tester) async {
      // NostrClient.publicKey stays '' until the client's key refresh.
      final nostr = createMockNostrService();
      when(() => nostr.publicKey).thenReturn('');
      // As the repository does: the follow shows in the viewer's list before
      // it is published.
      final following = StreamController<List<String>>();
      addTearDown(following.close);
      when(
        () => followRepository.followingStream,
      ).thenAnswer((_) => following.stream);
      when(() => followRepository.followWithResult(any())).thenAnswer((
        _,
      ) async {
        following.add([author]);
        return FollowOutcome.published;
      });

      await tester.pumpWidget(
        testMaterialApp(
          mockNostrService: nostr,
          nostrSession: NostrSessionReadiness.identityKnown(pubkey: viewer),
          mockFollowRepository: followRepository,
          additionalOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          ],
          home: Scaffold(
            body: BlocProvider<OthersFollowersBloc>.value(
              value: othersFollowersBloc,
              child: FollowFromProfileButton(
                pubkey: author,
                displayName: 'Author',
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(
        find.bySemanticsIdentifier(SemanticIds.profileFollowAction),
      );
      await tester.pump();
      await tester.pump();

      final added = verify(
        () => othersFollowersBloc.add(captureAny()),
      ).captured;
      expect(added, hasLength(1));
      expect(
        added.single,
        isA<OthersFollowersIncrementRequested>().having(
          (event) => event.followerPubkey,
          'followerPubkey',
          viewer,
        ),
      );
    });
  });

  group('FollowFromProfileButtonView', () {
    late _MockMyFollowingBloc mockMyFollowingBloc;
    late _MockOthersFollowersBloc mockOthersFollowersBloc;

    setUpAll(() {
      registerFallbackValue(const MyFollowingFollowRequested(''));
      registerFallbackValue(const OthersFollowersIncrementRequested(''));
      registerFallbackValue(const OthersFollowersDecrementRequested(''));
    });

    // Helper to create valid hex pubkeys (64 hex characters)
    String validPubkey(String suffix) {
      final hexSuffix = suffix.codeUnits
          .map((c) => c.toRadixString(16).padLeft(2, '0'))
          .join();
      return hexSuffix.padLeft(64, '0');
    }

    setUp(() {
      mockMyFollowingBloc = _MockMyFollowingBloc();
      mockOthersFollowersBloc = _MockOthersFollowersBloc();
    });

    Widget createTestWidget({
      required String pubkey,
      String? currentUserPubkey,
      bool includeOthersFollowersBloc = false,
      bool isSecondary = false,
    }) {
      Widget child = BlocProvider<MyFollowingBloc>.value(
        value: mockMyFollowingBloc,
        child: FollowFromProfileButtonView(
          pubkey: pubkey,
          displayName: 'Test User',
          currentUserPubkey: currentUserPubkey,
          isSecondary: isSecondary,
        ),
      );

      if (includeOthersFollowersBloc) {
        child = BlocProvider<OthersFollowersBloc>.value(
          value: mockOthersFollowersBloc,
          child: child,
        );
      }

      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SizedBox(width: 200, child: child)),
      );
    }

    group('button state', () {
      testWidgets(
        'renders nothing when the author does not accept interactions from us',
        (tester) async {
          when(
            () => mockMyFollowingBloc.state,
          ).thenReturn(const MyFollowingState());

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: BlocProvider<MyFollowingBloc>.value(
                  value: mockMyFollowingBloc,
                  child: FollowFromProfileButtonView(
                    pubkey: validPubkey('author'),
                    displayName: 'Author',
                    currentUserPubkey: validPubkey('viewer'),
                    canTargetAuthor: false,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          // Absence, not a disabled state — no button, no text, no tooltip.
          expect(find.byType(OutlinedButton), findsNothing);
          expect(find.byType(ElevatedButton), findsNothing);
          expect(find.text('Follow'), findsNothing);
          expect(find.byType(Tooltip), findsNothing);
        },
      );

      testWidgets('shows DivineButton with "Follow" when not following', (
        tester,
      ) async {
        when(
          () => mockMyFollowingBloc.state,
        ).thenReturn(const MyFollowingState(status: MyFollowingStatus.success));

        await tester.pumpWidget(createTestWidget(pubkey: validPubkey('other')));
        await tester.pump();

        expect(find.text('Follow'), findsOneWidget);
        expect(find.byType(DivineButton), findsOneWidget);
        // The unfollow E2E journey watches this button reappear, and does it
        // by id so the assertion survives a non-English device.
        expect(
          find.bySemanticsIdentifier(SemanticIds.profileFollowAction),
          findsOneWidget,
        );
      });

      testWidgets('shows icon-only DivineButton when following', (
        tester,
      ) async {
        final otherPubkey = validPubkey('other');
        when(() => mockMyFollowingBloc.state).thenReturn(
          MyFollowingState(
            status: MyFollowingStatus.success,
            followingPubkeys: [otherPubkey],
          ),
        );

        await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
        await tester.pump();

        // Following state shows icon-only button (no label text)
        expect(find.text('Follow'), findsNothing);
        expect(find.byType(DivineButton), findsOneWidget);
        // Verify it has the userCheck icon
        expect(find.byType(DivineIcon), findsOneWidget);
      });

      testWidgets('announces the icon-only following button as unfollow', (
        tester,
      ) async {
        final otherPubkey = validPubkey('other');
        when(() => mockMyFollowingBloc.state).thenReturn(
          MyFollowingState(
            status: MyFollowingStatus.success,
            followingPubkeys: [otherPubkey],
          ),
        );

        await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.unfollowUserSemanticLabel),
          findsOneWidget,
        );
      });
    });

    group('secondary', () {
      DivineButton button(WidgetTester tester) =>
          tester.widget<DivineButton>(find.byType(DivineButton));

      testWidgets('keeps its label once the person is followed', (
        tester,
      ) async {
        final author = validPubkey('author');
        when(() => mockMyFollowingBloc.state).thenReturn(
          MyFollowingState(
            status: MyFollowingStatus.success,
            followingPubkeys: [author],
          ),
        );

        await tester.pumpWidget(
          createTestWidget(pubkey: author, isSecondary: true),
        );
        await tester.pump();

        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).profileFollowingLabel,
          ),
          findsOneWidget,
        );
      });

      testWidgets('leaves the primary style to the action beside it', (
        tester,
      ) async {
        when(() => mockMyFollowingBloc.state).thenReturn(
          const MyFollowingState(status: MyFollowingStatus.success),
        );

        await tester.pumpWidget(
          createTestWidget(pubkey: validPubkey('author'), isSecondary: true),
        );
        await tester.pump();

        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).profileFollowLabel,
          ),
          findsOneWidget,
        );
        expect(button(tester).type, DivineButtonType.secondary);
      });
    });

    group('interactions', () {
      testWidgets(
        'dispatches $MyFollowingFollowRequested when tapping Follow',
        (
          tester,
        ) async {
          final otherPubkey = validPubkey('other');
          when(
            () => mockMyFollowingBloc.state,
          ).thenReturn(
            const MyFollowingState(status: MyFollowingStatus.success),
          );

          await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
          await tester.pump();

          await tester.tap(find.text('Follow'));
          await tester.pump();

          final captured = verify(
            () => mockMyFollowingBloc.add(captureAny()),
          ).captured;
          expect(
            captured.single,
            isA<MyFollowingFollowRequested>().having(
              (e) => e.pubkey,
              'pubkey',
              otherPubkey,
            ),
          );
        },
      );

      testWidgets(
        'shows unfollow confirmation sheet when tapping follow button',
        (tester) async {
          final otherPubkey = validPubkey('other');
          when(() => mockMyFollowingBloc.state).thenReturn(
            MyFollowingState(
              status: MyFollowingStatus.success,
              followingPubkeys: [otherPubkey],
            ),
          );

          await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
          await tester.pump();

          await tester.tap(find.byType(DivineButton));
          await tester.pumpAndSettle();

          // Verify confirmation sheet is shown
          expect(find.text('Unfollow Test User?'), findsOneWidget);
          expect(find.text('Cancel'), findsOneWidget);
          expect(find.text('Unfollow'), findsOneWidget);
        },
      );

      testWidgets(
        'dispatches $MyFollowingUnfollowRequested when confirming unfollow',
        (tester) async {
          final otherPubkey = validPubkey('other');
          when(() => mockMyFollowingBloc.state).thenReturn(
            MyFollowingState(
              status: MyFollowingStatus.success,
              followingPubkeys: [otherPubkey],
            ),
          );

          await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
          await tester.pump();

          // Open confirmation sheet
          await tester.tap(find.byType(DivineButton));
          await tester.pumpAndSettle();

          // Tap Unfollow to confirm
          await tester.tap(
            find.text(
              lookupAppLocalizations(const Locale('en')).unfollowConfirmButton,
            ),
          );
          await tester.pumpAndSettle();

          // `single` also proves no Follow was sent alongside it.
          final captured = verify(
            () => mockMyFollowingBloc.add(captureAny()),
          ).captured;
          expect(
            captured.single,
            isA<MyFollowingUnfollowRequested>().having(
              (e) => e.pubkey,
              'pubkey',
              otherPubkey,
            ),
          );
        },
      );

      testWidgets(
        'still dispatches Unfollow when the list changes while the sheet is '
        'open',
        (tester) async {
          final otherPubkey = validPubkey('other');
          final following = MyFollowingState(
            status: MyFollowingStatus.success,
            followingPubkeys: [otherPubkey],
          );
          final states = StreamController<MyFollowingState>();
          addTearDown(states.close);
          whenListen(
            mockMyFollowingBloc,
            states.stream,
            initialState: following,
          );

          await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
          await tester.pump();

          await tester.tap(find.byType(DivineButton));
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.text(l10n.unfollowConfirmButton), findsOneWidget);

          // The follow list loses the account while the sheet is open.
          states.add(const MyFollowingState(status: MyFollowingStatus.success));
          await tester.pump();

          await tester.tap(find.text(l10n.unfollowConfirmButton));
          await tester.pumpAndSettle();

          final captured = verify(
            () => mockMyFollowingBloc.add(captureAny()),
          ).captured;
          expect(
            captured.single,
            isA<MyFollowingUnfollowRequested>().having(
              (e) => e.pubkey,
              'pubkey',
              otherPubkey,
            ),
          );
        },
      );

      testWidgets('does not dispatch when cancelling unfollow confirmation', (
        tester,
      ) async {
        final otherPubkey = validPubkey('other');
        when(() => mockMyFollowingBloc.state).thenReturn(
          MyFollowingState(
            status: MyFollowingStatus.success,
            followingPubkeys: [otherPubkey],
          ),
        );

        await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
        await tester.pump();

        // Open confirmation sheet
        await tester.tap(find.byType(DivineButton));
        await tester.pumpAndSettle();

        // Tap Cancel
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        verifyNever(() => mockMyFollowingBloc.add(any()));
      });

      testWidgets('shows localized snackbar when follow toggle fails', (
        tester,
      ) async {
        final otherPubkey = validPubkey('other');
        final states = StreamController<MyFollowingState>();
        addTearDown(states.close);
        whenListen(
          mockMyFollowingBloc,
          states.stream,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
        );

        await tester.pumpWidget(createTestWidget(pubkey: otherPubkey));
        await tester.pump();

        states.add(
          const MyFollowingState(status: MyFollowingStatus.toggleFailure),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.followersUpdateFollowFailed), findsOneWidget);
        expect(find.byType(SnackBar), findsOneWidget);
      });
    });

    group('follower count', () {
      late String otherPubkey;
      late String currentUserPubkey;
      late StreamController<MyFollowingState> edits;

      setUp(() {
        otherPubkey = validPubkey('other');
        currentUserPubkey = validPubkey('me');
        edits = StreamController<MyFollowingState>();
        addTearDown(edits.close);
        when(() => mockOthersFollowersBloc.state).thenReturn(
          const OthersFollowersState(status: OthersFollowersStatus.success),
        );
      });

      MyFollowingState following({required bool madeHere}) => MyFollowingState(
        status: MyFollowingStatus.success,
        followingPubkeys: [otherPubkey],
        hasLocalFollowEdit: madeHere,
      );

      const notFollowing = MyFollowingState(
        status: MyFollowingStatus.success,
        hasLocalFollowEdit: true,
      );

      Future<void> pumpButton(
        WidgetTester tester, {
        required MyFollowingState initialState,
        bool includeOthersFollowersBloc = true,
      }) async {
        whenListen(
          mockMyFollowingBloc,
          edits.stream,
          initialState: initialState,
        );
        await tester.pumpWidget(
          createTestWidget(
            pubkey: otherPubkey,
            currentUserPubkey: currentUserPubkey,
            includeOthersFollowersBloc: includeOthersFollowersBloc,
          ),
        );
        await tester.pump();
      }

      testWidgets('tapping Follow leaves the count to the following list', (
        tester,
      ) async {
        await pumpButton(
          tester,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
        );

        await tester.tap(find.text('Follow'));
        await tester.pump();

        verify(() => mockMyFollowingBloc.add(any())).called(1);
        verifyNever(() => mockOthersFollowersBloc.add(any()));
      });

      testWidgets('counts the viewer when their follow shows in their own '
          'list', (tester) async {
        await pumpButton(
          tester,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
        );

        edits.add(following(madeHere: true));
        await tester.pump();

        expect(
          verify(() => mockOthersFollowersBloc.add(captureAny())).captured,
          equals([
            isA<OthersFollowersIncrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              currentUserPubkey,
            ),
          ]),
        );
      });

      testWidgets('takes the viewer out of the count when they unfollow', (
        tester,
      ) async {
        await pumpButton(tester, initialState: following(madeHere: false));

        edits.add(notFollowing);
        await tester.pump();

        expect(
          verify(() => mockOthersFollowersBloc.add(captureAny())).captured,
          equals([
            isA<OthersFollowersDecrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              currentUserPubkey,
            ),
          ]),
        );
      });

      testWidgets('takes the viewer back out when their follow fails and the '
          'list undoes it', (tester) async {
        await pumpButton(
          tester,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
        );

        edits.add(following(madeHere: true));
        await tester.pump();
        edits.add(notFollowing);
        await tester.pump();
        edits.add(
          notFollowing.copyWith(status: MyFollowingStatus.toggleFailure),
        );
        await tester.pump();

        expect(
          verify(() => mockOthersFollowersBloc.add(captureAny())).captured,
          equals([
            isA<OthersFollowersIncrementRequested>(),
            isA<OthersFollowersDecrementRequested>(),
          ]),
        );
      });

      testWidgets('does not count a follow that only loaded with the list', (
        tester,
      ) async {
        await pumpButton(
          tester,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
        );

        edits.add(following(madeHere: false));
        await tester.pump();

        expect(find.byType(DivineButton), findsOneWidget);
        verifyNever(() => mockOthersFollowersBloc.add(any()));
      });

      testWidgets('changes no count where the profile provides none', (
        tester,
      ) async {
        await pumpButton(
          tester,
          initialState: const MyFollowingState(
            status: MyFollowingStatus.success,
          ),
          includeOthersFollowersBloc: false,
        );

        edits.add(following(madeHere: true));
        await tester.pump();

        expect(tester.takeException(), isNull);
        verifyNever(() => mockOthersFollowersBloc.add(any()));
      });
    });
  });
}
