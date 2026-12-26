// ABOUTME: Settings screen for notification preferences and controls
// ABOUTME: Allows users to customize notification types and behavior

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/notification_settings/notification_settings_cubit.dart';
import 'package:openvine/blocs/notification_settings/notification_settings_state.dart';
import 'package:openvine/blocs/post_live_activity_settings/post_live_activity_settings_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/notifications/providers/notification_repository_provider.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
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
    final liveActivityRepository = ref.watch(
      postLiveActivityRepositoryProvider,
    );
    final showLiveActivity =
        liveActivityRepository != null &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.postLiveActivity)) &&
        _signsWithoutPrompting(ref);

    final page = BlocProvider(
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
        showLiveActivity: showLiveActivity,
      ),
    );
    if (!showLiveActivity) return page;
    return BlocProvider(
      // The device-level repository is stable, but re-key on it anyway so a
      // swapped instance reloads instead of driving a stale one.
      key: ValueKey(liveActivityRepository),
      create: (_) {
        final cubit = PostLiveActivitySettingsCubit(
          repository: liveActivityRepository,
        );
        runDetached(
          cubit.load(),
          'load post Live Activity settings',
          logName: 'NotificationSettingsScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: page,
    );
  }
}

/// Whether the signed-in account signs without a prompt, so Live Activities
/// can register for it.
///
/// Watched only once the toggle could show at all, so the screen takes no
/// auth dependency on devices without Live Activities. The auth source
/// changes only with auth state, which the watch covers.
bool _signsWithoutPrompting(WidgetRef ref) {
  ref.watch(currentAuthStateProvider);
  return signsWithoutPrompting(
    ref.watch(authServiceProvider).authenticationSource,
  );
}

