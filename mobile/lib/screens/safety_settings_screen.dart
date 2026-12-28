// ABOUTME: Safety Settings screen - navigation hub for moderation and user safety
// ABOUTME: Provides age verification gate and navigation to sub-screens

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/safety_settings/safety_settings_cubit.dart';
import 'package:openvine/blocs/safety_settings/safety_settings_state.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/utils/dead_image_hosts.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// Page: bridges the moderation services and repositories into
/// [SafetySettingsCubit].
class SafetySettingsScreen extends ConsumerWidget {
  const SafetySettingsScreen({super.key});

  /// Route name for this screen.
  static const routeName = 'safety-settings';

  /// Path for this route.
  static const String path = RoutePaths.safetySettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ageVerificationService = ref.watch(ageVerificationServiceProvider);
    final contentFilterService = ref.watch(contentFilterServiceProvider);
    final videoEventService = ref.watch(videoEventServiceProvider);
    final divineHostFilterService = ref.watch(divineHostFilterServiceProvider);
    final moderationLabelService = ref.watch(moderationLabelServiceProvider);
    final followRepository = ref.watch(followRepositoryProvider);
    final claimantRules = ref.watch(badgeClaimantRulesProvider);
    final contentBlocklistRepository = ref.watch(
      contentBlocklistRepositoryProvider,
    );
    final provenanceFilterService = ref.watch(
      videoProvenanceFilterServiceProvider,
    );
    final isAdultContentLocked = ref.watch(isProtectedMinorProvider);
    final dmVideoBlurPreferenceService = ref.watch(
      dmVideoBlurPreferenceServiceProvider,
    );
    return BlocProvider(
      // Auth-flippable services are re-keyed so the Cubit reloads with the
      // fresh instances rather than operating on stale ones.
      key: ValueKey((
        ageVerificationService,
        contentFilterService,
        videoEventService,
        divineHostFilterService,
        provenanceFilterService,
        moderationLabelService,
        followRepository,
        claimantRules,
        contentBlocklistRepository,
        isAdultContentLocked,
        dmVideoBlurPreferenceService,
      )),
      create: (_) {
        final cubit = SafetySettingsCubit(
          ageVerificationService: ageVerificationService,
          contentFilterService: contentFilterService,
          videoEventService: videoEventService,
          divineHostFilterService: divineHostFilterService,
          provenanceFilterService: provenanceFilterService,
          moderationLabelService: moderationLabelService,
          followRepository: followRepository,
          claimantRules: claimantRules,
          contentBlocklistRepository: contentBlocklistRepository,
          isAdultContentLocked: isAdultContentLocked,
          dmVideoBlurPreferenceService: dmVideoBlurPreferenceService,
        );
        runDetached(
          cubit.load(),
          'load safety settings',
          logName: 'SafetySettingsScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const _AgeVerificationRefresher(child: SafetySettingsView()),
    );
  }
}

/// Keeps the age-verification toggle current while the screen is open.
///
/// Sits above the list, so the toggle stays current while scrolled away.
class _AgeVerificationRefresher extends ConsumerWidget {
  const _AgeVerificationRefresher({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void refresh(Object? _, Object? _) =>
        context.read<SafetySettingsCubit>().refreshAgeVerification();
    ref
      ..listen(protectedMinorClearanceProvider, refresh)
      ..listen(adultContentVerificationVersionProvider, refresh);
    return child;
  }
}

/// View: renders the moderation hub from the Cubit state.
class SafetySettingsView extends StatelessWidget {
  @visibleForTesting
  const SafetySettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsContentSafetyTitle,
        showBackButton: true,
        onBackPressed: context.pop,
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: BlocBuilder<SafetySettingsCubit, SafetySettingsState>(
              builder: (context, state) {
                if (state.status == SafetySettingsStatus.loading) {
                  return const Center(child: BrandedLoadingIndicator(size: 60));
                }
                return SettingsSearchList(
                  children: [
                    DivineSectionHeader(
                      context.l10n.safetySettingsAgeVerification,
                    ),
                    const _AgeVerificationTile(),
                    const SizedBox(height: 8),
                    const _DivineHostedOnlyTile(),
                    const _VerifiedOnlyTile(),
                    DivineSectionHeader(context.l10n.safetySettingsModeration),
                    const _DivineProviderTile(),
                    const _PeopleIFollowProviderTile(),
                    const _CustomLabelersSection(),
                    const _BlurDmVideoPreviewsTile(),
                    SettingsSearchTarget(
                      id: SettingsSearchItem.safetySettingsBlockedUsers.name,
                      child: DivineSectionHeader(
                        context.l10n.safetySettingsBlockedUsers,
                      ),
                    ),
                    const _BadgeRuleSection(),
                    const _BlockedUsersSection(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _AgeVerificationTile extends StatelessWidget {
  const _AgeVerificationTile();

  @override
  Widget build(BuildContext context) {
    final isAgeVerified = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isAgeVerified,
    );
    final isLocked = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isAdultContentLocked,
    );
    final isAwaitingAccountStatus = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isAwaitingAccountStatus,
    );
    final isManagedOnWeb = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isAgeVerificationManagedOnWeb,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSearchTarget(
          id: SettingsSearchItem.safetySettingsAgeConfirmation.name,
          // One node, announced when the account's status arrives, since Try
          // again, which had focus, goes away then. Merged here because the
          // tile's own merge sits below the live-region flag.
          child: MergeSemantics(
            child: Semantics(
              liveRegion: true,
              child: DivineCheckboxTile(
                title: SettingsSearchItem.safetySettingsAgeConfirmation.title(
                  context.l10n,
                ),
                // While the status is unknown the box reads unticked even for
                // someone who ticked it, so say why rather than "required".
                subtitle: isLocked
                    ? context.l10n.safetySettingsAgeLockedForMinor
                    : isAwaitingAccountStatus
                    ? context.l10n.safetySettingsAgeAccountNotConfirmed
                    : usesWebOnlyNsfwControls
                    ? context.l10n.safetySettingsAgeRequiredWebNsfw
                    : context.l10n.safetySettingsAgeRequired,
                value: !isLocked && isAgeVerified,
                onChanged: isLocked || isAwaitingAccountStatus || isManagedOnWeb
                    ? null
                    : (value) => context
                          .read<SafetySettingsCubit>()
                          .setAgeVerified(value),
              ),
            ),
          ),
        ),
        // Never shown to a protected minor: the service reports a known
        // minor as not awaiting.
        if (isAwaitingAccountStatus) const _AccountStatusTryAgain(),
      ],
    );
  }
}

/// Asks Keycast again for the account's status, under the 18+ row while that
/// status is unknown. The scheduled checks stop after a few minutes, until the
/// app next comes back to the foreground.
class _AccountStatusTryAgain extends StatelessWidget {
  const _AccountStatusTryAgain();

