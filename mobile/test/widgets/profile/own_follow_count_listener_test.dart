// ABOUTME: Tests that a profile's follower count moves with the viewer's own
// ABOUTME: follow of it, and only with a follow made through the same bloc

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';
import 'package:openvine/widgets/profile/own_follow_count_listener.dart';

import '../../helpers/test_pubkeys.dart';

class _MockMyFollowingBloc extends MockBloc<MyFollowingEvent, MyFollowingState>
    implements MyFollowingBloc {}

class _MockOthersFollowersBloc
    extends MockBloc<OthersFollowersEvent, OthersFollowersState>
    implements OthersFollowersBloc {}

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
    }) => tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<MyFollowingBloc>.value(value: following),
          BlocProvider<OthersFollowersBloc>.value(value: followers),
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
