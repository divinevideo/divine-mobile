// ABOUTME: Settings screen for notification preferences and controls
// ABOUTME: Allows users to customize notification types and behavior

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/notification_settings/notification_settings_cubit.dart';
import 'package:openvine/blocs/notification_settings/notification_settings_state.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/notifications/providers/notification_repository_provider.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Page: bridges Riverpod-provided dependencies into [NotificationSettingsCubit].
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  /// Route name for this screen.
  static const routeName = 'notification-settings';

  /// Path for this route.
  static const String path = RoutePaths.notificationSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferencesService = ref.watch(
      notificationPreferencesServiceProvider,
    );
    final repository = ref.watch(notificationRepositoryProvider);

    return BlocProvider(
      // Both providers watch authServiceProvider, so their identities can
      // change on auth flip; re-key so the Cubit reloads with the fresh
      // dependencies instead of operating on stale ones.
      key: ValueKey((preferencesService, repository)),
      create: (_) {
        final cubit = NotificationSettingsCubit(
          preferencesService: preferencesService,
          notificationRepository: repository,
          // Stable for the container's lifetime: it watches only the
          // dependency-free analytics sink provider.
          notificationAnalytics: ref.read(notificationAnalyticsTrackerProvider),
        );
        runDetached(
          cubit.load(),
          'load notification settings',
          logName: 'NotificationSettingsScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: NotificationSettingsView(
        showDeliveryChoice: !ref.watch(isProtectedMinorProvider),
        showDirectMessages: ref.watch(accountPreferenceSyncProvider) != null,
        showNewPosts: ref.watch(
          isFeatureEnabledProvider(FeatureFlag.newPostNotifications),
        ),
      ),
    );
  }
}

/// View: renders the notification settings UI from the Cubit state.
class NotificationSettingsView extends StatelessWidget {
  @visibleForTesting
  const NotificationSettingsView({
    required this.showNewPosts,
    required this.showDirectMessages,
    required this.showDeliveryChoice,
    super.key,
  });

  /// Whether to offer the delivery choice. Hidden for protected minors, whose
  /// pushes are always summarized.
  final bool showDeliveryChoice;

  final bool showDirectMessages;