  Future<void> _tryAgain(BuildContext context) async {
    final cubit = context.read<SafetySettingsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final noAnswer = context.l10n.safetySettingsAgeCheckFailed;
    final stillUnknown = await cubit.checkAccountStatus();
    if (!stillUnknown || !messenger.mounted) return;
    messenger.showSnackBar(DivineSnackbarContainer.snackBar(noAnswer));
  }

  @override
  Widget build(BuildContext context) {
    final isCheckingAccountStatus = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isCheckingAccountStatus,
    );
    // The label changes while it runs, so a screen reader hears what is
    // happening rather than only that the button is dimmed.
    final label = isCheckingAccountStatus
        ? context.l10n.safetySettingsAgeCheckInProgress
        : context.l10n.safetySettingsAgeCheckTryAgain;
    return Padding(
      // Lines the button text up with the row text: the link button pads its
      // label by its own 4 px halo plus 16 px.
      padding: const EdgeInsetsDirectional.only(start: 40),
      child: DivineButton(
        label: label,
        // Repeats the visible label because a DivineButton, at any size, only
        // reports a button role and an enabled state when it is given one.
        // Here, without it, the label and tap also merge into the list item
        // around the 18+ row.
        semanticLabel: label,
        type: DivineButtonType.link,
        size: DivineButtonSize.small,
        isLoading: isCheckingAccountStatus,
        onPressed: () => _tryAgain(context),
      ),
    );
  }
}

class _DivineHostedOnlyTile extends StatelessWidget {
  const _DivineHostedOnlyTile();