/// View: renders the notification settings UI from the Cubit state.
class NotificationSettingsView extends StatelessWidget {
  @visibleForTesting
  const NotificationSettingsView({
    required this.showNewPosts,
    required this.showDirectMessages,
    required this.showDeliveryChoice,
    required this.showLiveActivity,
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

  /// Whether to offer the post Live Activity toggle. Requires a
  /// `PostLiveActivitySettingsCubit` above this view when true.
  final bool showLiveActivity;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: context.vineColors.nav,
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
    body: RoundedContentPanel(
      child: BlocListener<NotificationSettingsCubit, NotificationSettingsState>(
        listenWhen: (previous, current) =>
            previous.markAllAsReadStatus != current.markAllAsReadStatus,
        listener: _onMarkAllAsReadStatusChanged,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child:
                BlocBuilder<
                  NotificationSettingsCubit,
                  NotificationSettingsState
                >(
                  builder: (context, state) {
                    final cubit = context.read<NotificationSettingsCubit>();
                    final prefs = state.preferences;
                    return SettingsSearchList(
                      padding: .only(
                        bottom: 16 + MediaQuery.viewPaddingOf(context).bottom,
                      ),
                      children: [
                        if (showDeliveryChoice) ...[
                          DivineSectionHeader(
                            SettingsSearchItem.notificationSettingsDelivery
                                .title(context.l10n),
                          ),
                          SettingsSearchTarget(
                            id: SettingsSearchItem
                                .notificationSettingsDelivery
                                .name,
                            child: _DeliveryModePicker(
                              summarized: prefs.summarizedDeliveryEnabled,
                              onChanged: (summarized) => cubit.setPreference(
                                NotificationPreference
                                    .summarizedDeliveryEnabled,
                                summarized,
                              ),
                            ),
                          ),
                        ],
                        DivineSectionHeader(
                          context.l10n.notificationSettingsTypes,
                        ),
                        SettingsSearchTarget(
                          id: SettingsSearchItem.notificationSettingsLikes.name,
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.heart,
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
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.chat,
                            title: SettingsSearchItem
                                .notificationSettingsComments
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsCommentsSubtitle,
                            value: prefs.commentsEnabled,
                            onChanged: (value) => cubit.setPreference(
                              NotificationPreference.commentsEnabled,
                              value,
                            ),
                          ),
                        ),
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsFollows
                              .name,
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.user,
                            title: SettingsSearchItem
                                .notificationSettingsFollows
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsFollowsSubtitle,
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
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.chat,
                            title: SettingsSearchItem
                                .notificationSettingsMentions
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsMentionsSubtitle,
                            value: prefs.mentionsEnabled,
                            onChanged: (value) => cubit.setPreference(
                              NotificationPreference.mentionsEnabled,
                              value,
                            ),
                          ),
                        ),
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsReposts
                              .name,
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.repeat,
                            title: SettingsSearchItem
                                .notificationSettingsReposts
                                .title(context.l10n),
                            subtitle: context
                                .l10n
                                .notificationSettingsRepostsSubtitle,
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
                            child: DivineSwitchTile(
                              leadingIcon: DivineIconName.envelopeSimple,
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
                            child: DivineSwitchTile(
                              leadingIcon: DivineIconName.bellSimple,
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
                          child: DivineSwitchTile(
                            leadingIcon: DivineIconName.bellSimple,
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
                        if (showLiveActivity) const _LiveActivityTile(),
                        DivineSectionHeader(
                          context.l10n.notificationSettingsActions,
                        ),
                        SettingsSearchTarget(
                          id: SettingsSearchItem
                              .notificationSettingsMarkAllAsRead
                              .name,
                          child: _ActionCard(
                            icon: DivineIconName.checkCircle,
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
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 24, 16, 0),
                          child: _InfoCard(),
                        ),
                      ],
                    );
                  },
                ),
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

/// Instant or summarized push delivery, as a single-select pair of rows.
///
/// Tapping the chosen row does nothing: saving an unchanged choice would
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
      _DeliveryModeRow(
        icon: DivineIconName.lightning,
        title: context.l10n.notificationSettingsDeliveryInstant,
        subtitle: context.l10n.notificationSettingsDeliveryInstantSubtitle,
        isSelected: !summarized,
        onTap: () {
          if (summarized) onChanged(false);
        },
      ),
      _DeliveryModeRow(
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

class _DeliveryModeRow extends StatelessWidget {
  const _DeliveryModeRow({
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
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      inMutuallyExclusiveGroup: true,
      checked: isSelected,
      child: DivineSelectableRow(
        leadingIcon: icon,
        title: title,
        subtitle: subtitle,
        isSelected: isSelected,
        onTap: onTap,
      ),
    ),
  );
}

class _LiveActivityTile extends StatelessWidget {
  const _LiveActivityTile();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PostLiveActivitySettingsCubit>().state;
    final cubit = context.read<PostLiveActivitySettingsCubit>();
    return DivineSwitchTile(
      leadingIcon: DivineIconName.lockSimple,
      title: context.l10n.notificationSettingsLiveActivityTitle,
      subtitle: state.systemEnabled
          ? context.l10n.notificationSettingsLiveActivitySubtitle
          : context.l10n.notificationSettingsLiveActivityUnavailable,
      value: state.effectivelyOn,
      onChanged: state.systemEnabled ? cubit.setToggleOn : null,
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isBusy = false,
  });

  final DivineIconName icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  /// Swaps the trailing caret for a spinner while the action runs.
  final bool isBusy;

  @override
  Widget build(BuildContext context) => DivineListItem(
    leading: DivineIcon(
      icon: icon,
      color: context.vineColors.onSurfaceVariant,
    ),
    title: title,
    subtitle: subtitle,
    trailing: isBusy
        ? SizedBox.square(
            dimension: DivineIcon.scaleSize(context, 24),
            child: DivineCircularProgressIndicator(
              strokeWidth: 2,
              semanticsLabel: context.l10n.commonLoading,
              valueColor: AlwaysStoppedAnimation<Color>(
                context.vineColors.accentBrand,
              ),
            ),
          )
        : DivineIcon(
            icon: DivineIconName.caretRight,
            color: context.vineColors.accentBrand,
          ),
    enabled: onTap != null,
    onTap: onTap,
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
