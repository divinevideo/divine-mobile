// ABOUTME: Task-oriented Settings destinations for viewing, creating, connections, and help.
// ABOUTME: Reuses the existing controls so moving them does not change stored preferences.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/screens/feature_flag_screen.dart';
import 'package:openvine/features/monetization/monetization_storefront_policy.dart';
import 'package:openvine/features/year_in_review/year_in_review_page.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/apps/apps_directory_screen.dart';
import 'package:openvine/screens/apps/apps_permissions_screen.dart';
import 'package:openvine/screens/badges/badges_screen.dart';
import 'package:openvine/screens/content_filters_screen.dart';
import 'package:openvine/screens/creator_analytics_screen.dart';
import 'package:openvine/screens/developer_options_screen.dart';
import 'package:openvine/screens/settings/account_content_labels_tile.dart';
import 'package:openvine/screens/settings/appearance_settings_screen.dart';
import 'package:openvine/screens/settings/bluesky_settings_screen.dart';
import 'package:openvine/screens/settings/content_preferences_screen.dart';
import 'package:openvine/screens/settings/crossposting_settings_screen.dart';
import 'package:openvine/screens/settings/general_settings_screen.dart';
import 'package:openvine/screens/settings/legal_screen.dart';
import 'package:openvine/screens/settings/mirror_front_camera_setting.dart';
import 'package:openvine/screens/settings/monetization_links_settings_screen.dart';
import 'package:openvine/screens/settings/recording_gallery_backup_setting.dart';
import 'package:openvine/screens/settings/remix_setting.dart';
import 'package:openvine/screens/settings/search/settings_search_availability.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/storage/storage_management_page.dart';
import 'package:openvine/screens/settings/support_center_screen.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:package_info_plus/package_info_plus.dart';

class _SettingsCategoryScaffold extends StatelessWidget {
  const _SettingsCategoryScaffold({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: DiVineAppBar(
      title: title,
      showBackButton: true,
      onBackPressed: () => context.safePop(fallback: RoutePaths.settings),
    ),
    backgroundColor: context.vineColors.nav,
    body: RoundedContentPanel(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SettingsSearchList(children: children),
        ),
      ),
    ),
  );
}

class ViewingSettingsScreen extends StatelessWidget {
  const ViewingSettingsScreen({super.key});

  static const routeName = 'settings-viewing';
  static const String path = RoutePaths.settingsViewing;

  @override
  Widget build(BuildContext context) => _SettingsCategoryScaffold(
    title: context.l10n.settingsWhatYouSeeTitle,
    children: [
      DivineSectionHeader(context.l10n.generalSettingsSectionViewing),
      const ContentLanguageSetting(),
      const ClosedCaptionsSetting(),
      const SquareVideosSetting(),
      const StatsVisibilitySettings(),
      DivineListTile(
        icon: DivineIconName.funnelSimple,
        title: SettingsSearchItem.contentPreferencesContentFilters.title(
          context.l10n,
        ),
        subtitle: context.l10n.contentPreferencesContentFiltersSubtitle,
        onTap: () => context.push(ContentFiltersScreen.path),
      ),
    ],
  );
}

class CreatingSettingsScreen extends ConsumerWidget {
  const CreatingSettingsScreen({super.key});