  @override
  Widget build(BuildContext context) {
    final showDivineHostedOnly = context.select(
      (SafetySettingsCubit cubit) => cubit.state.showDivineHostedOnly,
    );
    return SettingsSearchTarget(
      id: SettingsSearchItem.safetySettingsShowDivineHostedOnly.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.sealCheck,
        title: SettingsSearchItem.safetySettingsShowDivineHostedOnly.title(
          context.l10n,
        ),
        subtitle: context.l10n.safetySettingsShowDivineHostedOnlySubtitle,
        value: showDivineHostedOnly,
        onChanged: (value) =>
            context.read<SafetySettingsCubit>().setShowDivineHostedOnly(value),
      ),
    );
  }
}

class _VerifiedOnlyTile extends StatelessWidget {
  const _VerifiedOnlyTile();

  @override
  Widget build(BuildContext context) {
    final showVerifiedOnly = context.select(
      (SafetySettingsCubit cubit) => cubit.state.showVerifiedOnly,
    );
    return SettingsSearchTarget(
      id: SettingsSearchItem.safetySettingsShowVerifiedOnly.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.sealCheck,
        title: SettingsSearchItem.safetySettingsShowVerifiedOnly.title(
          context.l10n,
        ),
        subtitle: context.l10n.safetySettingsShowVerifiedOnlySubtitle,
        value: showVerifiedOnly,
        onChanged: (value) =>
            context.read<SafetySettingsCubit>().setShowVerifiedOnly(value),
      ),
    );
  }
}

class _DivineProviderTile extends StatelessWidget {
  const _DivineProviderTile();

  @override
  Widget build(BuildContext context) {
    // The built-in Divine moderation labeler is always on by product design.
    return DivineSwitchTile(
      leadingIcon: DivineIconName.shieldCheck,
      title: context.l10n.safetySettingsDivine,
      subtitle: context.l10n.safetySettingsDivineSubtitle,
      value: true,
      onChanged: null,
    );
  }
}

class _PeopleIFollowProviderTile extends StatelessWidget {
  const _PeopleIFollowProviderTile();

  @override
  Widget build(BuildContext context) {
    final isEnabled = context.select(
      (SafetySettingsCubit cubit) => cubit.state.isPeopleIFollowEnabled,
    );
    return SettingsSearchTarget(
      id: SettingsSearchItem.safetySettingsPeopleIFollow.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.users,
        title: SettingsSearchItem.safetySettingsPeopleIFollow.title(
          context.l10n,
        ),
        subtitle: context.l10n.safetySettingsPeopleIFollowSubtitle,
        value: isEnabled,
        onChanged: (value) =>
            context.read<SafetySettingsCubit>().setPeopleIFollowEnabled(value),
      ),
    );
  }
}

class _BlurDmVideoPreviewsTile extends StatelessWidget {
  const _BlurDmVideoPreviewsTile();

  @override
  Widget build(BuildContext context) {
    final blurDmVideoPreviews = context.select(
      (SafetySettingsCubit cubit) => cubit.state.blurDmVideoPreviews,
    );
    return SettingsSearchTarget(
      id: SettingsSearchItem.safetySettingsBlurDmVideoPreviews.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.eyeSlash,
        title: SettingsSearchItem.safetySettingsBlurDmVideoPreviews.title(
          context.l10n,
        ),
        subtitle: context.l10n.safetySettingsBlurDmVideoPreviewsSubtitle,
        value: blurDmVideoPreviews,
        onChanged: (value) =>
            context.read<SafetySettingsCubit>().setBlurDmVideoPreviews(value),
      ),
    );
  }
}

