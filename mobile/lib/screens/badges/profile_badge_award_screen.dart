// ABOUTME: Full-screen list of the viewer's own badges, opened from another
// ABOUTME: person's profile menu, that awards a badge to that person in one tap.

import 'package:badge_repository/badge_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/badges/profile_badge_award_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/badges/awarded_badge_card.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:unified_logger/unified_logger.dart';

/// Awards one of the viewer's badges to the person at [recipientPubkey].
///
/// Reached from that person's profile, so the recipient is already known:
/// the viewer picks a badge instead of searching for the person again.
class ProfileBadgeAwardScreen extends ConsumerWidget {
  /// Route name used by GoRouter.
  static const routeName = 'badgeAwardToProfile';

  /// Route path used by GoRouter.
  static const path = '/badges/award-to/:npub';

  /// Creates the screen for [recipientPubkey].
  const ProfileBadgeAwardScreen({required this.recipientPubkey, super.key});

  /// Hex pubkey of the person receiving the badge.
  final String recipientPubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(badgeRepositoryProvider);
    return BlocProvider(
      key: ValueKey((repository, recipientPubkey)),
      create: (_) {
        final cubit = ProfileBadgeAwardCubit(
          repository: repository,
          recipientPubkey: recipientPubkey,
        );
        runDetached(
          cubit.load(),
          'load badges to award from a profile',
          logName: 'ProfileBadgeAwardScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: ProfileBadgeAwardView(recipientPubkey: recipientPubkey),
    );
  }
}

/// Body of [ProfileBadgeAwardScreen].
class ProfileBadgeAwardView extends StatelessWidget {
  /// Creates the view for [recipientPubkey].
  @visibleForTesting
  const ProfileBadgeAwardView({required this.recipientPubkey, super.key});

  /// Hex pubkey of the person receiving the badge.
  final String recipientPubkey;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocListener<ProfileBadgeAwardCubit, ProfileBadgeAwardState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      listener: (context, state) {
        final message = switch (state.actionStatus) {
          ProfileBadgeAwardActionStatus.completed =>
            l10n.badgeAwardToProfileSuccess,
          ProfileBadgeAwardActionStatus.failure => l10n.badgeDetailActionError,
          _ => null,
        };
        if (message == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            message,
            error: state.actionStatus == ProfileBadgeAwardActionStatus.failure,
          ),
        );
      },
      child: Scaffold(
        appBar: DiVineAppBar(
          title: l10n.badgeAwardTitle,
          showBackButton: true,
          // A cold deep link has nothing to pop back to; the person's
          // profile is where this screen is opened from.
          onBackPressed: () => context.safePop(
            fallback: RoutePaths.otherProfileForNpub(
              NostrKeyUtils.encodePubKey(recipientPubkey),
            ),
          ),
        ),
        backgroundColor: context.vineColors.background,
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    UserProfileTile(
                      pubkey: recipientPubkey,
                      showFollowButton: false,
                      showAddToListButton: false,
                      // The enclosing list already pads to the screen inset.
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    const _BadgeList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeList extends StatelessWidget {
  const _BadgeList();

  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (ProfileBadgeAwardCubit cubit) => cubit.state.status,
    );
    final badges = context.select(
      (ProfileBadgeAwardCubit cubit) => cubit.state.badges,
    );
    return switch (status) {
      ProfileBadgeAwardStatus.initial ||
      ProfileBadgeAwardStatus.loading => const BadgePanel(
        child: Center(child: BrandedLoadingIndicator(size: 60)),
      ),
      ProfileBadgeAwardStatus.failure => const _LoadErrorPanel(),
      ProfileBadgeAwardStatus.loaded when badges.isEmpty =>
        const _NoBadgesPanel(),
      ProfileBadgeAwardStatus.loaded => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final badge in badges) _AwardableBadgeCard(badge: badge),
        ],
      ),
    };
  }
}

class _AwardableBadgeCard extends StatelessWidget {
  const _AwardableBadgeCard({required this.badge});

  final CreatedBadgeViewData badge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final coordinate = badge.coordinate;
    final isAwarded = context.select(
      (ProfileBadgeAwardCubit cubit) =>
          cubit.state.awardedCoordinates.contains(coordinate),
    );
    final isAwardingAny = context.select(
      (ProfileBadgeAwardCubit cubit) => cubit.state.isAwarding,
    );
    final isAwardingThis = context.select(
      (ProfileBadgeAwardCubit cubit) =>
          cubit.state.isAwarding && cubit.state.actionCoordinate == coordinate,
    );
    return BadgePanel(
      child: Row(
        spacing: 14,
        children: [
          BadgeMedallion(imageUrl: badge.imageUrl),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  badge.displayName,
                  style: VineTheme.titleMediumFont(
                    color: context.vineColors.onSurface,
                  ),
                ),
                Text(
                  l10n.badgesCreatedAwardSummary(badge.recipientCount),
                  style: VineTheme.bodySmallFont(
                    color: context.vineColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isAwarded)
            DivineButton(
              label: l10n.badgeAwardToProfileAwarded,
              type: DivineButtonType.secondary,
              size: DivineButtonSize.small,
              leadingIcon: DivineIconName.check,
              onPressed: null,
            )
          else
            DivineButton(
              label: l10n.badgeAwardToProfileAction,
              size: DivineButtonSize.small,
              isLoading: isAwardingThis,
              onPressed: isAwardingAny
                  ? null
                  : () => context.read<ProfileBadgeAwardCubit>().award(
                      coordinate,
                    ),
            ),
        ],
      ),
    );
  }
}

class _NoBadgesPanel extends StatelessWidget {
  const _NoBadgesPanel();

  Future<void> _createBadge(BuildContext context) async {
    final cubit = context.read<ProfileBadgeAwardCubit>();
    final created = await context.push<bool>(BadgeEditorScreen.createPath);
    if (created != true || cubit.isClosed) return;
    await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BadgePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(
            l10n.badgesCreatedEmptyTitle,
            style: VineTheme.titleSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
          Text(
            l10n.badgesCreatedEmptySubtitle,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          DivineButton(
            label: l10n.badgesCreateAction,
            leadingIcon: DivineIconName.plus,
            onPressed: () => _createBadge(context),
          ),
        ],
      ),
    );
  }
}

class _LoadErrorPanel extends StatelessWidget {
  const _LoadErrorPanel();

  @override
  Widget build(BuildContext context) {
    return BadgePanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            context.l10n.badgesLoadError,
            style: VineTheme.titleSmallFont(
              color: context.vineColors.primaryText,
            ),
          ),
          DivineButton(
            label: context.l10n.commonRetry,
            onPressed: () => context.read<ProfileBadgeAwardCubit>().load(),
          ),
        ],
      ),
    );
  }
}