  static const routeName = 'settings-creating';
  static const String path = RoutePaths.settingsCreating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAuthenticated = ref.watch(
      settingsSearchRequirementProvider(
        SettingsSearchRequirement.authenticated,
      ),
    );
    final blueskyEnabled = ref.watch(
      settingsSearchRequirementProvider(SettingsSearchRequirement.bluesky),
    );
    final crosspostingEnabled = ref.watch(
      settingsSearchRequirementProvider(SettingsSearchRequirement.crossposting),
    );
    final mobileControls = ref.watch(
      settingsSearchRequirementProvider(SettingsSearchRequirement.mobile),
    );
    return _SettingsCategoryScaffold(
      title: context.l10n.settingsCreateShareTitle,
      children: [
        DivineSectionHeader(context.l10n.generalSettingsSectionCreating),
        const HoldToRecordSetting(),
        if (mobileControls) ...[
          const MirrorFrontCameraSetting(),
          const MusicModeSetting(),
        ],
        const AudioSharingSetting(),
        // Stored in the account's kind 0, so it needs a signed-in account.
        if (isAuthenticated) const RemixSetting(),
        // Android and iOS only, like the gallery import that brings the
        // copies back.
        if (mobileControls) const RecordingGalleryBackupSetting(),
        if (crosspostingEnabled || blueskyEnabled)
          DivineSectionHeader(context.l10n.generalSettingsSectionIntegrations),
        if (crosspostingEnabled)
          DivineListTile(
            icon: DivineIconName.shareNetwork,
            title: SettingsSearchItem.settingsCrosspostingTitle.title(
              context.l10n,
            ),
            subtitle: context.l10n.settingsCrosspostingSubtitle,
            onTap: () => context.push(CrosspostingSettingsScreen.path),
          ),
        if (blueskyEnabled)
          DivineListTile(
            icon: DivineIconName.shareNetwork,
            title: SettingsSearchItem.settingsBlueskyPublishing.title(
              context.l10n,
            ),
            subtitle: context.l10n.settingsBlueskyPublishingSubtitle,
            onTap: () => context.push(BlueskySettingsScreen.path),
          ),
        DivineSectionHeader(context.l10n.settingsCreatorToolsSection),
        const YearInReviewEntryTile(),
        DivineListTile(
          icon: DivineIconName.trendUp,
          title: SettingsSearchItem.settingsCreatorAnalytics.title(
            context.l10n,
          ),
          onTap: () => context.push(CreatorAnalyticsScreen.path),
        ),
        DivineListTile(
          icon: DivineIconName.sealCheck,
          title: SettingsSearchItem.settingsBadgesTitle.title(context.l10n),
          subtitle: context.l10n.settingsBadgesSubtitle,
          onTap: () => context.push(BadgesScreen.path),
        ),
        if (isAuthenticated)
          DivineListTile(
            icon: DivineIconName.heart,
            title: SettingsSearchItem.monetizationSettingsTitle.title(
              context.l10n,
            ),
            subtitle: usesAppleAppStoreTipPolicy
                ? context.l10n.monetizationTipsSettingsSubtitle
                : context.l10n.monetizationSettingsSubtitle,
            onTap: () => context.push(MonetizationLinksSettingsScreen.path),
          ),
        DivineSectionHeader(context.l10n.contentPreferencesAccountLabels),
        const AccountContentLabelsTile(),
      ],
    );
  }
}

class AppPreferencesSettingsScreen extends ConsumerWidget {
  const AppPreferencesSettingsScreen({super.key});

  static const routeName = 'settings-app-preferences';
  static const String path = RoutePaths.settingsAppPreferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDeveloperMode = ref.watch(
      settingsSearchRequirementProvider(SettingsSearchRequirement.developer),
    );
    return _SettingsCategoryScaffold(
      title: context.l10n.settingsAppPreferencesTitle,
      children: [
        DivineSectionHeader(context.l10n.generalSettingsSectionApp),
        const AppLanguageSetting(),
        DivineListTile(
          icon: DivineIconName.sun,
          title: SettingsSearchItem.appearanceSettingsTitle.title(context.l10n),
          subtitle: context.l10n.appearanceSettingsSubtitle,
          onTap: () => context.push(AppearanceSettingsScreen.path),
        ),
        DivineListTile(
          icon: DivineIconName.stackSimple,
          title: SettingsSearchItem.settingsStorageTitle.title(context.l10n),
          onTap: () => context.push(StorageManagementPage.path),
        ),
        DivineSectionHeader(context.l10n.settingsAdvancedSection),
        DivineListTile(
          icon: DivineIconName.bracketsAngle,
          title: SettingsSearchItem.settingsExperimentalFeatures.title(
            context.l10n,
          ),
          subtitle: context.l10n.settingsExperimentalFeaturesSubtitle,
          semanticIdentifier: SemanticIds.settingsExperimentalFeaturesRow,
          onTap: () => context.push(FeatureFlagScreen.path),
        ),
        if (isDeveloperMode)
          DivineListTile(
            icon: DivineIconName.bracketsAngle,
            title: SettingsSearchItem.settingsDeveloperOptions.title(
              context.l10n,
            ),
            subtitle: context.l10n.settingsDeveloperOptionsSubtitle,
            onTap: () => context.push(DeveloperOptionsScreen.path),
          ),
      ],
    );
  }
}