class _CustomLabelersSection extends StatelessWidget {
  const _CustomLabelersSection();

  @override
  Widget build(BuildContext context) {
    final customLabelers = context.select(
      (SafetySettingsCubit cubit) => cubit.state.customLabelers,
    );
    return Column(
      children: [
        ...customLabelers.map((pubkey) => _CustomLabelerTile(pubkey: pubkey)),
        SettingsSearchTarget(
          id: SettingsSearchItem.safetySettingsAddCustomLabelerListTitle.name,
          child: DivineListItem(
            title: SettingsSearchItem.safetySettingsAddCustomLabelerListTitle
                .title(
                  context.l10n,
                ),
            subtitle: context.l10n.safetySettingsAddCustomLabelerListSubtitle,
            leading: DivineIcon(
              icon: DivineIconName.plus,
              color: context.vineColors.disabled,
            ),
            onTap: () => _showAddLabelerDialog(context),
          ),
        ),
      ],
    );
  }

  Future<void> _showAddLabelerDialog(BuildContext context) async {
    final cubit = context.read<SafetySettingsCubit>();
    final result = await VineBottomSheet.show<String>(
      context: context,
      scrollable: false,
      contentTitle: context.l10n.safetySettingsAddCustomLabeler,
      body: const _AddLabelerSheet(),
    );
    if (result != null && result.isNotEmpty) {
      await cubit.addLabeler(result);
    }
  }
}

