// ABOUTME: Tests GroupMembersView: who it lists, in what order, and what its
// ABOUTME: rows do, read from mocked participants and following state.

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/dm/conversation/conversation_participants_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/group_members/group_members_page.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/widgets/user_profile_tile.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockParticipantsCubit extends MockCubit<ConversationParticipantsState>
    implements ConversationParticipantsCubit {}

class _MockMyFollowingBloc extends MockBloc<MyFollowingEvent, MyFollowingState>
    implements MyFollowingBloc {}

class _MockNostrClient extends Mock implements NostrClient {}

final String _viewer = testPubkeyFromSeed(1);
final String _alice = testPubkeyFromSeed(2);
final String _bob = testPubkeyFromSeed(3);

void main() {
  group(GroupMembersView, () {
    late _MockParticipantsCubit participantsCubit;
    late _MockMyFollowingBloc followingBloc;
    late _MockNostrClient nostrClient;
    late MockGoRouter goRouter;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(const MyFollowingListLoadRequested());
    });

    setUp(() {
      participantsCubit = _MockParticipantsCubit();
      followingBloc = _MockMyFollowingBloc();
      nostrClient = _MockNostrClient();
      goRouter = MockGoRouter();
      when(() => nostrClient.publicKey).thenReturn(_viewer);
      when(() => goRouter.go(any())).thenReturn(null);
      when(() => goRouter.push<void>(any())).thenAnswer((_) async {});
      when(
        () => followingBloc.state,
      ).thenReturn(MyFollowingState(followingPubkeys: [_bob]));
    });

    void givenParticipants(ConversationParticipantsState state) {
      when(() => participantsCubit.state).thenReturn(state);
    }

    Widget buildSubject({List<Override>? overrides}) => MockGoRouterProvider(
      goRouter: goRouter,
      child: testMaterialApp(
        additionalOverrides: overrides,
        mockNostrService: nostrClient,
        mockProfileRepository: createMockProfileRepository(),
        nostrSession: NostrSessionReadiness.identityKnown(pubkey: _viewer),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<ConversationParticipantsCubit>.value(
              value: participantsCubit,
            ),
            BlocProvider<MyFollowingBloc>.value(value: followingBloc),
          ],
          child: GroupMembersView(currentUserPubkey: _viewer),
        ),
      ),
    );

    List<String> listedPubkeys(WidgetTester tester) => tester
        .widgetList<UserProfileTile>(find.byType(UserProfileTile))
        .map((tile) => tile.pubkey)
        .toList();

    group('renders', () {
      testWidgets('the screen title', (tester) async {
        givenParticipants(const ConversationParticipantsState());
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.inboxGroupMembers), findsOneWidget);
      });

      testWidgets('a progress indicator while the members load', (
        tester,
      ) async {
        givenParticipants(const ConversationParticipantsState());
        await tester.pumpWidget(buildSubject());

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(UserProfileTile), findsNothing);
      });

      testWidgets('every other member, then the viewer last', (tester) async {
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_alice, _bob],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(listedPubkeys(tester), equals([_alice, _bob, _viewer]));
      });

      testWidgets('the viewer once, even when the list already names them', (
        tester,
      ) async {
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_viewer, _alice],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(listedPubkeys(tester), equals([_alice, _viewer]));
      });

      testWidgets('each member with whether the viewer follows them', (
        tester,
      ) async {
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_alice, _bob],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final tiles = {
          for (final tile in tester.widgetList<UserProfileTile>(
            find.byType(UserProfileTile),
          ))
            tile.pubkey: tile.isFollowing,
        };
        expect(tiles[_alice], isFalse);
        expect(tiles[_bob], isTrue);
      });

      testWidgets('no follow button for a member the viewer blocked', (
        tester,
      ) async {
        final blocklist = ContentBlocklistRepository();
        await blocklist.blockUser(_bob);
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_alice, _bob],
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            overrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            ],
          ),
        );
        await tester.pump();

        final showsFollow = {
          for (final tile in tester.widgetList<UserProfileTile>(
            find.byType(UserProfileTile),
          ))
            tile.pubkey: tile.showFollowButton,
        };
        expect(showsFollow[_alice], isTrue);
        expect(showsFollow[_bob], isFalse);
      });

      testWidgets('no row offers to add its member to a list', (tester) async {
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_alice, _bob],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final tiles = tester.widgetList<UserProfileTile>(
          find.byType(UserProfileTile),
        );
        expect(tiles, hasLength(3));
        expect(
          tiles.map((tile) => tile.showAddToListButton),
          everyElement(isFalse),
        );
      });
    });

    group('interactions', () {
      testWidgets('following a member asks to follow that member', (
        tester,
      ) async {
        givenParticipants(
          ConversationParticipantsState(
            status: ConversationParticipantsStatus.ready,
            participantPubkeys: [_alice, _bob],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        tester
            .widgetList<UserProfileTile>(find.byType(UserProfileTile))
            .singleWhere((tile) => tile.pubkey == _alice)
            .onFollow!();

        final captured = verify(
          () => followingBloc.add(captureAny()),
        ).captured;
        expect(
          captured.single,
          isA<MyFollowingFollowRequested>().having(
            (e) => e.pubkey,
            'pubkey',
            _alice,
          ),
        );
      });
    });

    group('navigation', () {
      testWidgets('a member the viewer may not read sends them to the inbox', (
        tester,
      ) async {
        givenParticipants(
          const ConversationParticipantsState(
            status: ConversationParticipantsStatus.denied,
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(DeniedConversationRedirect), findsOneWidget);
        expect(find.byType(UserProfileTile), findsNothing);
        verify(() => goRouter.go(InboxPage.path)).called(1);
      });
    });
  });

  group(GroupMembersPage, () {
    test('lives under its conversation', () {
      expect(
        GroupMembersPage.pathForId('abc'),
        equals('${ConversationPage.pathForId('abc')}/members'),
      );
      expect(
        GroupMembersPage.pathPattern,
        equals('${ConversationPage.pathPattern}/members'),
      );
    });
  });
}