  /// Whether to offer the new-post ("bell") toggle. Hidden until the push
  /// service delivers kind 34236, since there is no bell to switch off and
  /// the toggle would change nothing a user could observe.
  final bool showNewPosts;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.vineColors.background,
    appBar: DiVineAppBar(
      title: context.l10n.notificationSettingsTitle,
      showBackButton: true,
      onBackPressed: context.pop,
      actions: [
        DiVineAppBarAction(
          icon: SvgIconSource(DivineIconName.arrowClockwise.assetPath),
          tooltip: context.l10n.notificationSettingsResetTooltip,
          onPressed: () => _onResetPressed(context),
        ),
      ],
    ),
    body: BlocListener<NotificationSettingsCubit, NotificationSettingsState>(
      listenWhen: (previous, current) =>
          previous.markAllAsReadStatus != current.markAllAsReadStatus,
      listener: _onMarkAllAsReadStatusChanged,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child:
              BlocBuilder<NotificationSettingsCubit, NotificationSettingsState>(
                builder: (context, state) {
                  final cubit = context.read<NotificationSettingsCubit>();
                  final prefs = state.preferences;
                  return SettingsSearchList(
                    padding: .fromLTRB(
                      16,
                      16,
                      16,
                      16 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: [
                      if (showDeliveryChoice) ...[
                        DivineSectionHeader(
                          SettingsSearchItem.notificationSettingsDelivery.title(
                            context.l10n,
                          ),
                          padding: const EdgeInsets.only(bottom: 8),
                        ),
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsDelivery
                              .name,
                          child: _DeliveryModePicker(
                            summarized: prefs.summarizedDeliveryEnabled,
                            onChanged: (summarized) => cubit.setPreference(
                              NotificationPreference.summarizedDeliveryEnabled,
                              summarized,
                            ),
                          ),
                        ),
                      ],
                      DivineSectionHeader(
                        context.l10n.notificationSettingsTypes,
                        padding: EdgeInsets.only(
                          top: showDeliveryChoice ? 24 : 0,
                          bottom: 8,
                        ),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem.notificationSettingsLikes.name,
                        child: _NotificationCard(
                          icon: DivineIconName.heart,
                          iconColor: VineTheme.likeRed,
                          title: SettingsSearchItem.notificationSettingsLikes
                              .title(context.l10n),
                          subtitle:
                              context.l10n.notificationSettingsLikesSubtitle,
                          value: prefs.likesEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.likesEnabled,
                            value,
                          ),
                        ),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem
                            .notificationSettingsComments
                            .name,
                        child: _NotificationCard(
                          icon: DivineIconName.chat,
                          iconColor: VineTheme.commentBlue,
                          title: SettingsSearchItem.notificationSettingsComments
                              .title(context.l10n),
                          subtitle:
                              context.l10n.notificationSettingsCommentsSubtitle,
                          value: prefs.commentsEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.commentsEnabled,
                            value,
                          ),
                        ),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem.notificationSettingsFollows.name,
                        child: _NotificationCard(
                          icon: DivineIconName.user,
                          iconColor: VineTheme.vineGreen,
                          title: SettingsSearchItem.notificationSettingsFollows
                              .title(context.l10n),
                          subtitle:
                              context.l10n.notificationSettingsFollowsSubtitle,
                          value: prefs.followsEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.followsEnabled,
                            value,
                          ),
                        ),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem
                            .notificationSettingsMentions
                            .name,
                        child: _NotificationCard(
                          icon: DivineIconName.chat,
                          iconColor: VineTheme.warning,
                          title: SettingsSearchItem.notificationSettingsMentions
                              .title(context.l10n),
                          subtitle:
                              context.l10n.notificationSettingsMentionsSubtitle,
                          value: prefs.mentionsEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.mentionsEnabled,
                            value,
                          ),
                        ),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem.notificationSettingsReposts.name,
                        child: _NotificationCard(
                          icon: DivineIconName.repeat,
                          iconColor: VineTheme.vineGreenDark,
                          title: SettingsSearchItem.notificationSettingsReposts
                              .title(context.l10n),
                          subtitle:
                              context.l10n.notificationSettingsRepostsSubtitle,
                          value: prefs.repostsEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.repostsEnabled,
                            value,
                          ),
                        ),
                      ),
                      if (showDirectMessages)
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsDirectMessages
                              .name,
                          child: _NotificationCard(
                            icon: DivineIconName.envelopeSimple,
                            iconColor: VineTheme.vineGreen,
                            title: SettingsSearchItem
                                .notificationSettingsDirectMessages
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsDirectMessagesSubtitle,
                            value: prefs.directMessagesEnabled,
                            onChanged: (value) => cubit.setPreference(
                              NotificationPreference.directMessagesEnabled,
                              value,
                            ),
                          ),
                        ),
                      if (showNewPosts)
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsNewPosts
                              .name,
                          child: _NotificationCard(
                            icon: DivineIconName.bellSimple,
                            iconColor: VineTheme.vineGreen,
                            title: SettingsSearchItem
                                .notificationSettingsNewPosts
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsNewPostsSubtitle,
                            value: prefs.newPostsEnabled,
                            onChanged: (value) => cubit.setPreference(
                              NotificationPreference.newPostsEnabled,
                              value,
                            ),
                          ),
                        ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem
                            .notificationSettingsCampaigns
                            .name,
                        child: _NotificationCard(
                          icon: DivineIconName.bellSimple,
                          iconColor: VineTheme.vineGreen,
                          title: SettingsSearchItem
                              .notificationSettingsCampaigns
                              .title(context.l10n),
                          subtitle: context
                              .l10n
                              .notificationSettingsCampaignsSubtitle,
                          value: prefs.campaignsEnabled,
                          onChanged: (value) => cubit.setPreference(
                            NotificationPreference.campaignsEnabled,
                            value,
                          ),
                        ),
                      ),
                      DivineSectionHeader(
                        context.l10n.notificationSettingsActions,
                        padding: const EdgeInsets.only(top: 24, bottom: 8),
                      ),
                      SettingsSearchTarget(
                        id: SettingsSearchItem
                            .notificationSettingsMarkAllAsRead
                            .name,
                        child: _ActionCard(
                          icon: DivineIconName.checkCircle,
                          iconColor: VineTheme.vineGreenDark,
                          title: SettingsSearchItem
                              .notificationSettingsMarkAllAsRead
                              .title(context.l10n),
                          subtitle: context
                              .l10n
                              .notificationSettingsMarkAllAsReadSubtitle,
                          isBusy:
                              state.markAllAsReadStatus ==
                              MarkAllAsReadStatus.inProgress,
                          onTap: state.canMarkAllAsRead
                              ? cubit.markAllAsRead
                              : null,
                        ),
                      ),
                      const SizedBox(height: 24),
                      const _InfoCard(),
                    ],
                  );
                },
              ),
        ),
      ),
    ),
  );

  void _onMarkAllAsReadStatusChanged(
    BuildContext context,
    NotificationSettingsState state,
  ) {
    final status = state.markAllAsReadStatus;
    if (status != MarkAllAsReadStatus.success &&
        status != MarkAllAsReadStatus.failure) {
      return;
    }
    final failed = status == MarkAllAsReadStatus.failure;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        failed
            ? context.l10n.notificationSettingsMarkAllAsReadFailed
            : context.l10n.notificationSettingsAllMarkedAsRead,
        error: failed,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onResetPressed(BuildContext context) async {
    await context.read<NotificationSettingsCubit>().resetToDefaults();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.notificationSettingsResetToDefaults,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final DivineIconName icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Card(
    color: context.vineColors.card,
    margin: const EdgeInsets.only(bottom: 8),
    clipBehavior: .hardEdge,
    child: DivineSwitchTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DivineIcon(icon: icon, color: iconColor),
      ),
      title: title,
      subtitle: subtitle,
      value: value,
      onChanged: onChanged,
    ),
  );
}