/// One subscribed labeler, identified by profile rather than by raw key.
///
/// Labelers are ordinary accounts with a kind 0, so the name and handle a
/// person recognises are available; a truncated npub told them nothing about
/// which service they had subscribed to.
class _CustomLabelerTile extends ConsumerWidget {
  const _CustomLabelerTile({required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileReactiveProvider(pubkey)).value;
    final identifier =
        profile?.shortDisplayNip05 ?? NostrKeyUtils.npubOrHex(pubkey);

    return ListTile(
      leading: Icon(Icons.label_outline, color: context.vineColors.disabled),
      title: Text(
        profile?.bestDisplayName ?? UserProfile.defaultDisplayNameFor(pubkey),
        style: VineTheme.bodyLargeFont(color: context.vineColors.primaryText),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        identifier,
        style: VineTheme.bodyMediumFont(
          color: context.vineColors.secondaryText,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: DivineIconButton(
        icon: DivineIconName.minus,
        backgroundColor: VineTheme.transparent,
        foregroundColor: context.vineColors.secondaryText,
        showShadow: false,
        tooltip: context.l10n.safetySettingsRemoveLabeler,
        onPressed: () =>
            context.read<SafetySettingsCubit>().removeLabeler(pubkey),
      ),
    );
  }
}

class _AddLabelerSheet extends StatefulWidget {
  const _AddLabelerSheet();

  @override
  State<_AddLabelerSheet> createState() => _AddLabelerSheetState();
}

class _AddLabelerSheetState extends State<_AddLabelerSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        4 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          DivineTextField(
            controller: _controller,
            labelText: context.l10n.safetySettingsAddCustomLabelerHint,
            textCapitalization: TextCapitalization.none,
            autofocus: true,
            filled: true,
            textInputAction: .done,
            onSubmitted: (_) => Navigator.pop(context, _controller.text.trim()),
            spellCheckConfiguration: const SpellCheckConfiguration.disabled(),
          ),
          Row(
            spacing: 16,
            children: [
              Expanded(
                child: DivineButton(
                  label: context.l10n.safetySettingsCancel,
                  type: DivineButtonType.secondary,
                  expanded: true,
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Expanded(
                child: DivineButton(
                  label: context.l10n.safetySettingsAdd,
                  expanded: true,
                  onPressed: () =>
                      Navigator.pop(context, _controller.text.trim()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeRuleSection extends StatelessWidget {
  const _BadgeRuleSection();

  @override
  Widget build(BuildContext context) {
    final rules = context.select(
      (SafetySettingsCubit cubit) => cubit.state.badgeRules,
    );
    if (rules.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 4,
            children: [
              Text(
                context.l10n.badgeAutoBlockTitle,
                style: VineTheme.titleMediumFont(
                  color: context.vineColors.onSurface,
                ),
              ),
              Text(
                context.l10n.badgeAutoBlockHelp,
                style: VineTheme.bodyMediumFont(
                  color: context.vineColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        for (final badge in rules)
          ListTile(
            title: Text(
              badge.identifier,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.primaryText,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              NostrKeyUtils.npubOrHex(badge.pubkey),
              style: VineTheme.bodySmallFont(
                color: context.vineColors.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: DivineButton(
              label: context.l10n.badgesActionRemove,
              semanticLabel:
                  '${context.l10n.badgesActionRemove}, ${badge.identifier}',
              type: .secondary,
              size: .small,
              onPressed: () async {
                final stopped = await context
                    .read<SafetySettingsCubit>()
                    .stopBadgeRule(badge);
                if (!stopped && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    DivineSnackbarContainer.snackBar(
                      context.l10n.commonSomethingWentWrong,
                      error: true,
                    ),
                  );
                }
              },
            ),
          ),
      ],
    );
  }
}

class _BlockedUsersSection extends ConsumerWidget {
  const _BlockedUsersSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blockedUsers = context.select(
      (SafetySettingsCubit cubit) => cubit.state.blockedUsers,
    );
    if (blockedUsers.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Text(
          context.l10n.safetySettingsNoBlockedUsers,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.secondaryText,
          ).copyWith(fontStyle: FontStyle.italic),
        ),
      );
    }
    ref.watch(blockedUserProfilesProvider(blockedUsers));
    return Column(
      children: blockedUsers
          .map(
            (pubkey) => _BlockedUserTile(
              pubkey: pubkey,
              onUnblock: () => _unblockUser(context, pubkey),
            ),
          )
          .toList(),
    );
  }

  Future<void> _unblockUser(BuildContext context, String pubkey) async {
    final cubit = context.read<SafetySettingsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final confirmed = await cubit.unblockUser(pubkey);
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        confirmed
            ? l10n.safetySettingsUserUnblocked
            : l10n.relaySettingsSavedLocallyPublishPending,
        duration: Duration(seconds: confirmed ? 2 : 5),
      ),
    );
  }
}

/// Tile widget for displaying a blocked user with unblock option.
class _BlockedUserTile extends ConsumerWidget {
  const _BlockedUserTile({
    required this.pubkey,
    required this.onUnblock,
  });

  final String pubkey;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(blockedUserProfileProvider(pubkey)).value;
    final displayName =
        profile?.bestDisplayName ?? UserProfile.defaultDisplayNameFor(pubkey);
    // No relationship line here: "You follow" under an account you have
    // blocked reads as a contradiction, so the handle is the whole signal.
    final identifier =
        profile?.shortDisplayNip05 ?? NostrKeyUtils.npubOrHex(pubkey);

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: context.vineColors.disabled),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(11),
          child:
              profile?.picture != null &&
                  isUsableNetworkImageUrl(profile!.picture!)
              ? VineCachedImage(
                  imageUrl: profile.picture!,
                  width: 38,
                  height: 38,
                  placeholder: (context, url) => Image.asset(
                    'assets/icon/acid_avatar.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                  errorWidget: (context, url, error) => Image.asset(
                    'assets/icon/acid_avatar.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                )
              : Image.asset(
                  'assets/icon/acid_avatar.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.cover,
                ),
        ),
      ),
      title: Text(
        displayName,
        style: VineTheme.bodyLargeFont(color: context.vineColors.primaryText),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        identifier,
        style: VineTheme.bodySmallFont(color: context.vineColors.secondaryText),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: DivineButton(
        label: context.l10n.safetySettingsUnblock,
        type: DivineButtonType.link,
        size: DivineButtonSize.small,
        onPressed: onUnblock,
      ),
    );
  }
}
