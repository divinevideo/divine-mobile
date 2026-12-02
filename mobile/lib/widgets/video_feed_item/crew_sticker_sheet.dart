// ABOUTME: The sheet a crew sticker on a video opens: everyone it names that
// ABOUTME: the viewer may see, each with a follow button and their profile.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/crew_sticker_people/crew_sticker_people_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_navigation.dart';
import 'package:openvine/widgets/user_profile_tile.dart';

/// Lists the people a crew sticker names, by their hex [pubkeys] in the order
/// it shows them, each with a follow button, while the video pauses.
Future<void> showCrewStickerSheet(
  BuildContext context,
  List<String> pubkeys,
) {
  return context.showVideoPausingVineBottomSheet<void>(
    title: Text(context.l10n.videoStickerCrewSheetTitle),
    expanded: false,
    scrollable: false,
    isScrollControlled: true,
    body: CrewStickerPeople(pubkeys: pubkeys),
  );
}

/// The people [pubkeys] name, each a row with a follow button; a tap on a
/// row closes the sheet and opens their profile.
///
/// Anyone the viewer blocked or muted, or who blocked or muted the viewer, is
/// left out, as their comments are.
class CrewStickerPeople extends ConsumerWidget {
  const CrewStickerPeople({required this.pubkeys, super.key});

  /// The hex pubkeys of the people, in the order the sticker shows them.
  final List<String> pubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followRepository = ref.watch(followRepositoryProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final isHidden = ref.watch(hiddenAuthorFilterProvider);
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          // A new account's follows start the list over.
          key: ValueKey((followRepository, blocklistRepository)),
          create: (_) => MyFollowingBloc(
            consumptionAnalytics: ref.read(consumptionAnalyticsTrackerProvider),
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
          )..add(const MyFollowingListLoadRequested()),
        ),
        BlocProvider(
          // A block or mute while the sheet is open takes them off it.
          key: ValueKey(isHidden),
          create: (_) =>
              CrewStickerPeopleCubit(pubkeys: pubkeys, isHidden: isHidden),
        ),
      ],
      child: const _CrewStickerPeopleList(),
    );
  }
}

class _CrewStickerPeopleList extends StatelessWidget {
  const _CrewStickerPeopleList();

  @override
  Widget build(BuildContext context) {
    final pubkeys = context.watch<CrewStickerPeopleCubit>().state;
    if (pubkeys.isEmpty) {
      return Padding(
        padding: const .fromLTRB(16, 8, 16, 24),
        child: Text(
          context.l10n.videoStickerCrewSheetEmpty,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.secondaryText,
          ),
        ),
      );
    }
    // The sheet is as tall as its rows, and scrolls them on a short screen.
    return Column(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: pubkeys.length,
            itemBuilder: (context, index) {
              final pubkey = pubkeys[index];
              return BlocSelector<MyFollowingBloc, MyFollowingState, bool>(
                selector: (state) => state.isFollowing(pubkey),
                builder: (context, isFollowing) => UserProfileTile(
                  pubkey: pubkey,
                  index: index,
                  showAddToListButton: false,
                  onTap: () =>
                      LinkifiedTextNavigation.navigateToProfileFromModal(
                        context,
                        pubkey,
                      ),
                  isFollowing: isFollowing,
                  onFollow: () => context.read<MyFollowingBloc>().add(
                    MyFollowingFollowRequested(pubkey),
                  ),
                  onUnfollow: () => context.read<MyFollowingBloc>().add(
                    MyFollowingUnfollowRequested(pubkey),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
