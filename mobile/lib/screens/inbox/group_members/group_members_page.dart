// ABOUTME: Lists the people in a group conversation, each with their profile
// ABOUTME: and a follow button. Opened from the group's title and "…" menu.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/conversation/conversation_participants_cubit.dart';
import 'package:openvine/blocs/my_following/my_following_bloc.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/nav_extensions.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:unified_logger/unified_logger.dart';

/// The people in a group conversation (#11938).
///
/// Resolves the members the same way the conversation does, through
/// [ConversationParticipantsCubit], so a deep link and a protected minor get
/// the same answer here as in the thread itself.
class GroupMembersPage extends ConsumerWidget {
  const GroupMembersPage({
    required this.conversationId,
    required this.participantPubkeys,
    super.key,
  });

  /// Route name for this screen.
  static const routeName = 'groupMembers';

  /// Path pattern for GoRouter.
  static const pathPattern = '${ConversationPage.pathPattern}/members';

  /// Build a path for the members of a specific conversation.
  static String pathForId(String id) => RoutePaths.groupMembersForId(id);

  /// Deterministic conversation ID (SHA-256 of sorted pubkeys).
  final String conversationId;

  /// The other members, as the open conversation knew them.
  ///
  /// Only a hint, as on [ConversationPage]: a deep link has none, and the
  /// cubit then reads the members from the conversation row.
  final List<String> participantPubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dmRepository = ref.watch(dmRepositoryProvider);
    final followRepository = ref.watch(followRepositoryProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);
    final currentPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    // Same guard as the conversation (#176): a protected minor reaches no
    // member list the thread itself would refuse to show.
    final isDmRestricted = ref.watch(isDmRestrictedProvider);
    final officialAccounts = ref.watch(officialAccountsServiceProvider);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          key: ValueKey((
            conversationId,
            dmRepository,
            currentPubkey,
            isDmRestricted,
            officialAccounts,
          )),
          create: (_) {
            final cubit = ConversationParticipantsCubit(
              dmRepository: dmRepository,
              conversationId: conversationId,
              initialParticipantPubkeys: participantPubkeys,
              isDmRestricted: () => isDmRestricted,
              isApprovedRecipient: officialAccounts.isReadableByProtectedMinor,
            );
            runDetached(
              cubit.load(),
              'load group members',
              logName: 'GroupMembersPage',
              category: LogCategory.ui,
            );
            return cubit;
          },
        ),
        BlocProvider(
          key: ValueKey((followRepository, blocklistRepository, currentPubkey)),
          create: (_) => MyFollowingBloc(
            followRepository: followRepository,
            contentBlocklistRepository: blocklistRepository,
            consumptionAnalytics: ref.read(consumptionAnalyticsTrackerProvider),
          )..add(const MyFollowingListLoadRequested()),
        ),
      ],
      child: GroupMembersView(currentUserPubkey: currentPubkey),
    );
  }
}

/// The member list, read from [ConversationParticipantsCubit].
class GroupMembersView extends StatelessWidget {
  @visibleForTesting
  const GroupMembersView({required this.currentUserPubkey, super.key});

  /// The viewer, listed last. Null while signed out.
  final String? currentUserPubkey;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ConversationParticipantsCubit>().state;
    if (state.status == ConversationParticipantsStatus.denied) {
      return const DeniedConversationRedirect();
    }
    return Scaffold(
      backgroundColor: context.vineColors.surface,
      appBar: DiVineAppBar(
        title: context.l10n.inboxGroupMembers,
        showBackButton: true,
        // A link opens this screen with nothing under it; fall back to the
        // conversation it belongs to.
        onBackPressed: () => context.safePop(
          fallback: ConversationPage.pathForId(
            context.read<ConversationParticipantsCubit>().conversationId,
          ),
        ),
        backgroundColor: context.vineColors.surface,
      ),
      body: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(VineTheme.bottomSheetBorderRadius),
        ),
        child: ColoredBox(
          color: context.vineColors.surfaceContainerHigh,
          child: switch (state.status) {
            ConversationParticipantsStatus.loading ||
            ConversationParticipantsStatus.denied => const Center(
              child: DivineCircularProgressIndicator(),
            ),
            ConversationParticipantsStatus.ready => _MemberList(
              pubkeys: [
                // The route's list never holds the viewer; a note to yourself
                // is the one thread that names them, and they belong at the
                // end.
                ...state.participantPubkeys.where(
                  (p) => p != currentUserPubkey,
                ),
                ?currentUserPubkey,
              ],
            ),
          },
        ),
      ),
    );
  }
}

class _MemberList extends StatelessWidget {
  const _MemberList({required this.pubkeys});

  final List<String> pubkeys;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: pubkeys.length,
      itemBuilder: (context, index) => _MemberRow(
        pubkey: pubkeys[index],
        index: index,
      ),
    );
  }
}

class _MemberRow extends ConsumerWidget {
  const _MemberRow({required this.pubkey, required this.index});

  final String pubkey;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A blocked member stays listed, but a follow of them is never published,
    // so the row offers none.
    ref.watch(blocklistVersionProvider);
    final isBlocked = ref
        .read(contentBlocklistRepositoryProvider)
        .isBlocked(pubkey);
    return BlocSelector<MyFollowingBloc, MyFollowingState, bool>(
      selector: (state) => state.isFollowing(pubkey),
      builder: (context, isFollowing) => UserProfileTile(
        pubkey: pubkey,
        index: index,
        onTap: () => context.pushOtherProfile(pubkey),
        showAddToListButton: false,
        showFollowButton: !isBlocked,
        isFollowing: isFollowing,
        onFollow: () => context.read<MyFollowingBloc>().add(
          MyFollowingFollowRequested(pubkey),
        ),
        onUnfollow: () => context.read<MyFollowingBloc>().add(
          MyFollowingUnfollowRequested(pubkey),
        ),
      ),
    );
  }
}