class ConnectionsSettingsScreen extends ConsumerWidget {
  const ConnectionsSettingsScreen({super.key});

  static const routeName = 'settings-connections';
  static const String path = RoutePaths.settingsConnections;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _SettingsCategoryScaffold(
        title: context.l10n.settingsConnectionsTitle,
        children: [
          DivineSectionHeader(context.l10n.generalSettingsSectionIntegrations),
          if (ref.watch(
            settingsSearchRequirementProvider(
              SettingsSearchRequirement.sandbox,
            ),
          ))
            DivineListTile(
              icon: DivineIconName.graph,
              title: SettingsSearchItem.settingsIntegratedApps.title(
                context.l10n,
              ),
              subtitle: context.l10n.settingsIntegratedAppsSubtitle,
              onTap: () => context.push(AppsDirectoryScreen.path),
            ),
          DivineListTile(
            icon: DivineIconName.shieldCheck,
            title: SettingsSearchItem.settingsIntegrationPermissions.title(
              context.l10n,
            ),
            subtitle: context.l10n.settingsIntegrationPermissionsSubtitle,
            onTap: () => context.push(AppsPermissionsScreen.path),
          ),
          DivineSectionHeader(context.l10n.settingsNostrNetworkSection),
          DivineListTile(
            icon: DivineIconName.graph,
            title: SettingsSearchItem.settingsNostrSettings.title(context.l10n),
            subtitle: context.l10n.nostrSettingsIntro,
            semanticIdentifier: SemanticIds.settingsNostrRow,
            onTap: () => context.push(RoutePaths.settingsNostrNetwork),
          ),
        ],
      );
}

class HelpAboutSettingsScreen extends StatelessWidget {
  const HelpAboutSettingsScreen({super.key});

  static const routeName = 'settings-help-about';
  static const String path = RoutePaths.settingsHelpAbout;

  @override
  Widget build(BuildContext context) => _SettingsCategoryScaffold(
    title: context.l10n.settingsHelpAboutTitle,
    children: [
      DivineListTile(
        icon: DivineIconName.question,
        title: SettingsSearchItem.settingsSupportCenter.title(context.l10n),
        onTap: () => context.push(SupportCenterScreen.path),
      ),
      DivineSectionHeader(context.l10n.settingsAboutDivineSection),
      SettingsSearchTarget(
        id: SettingsSearchItem.settingsShareDivine.name,
        child: DivineListTile(
          icon: DivineIconName.shareNetwork,
          title: SettingsSearchItem.settingsShareDivine.title(context.l10n),
          onTap: () => showShareSheet(
            context,
            ShareParams(text: AppConstants.downloadUrl),
          ),
        ),
      ),
      DivineListTile(
        icon: DivineIconName.globe,
        title: SettingsSearchItem.settingsLegal.title(context.l10n),
        onTap: () => context.push(LegalScreen.path),
      ),
      FutureBuilder<PackageInfo>(
        future: PackageInfo.fromPlatform(),
        builder: (context, snapshot) {
          final info = snapshot.data;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              info == null
                  ? context.l10n.settingsVersionEmpty
                  : context.l10n.settingsVersion(
                      '${info.version}+${info.buildNumber}',
                    ),
              style: VineTheme.bodyMediumFont(
                color: context.vineColors.mutedText,
              ),
            ),
          );
        },
      ),
    ],
  );
}