/// Instant or summarized push delivery, as a single-select pair of cards.
///
/// Tapping the chosen card does nothing: saving an unchanged choice would
/// still sign and publish a new preferences event.
class _DeliveryModePicker extends StatelessWidget {
  const _DeliveryModePicker({
    required this.summarized,
    required this.onChanged,
  });

  /// Whether the summarized mode is the chosen one.
  final bool summarized;

  /// Called with `true` when summarized is picked, `false` for instant.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _DeliveryModeCard(
        icon: DivineIconName.lightning,
        title: context.l10n.notificationSettingsDeliveryInstant,
        subtitle: context.l10n.notificationSettingsDeliveryInstantSubtitle,
        isSelected: !summarized,
        onTap: () {
          if (summarized) onChanged(false);
        },
      ),
      _DeliveryModeCard(
        icon: DivineIconName.clockCountdown,
        title: context.l10n.notificationSettingsDeliverySummarized,
        subtitle: context.l10n.notificationSettingsDeliverySummarizedSubtitle,
        isSelected: summarized,
        onTap: () {
          if (!summarized) onChanged(true);
        },
      ),
    ],
  );
}

class _DeliveryModeCard extends StatelessWidget {
  const _DeliveryModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final DivineIconName icon;
  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Card(
      color: colors.card,
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: .hardEdge,
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        child: ListTile(
          // Same padding and type as the switch rows below, so the two
          // sections read as one list.
          contentPadding: const .symmetric(horizontal: 16),
          selected: isSelected,
          selectedTileColor: colors.surfaceContainer,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: VineTheme.vineGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: DivineIcon(icon: icon, color: VineTheme.vineGreen),
          ),
          title: Text(
            title,
            style: VineTheme.titleMediumFont(color: colors.primaryText),
          ),
          subtitle: Text(
            subtitle,
            style: VineTheme.bodyMediumFont(color: colors.mutedText),
          ),
          // The selected fill is too faint to mark the choice on its own, so
          // the tick does, in the token that clears contrast on that fill in
          // both themes.
          trailing: isSelected
              ? DivineIcon(
                  icon: DivineIconName.check,
                  color: colors.accentPositive,
                )
              : null,
          onTap: onTap,
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isBusy = false,
  });

  final DivineIconName icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Swaps the trailing caret for a spinner while the action runs.
  final bool isBusy;

  @override
  Widget build(BuildContext context) => Card(
    color: context.vineColors.card,
    margin: const EdgeInsets.only(bottom: 8),
    clipBehavior: .hardEdge,
    child: ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: DivineIcon(icon: icon, color: iconColor),
      ),
      title: Text(
        title,
        style: VineTheme.labelLargeFont(color: context.vineColors.primaryText),
      ),
      subtitle: Text(
        subtitle,
        style: VineTheme.bodySmallFont(color: context.vineColors.secondaryText),
      ),
      trailing: isBusy
          ? SizedBox.square(
              dimension: DivineIcon.scaleSize(context, 24),
              child: DivineCircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: context.l10n.commonLoading,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  VineTheme.primary,
                ),
              ),
            )
          : const DivineIcon(
              icon: DivineIconName.caretRight,
              color: VineTheme.primary,
            ),
      onTap: onTap,
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard();

  @override
  Widget build(BuildContext context) => DivineInfoCard(
    tone: DivineInfoCardTone.neutral,
    title: context.l10n.notificationSettingsAbout,
    message: context.l10n.notificationSettingsAboutDescription,
  );
}
