// ABOUTME: Keeps a profile's follower count in step with the viewer's own
// ABOUTME: follow or unfollow of that profile, including when it fails

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/local_follow_edits/local_follow_edits_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/blocs/others_followers/others_followers_bloc.dart';

/// Moves the follower count of [pubkey] with the viewer's own follow of them.
///
/// The count rises when the follow shows in the viewer's own following list
/// and falls when they unfollow. Both come from that list, so a follow or
/// unfollow that fails, and that the list takes back, takes the count back
/// too. Only the viewer's own edit counts: the list loading is not a new
/// follow.
///
/// An edit made through this [MyFollowingBloc] always counts. One made by
/// another control, which has a bloc of its own, counts where a
/// [LocalFollowEditsCubit] is provided above this listener. A screen that
/// shows two such controls at once provides one.
///
/// Does nothing where no [OthersFollowersBloc] is provided or nobody is
/// signed in.
class OwnFollowCountListener
    extends BlocListener<MyFollowingBloc, MyFollowingState> {
  OwnFollowCountListener({
    required String pubkey,
    required String? viewerPubkey,
    super.key,
    super.child,
  }) : super(
         listenWhen: (previous, current) =>
             previous.isFollowing(pubkey) != current.isFollowing(pubkey),
         listener: (context, state) {
           final editedByAnotherControl =
               context.read<LocalFollowEditsCubit?>()?.state.contains(
                 pubkey,
               ) ??
               false;
           if (!state.hasLocalFollowEdit && !editedByAnotherControl) return;
           final followers = context.read<OthersFollowersBloc?>();
           if (viewerPubkey == null || followers == null) return;
           followers.add(
             state.isFollowing(pubkey)
                 ? OthersFollowersIncrementRequested(viewerPubkey)
                 : OthersFollowersDecrementRequested(viewerPubkey),
           );
         },
       );
}
