// ABOUTME: Tests that a profile's follower count moves with the viewer's own
// ABOUTME: follow of it, by any control, and not with the list arriving

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/local_follow_edits/local_follow_edits_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/widgets/profile/own_follow_count_listener.dart';

import '../../helpers/test_pubkeys.dart';

class _MockMyFollowingBloc extends MockBloc<MyFollowingEvent, MyFollowingState>
    implements MyFollowingBloc {}

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

class _MockLocalFollowEditsCubit extends MockCubit<Set<String>>
    implements LocalFollowEditsCubit {}

void main() {
  group(OwnFollowCountListener, () {
    final viewer = testPubkeyFromSeed(1);
    final profile = testPubkeyFromSeed(2);
    final someoneElse = testPubkeyFromSeed(3);

    late _MockMyFollowingBloc following;
    late _MockOthersFollowersBloc followers;
    late StreamController<MyFollowingState> edits;

    setUpAll(() {
      registerFallbackValue(const OthersFollowersIncrementRequested(''));
    });

    setUp(() {
      following = _MockMyFollowingBloc();
      followers = _MockOthersFollowersBloc();
      edits = StreamController<MyFollowingState>();
      addTearDown(edits.close);
      whenListen(
        following,
        edits.stream,
        initialState: const MyFollowingState(),
      );
    });

    Future<void> pumpListener(
      WidgetTester tester, {
      required String? viewerPubkey,
      LocalFollowEditsCubit? editsByAnyControl,
    }) => tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<MyFollowingBloc>.value(value: following),
          BlocProvider<OthersFollowersBloc>.value(value: followers),
          if (editsByAnyControl != null)
            BlocProvider<LocalFollowEditsCubit>.value(value: editsByAnyControl),
        ],
        child: OwnFollowCountListener(
          pubkey: profile,
          viewerPubkey: viewerPubkey,
          child: const SizedBox.shrink(),
        ),
      ),
    );

    testWidgets('adds the viewer when they follow the profile, and takes '
        'them out when they unfollow it', (tester) async {
      await pumpListener(tester, viewerPubkey: viewer);

      edits.add(
        MyFollowingState(
          followingPubkeys: [profile],
          hasLocalFollowEdit: true,
        ),
      );
      await tester.pump();
      edits.add(const MyFollowingState(hasLocalFollowEdit: true));
      await tester.pump();

      expect(
        verify(() => followers.add(captureAny())).captured,
        equals([
          isA<OthersFollowersIncrementRequested>().having(
            (event) => event.followerPubkey,
            'followerPubkey',
            viewer,
          ),
          isA<OthersFollowersDecrementRequested>().having(
            (event) => event.followerPubkey,
            'followerPubkey',
            viewer,
          ),
        ]),
      );
    });

    testWidgets('leaves the count alone when the profile only arrives with '
        'the list', (tester) async {
      await pumpListener(tester, viewerPubkey: viewer);

      edits.add(MyFollowingState(followingPubkeys: [profile]));
      await tester.pump();

      expect(following.state.isFollowing(profile), isTrue);
      verifyNever(() => followers.add(any()));
    });

    group('where the edits of every control are known', () {
      late _MockLocalFollowEditsCubit editsByAnyControl;

      setUp(() {
        editsByAnyControl = _MockLocalFollowEditsCubit();
      });

      testWidgets('adds the viewer when another control follows the profile, '
          'and takes them out when that follow is taken back', (tester) async {
        when(() => editsByAnyControl.state).thenReturn({profile});
        await pumpListener(
          tester,
          viewerPubkey: viewer,
          editsByAnyControl: editsByAnyControl,
        );

        // This bloc made no edit: the other control's reached its list.
        edits.add(MyFollowingState(followingPubkeys: [profile]));
        await tester.pump();
        edits.add(const MyFollowingState());
        await tester.pump();

        expect(
          verify(() => followers.add(captureAny())).captured,
          equals([
            isA<OthersFollowersIncrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              viewer,
            ),
            isA<OthersFollowersDecrementRequested>().having(
              (event) => event.followerPubkey,
              'followerPubkey',
              viewer,
            ),
          ]),
        );
      });

      testWidgets('leaves the count alone when the profile only arrives with '
          'the list, whoever else the viewer edited', (tester) async {
        when(() => editsByAnyControl.state).thenReturn({someoneElse});
        await pumpListener(
          tester,
          viewerPubkey: viewer,
          editsByAnyControl: editsByAnyControl,
        );

        edits.add(MyFollowingState(followingPubkeys: [profile]));
        await tester.pump();

        expect(following.state.isFollowing(profile), isTrue);
        verifyNever(() => followers.add(any()));
      });
    });

    testWidgets('leaves the count alone when the viewer follows someone '
        'else', (tester) async {
      await pumpListener(tester, viewerPubkey: viewer);

      edits.add(
        MyFollowingState(
          followingPubkeys: [someoneElse],
          hasLocalFollowEdit: true,
        ),
      );
      await tester.pump();

      expect(following.state.isFollowing(someoneElse), isTrue);
      verifyNever(() => followers.add(any()));
    });

    testWidgets('leaves the count alone with nobody signed in', (
      tester,
    ) async {
      await pumpListener(tester, viewerPubkey: null);

      edits.add(
        MyFollowingState(
          followingPubkeys: [profile],
          hasLocalFollowEdit: true,
        ),
      );
      await tester.pump();

      expect(following.state.isFollowing(profile), isTrue);
      verifyNever(() => followers.add(any()));
    });
  });
}
