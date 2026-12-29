import 'package:openvine/blocs/settings_search/settings_search_cubit.dart';
import 'package:openvine/features/monetization/monetization_storefront_policy.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/routes/apps_routes.dart';
import 'package:openvine/router/routes/lists_routes.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/router/routes/video_routes.dart';

/// Gates which [SettingsSearchItem]s search offers; keep each in step with the
/// screen that renders the item. Never reads a control's current value.
enum SettingsSearchRequirement {
  always,
  authenticated,
  mobile,
  crossposting,
  bluesky,
  developer,
  sandbox,
  advancedRelays,
  credentials,
  directMessages,
  newPosts,
  postLiveActivity,
  deliveryChoice,
  typingIndicators,
}

/// Stable descriptors for controls and destinations in Settings.
/// Labels are resolved again whenever the app locale changes.
enum SettingsSearchItem {
  settingsAccountTitle(SettingsSearchRequirement.always),
  settingsWhatYouSeeTitle(SettingsSearchRequirement.always),
  watchHistoryTitle(SettingsSearchRequirement.always),
  settingsCreateShareTitle(SettingsSearchRequirement.always),
  settingsNotifications(SettingsSearchRequirement.always),
  settingsPrivacySafetyTitle(SettingsSearchRequirement.always),
  settingsAppPreferencesTitle(SettingsSearchRequirement.always),
  settingsConnectionsTitle(SettingsSearchRequirement.always),
  settingsHelpAboutTitle(SettingsSearchRequirement.always),
  contentPreferencesContentLanguage(SettingsSearchRequirement.always),
  generalSettingsClosedCaptions(SettingsSearchRequirement.always),
  generalSettingsVideoShapeSquareOnly(SettingsSearchRequirement.always),
  generalSettingsShowTotalLoops(SettingsSearchRequirement.always),
  generalSettingsShowVideoLoops(SettingsSearchRequirement.always),
  generalSettingsShowPublishedDate(SettingsSearchRequirement.always),
  contentPreferencesContentFilters(SettingsSearchRequirement.always),
  generalSettingsHoldToRecord(SettingsSearchRequirement.always),
  settingsMirrorFrontCamera(SettingsSearchRequirement.mobile),
  contentPreferencesMusicMode(SettingsSearchRequirement.mobile),
  contentPreferencesAudioSharing(SettingsSearchRequirement.always),
  remixSettingAllowTitle(SettingsSearchRequirement.authenticated),
  settingsBackUpRecordings(SettingsSearchRequirement.mobile),
  contentPreferencesAccountLabels(SettingsSearchRequirement.always),
  settingsCrosspostingTitle(SettingsSearchRequirement.crossposting),
  settingsBlueskyPublishing(SettingsSearchRequirement.bluesky),
  settingsCreatorAnalytics(SettingsSearchRequirement.always),
  settingsBadgesTitle(SettingsSearchRequirement.always),
  monetizationSettingsTitle(SettingsSearchRequirement.authenticated),
  settingsAppLanguage(SettingsSearchRequirement.always),
  appearanceSettingsTitle(SettingsSearchRequirement.always),
  appearanceSettingsSystem(SettingsSearchRequirement.always),
  appearanceSettingsLight(SettingsSearchRequirement.always),
  appearanceSettingsDark(SettingsSearchRequirement.always),
  appearanceSettingsTextSize(SettingsSearchRequirement.always),
  settingsStorageTitle(SettingsSearchRequirement.always),
  settingsExperimentalFeatures(SettingsSearchRequirement.always),
  settingsDeveloperOptions(SettingsSearchRequirement.developer),
  settingsIntegratedApps(SettingsSearchRequirement.sandbox),
  settingsIntegrationPermissions(SettingsSearchRequirement.always),
  settingsNostrSettings(SettingsSearchRequirement.always),
  nostrSettingsClientAttribution(SettingsSearchRequirement.authenticated),
  nostrSettingsRelays(SettingsSearchRequirement.advancedRelays),
  nostrSettingsRelayDiagnostics(SettingsSearchRequirement.advancedRelays),
  nostrSettingsMediaServers(SettingsSearchRequirement.always),
  nostrSettingsSignatureVerification(SettingsSearchRequirement.always),
  privacySettingsShareUsage(SettingsSearchRequirement.always),
  privacySettingsTypingIndicators(SettingsSearchRequirement.typingIndicators),
  settingsContentSafetyTitle(SettingsSearchRequirement.always),
  safetySettingsAgeConfirmation(SettingsSearchRequirement.always),
  safetySettingsShowDivineHostedOnly(SettingsSearchRequirement.always),
  safetySettingsShowVerifiedOnly(SettingsSearchRequirement.always),
  safetySettingsPeopleIFollow(SettingsSearchRequirement.always),
  safetySettingsBlurDmVideoPreviews(SettingsSearchRequirement.always),
  safetySettingsBlockedUsers(SettingsSearchRequirement.always),
  notificationSettingsDelivery(SettingsSearchRequirement.deliveryChoice),
  notificationSettingsLikes(SettingsSearchRequirement.always),
  notificationSettingsComments(SettingsSearchRequirement.always),
  notificationSettingsFollows(SettingsSearchRequirement.always),
  notificationSettingsMentions(SettingsSearchRequirement.always),
  notificationSettingsReposts(SettingsSearchRequirement.always),
  notificationSettingsDirectMessages(SettingsSearchRequirement.directMessages),
  notificationSettingsNewPosts(SettingsSearchRequirement.newPosts),
  notificationSettingsCampaigns(SettingsSearchRequirement.always),
  notificationSettingsLiveActivity(SettingsSearchRequirement.postLiveActivity),
  notificationSettingsMarkAllAsRead(SettingsSearchRequirement.always),
  accountSettingsChangeEmail(SettingsSearchRequirement.credentials),
  accountSettingsChangePassword(SettingsSearchRequirement.credentials),
  nostrSettingsKeyManagement(SettingsSearchRequirement.authenticated),
  nostrSettingsNip05Address(SettingsSearchRequirement.authenticated),
  nostrSettingsMoveAccount(SettingsSearchRequirement.authenticated),
  nostrSettingsRemoveKeys(SettingsSearchRequirement.authenticated),
  nostrSettingsDeleteAccount(SettingsSearchRequirement.authenticated),
  settingsSupportCenter(SettingsSearchRequirement.always),
  supportReportBug(SettingsSearchRequirement.authenticated),
  supportRequestFeature(SettingsSearchRequirement.authenticated),
  settingsLegal(SettingsSearchRequirement.always),
  legalTermsOfService(SettingsSearchRequirement.always),
  legalPrivacyPolicy(SettingsSearchRequirement.always),
  legalSafetyStandards(SettingsSearchRequirement.always),
  legalDmca(SettingsSearchRequirement.always),
  legalOpenSourceLicenses(SettingsSearchRequirement.always),
  settingsStorageFreeUpSpace(SettingsSearchRequirement.always),
  settingsStorageVideoCacheTitle(SettingsSearchRequirement.always),
  settingsStorageAutoCacheTitle(SettingsSearchRequirement.always),
  settingsStorageFixProblemsTitle(SettingsSearchRequirement.always),
  settingsStorageScanButton(SettingsSearchRequirement.always),
  settingsStorageRepairButton(SettingsSearchRequirement.always),
  verifyTitle(SettingsSearchRequirement.authenticated),
  settingsShareDivine(SettingsSearchRequirement.always),
  safetySettingsAddCustomLabelerListTitle(SettingsSearchRequirement.always);

  const SettingsSearchItem(this.requirement);
  final SettingsSearchRequirement requirement;

  String title(AppLocalizations l10n) => switch (this) {
    verifyTitle => l10n.verifyTitle,
    settingsShareDivine => l10n.settingsShareDivine,
    safetySettingsAddCustomLabelerListTitle =>
      l10n.safetySettingsAddCustomLabelerListTitle,
    settingsStorageFreeUpSpace => l10n.settingsStorageFreeUpSpace,
    settingsStorageVideoCacheTitle => l10n.settingsStorageVideoCacheTitle,
    settingsStorageAutoCacheTitle => l10n.settingsStorageAutoCacheTitle,
    settingsStorageFixProblemsTitle => l10n.settingsStorageFixProblemsTitle,
    settingsStorageScanButton => l10n.settingsStorageScanButton,
    settingsStorageRepairButton => l10n.settingsStorageRepairButton,
    settingsAccountTitle => l10n.settingsAccountTitle,
    settingsWhatYouSeeTitle => l10n.settingsWhatYouSeeTitle,
    watchHistoryTitle => l10n.watchHistoryTitle,
    settingsCreateShareTitle => l10n.settingsCreateShareTitle,
    settingsNotifications => l10n.settingsNotifications,
    settingsPrivacySafetyTitle => l10n.settingsPrivacySafetyTitle,
    settingsAppPreferencesTitle => l10n.settingsAppPreferencesTitle,
    settingsConnectionsTitle => l10n.settingsConnectionsTitle,
    settingsHelpAboutTitle => l10n.settingsHelpAboutTitle,
    contentPreferencesContentLanguage => l10n.contentPreferencesContentLanguage,
    generalSettingsClosedCaptions => l10n.generalSettingsClosedCaptions,
    generalSettingsVideoShapeSquareOnly =>
      l10n.generalSettingsVideoShapeSquareOnly,
    generalSettingsShowTotalLoops => l10n.generalSettingsShowTotalLoops,
    generalSettingsShowVideoLoops => l10n.generalSettingsShowVideoLoops,
    generalSettingsShowPublishedDate => l10n.generalSettingsShowPublishedDate,
    contentPreferencesContentFilters => l10n.contentPreferencesContentFilters,
    generalSettingsHoldToRecord => l10n.generalSettingsHoldToRecord,
    settingsMirrorFrontCamera => l10n.settingsMirrorFrontCamera,
    contentPreferencesMusicMode => l10n.contentPreferencesMusicMode,
    contentPreferencesAudioSharing => l10n.contentPreferencesAudioSharing,
    remixSettingAllowTitle => l10n.remixSettingAllowTitle,
    settingsBackUpRecordings => l10n.settingsBackUpRecordings,
    contentPreferencesAccountLabels => l10n.contentPreferencesAccountLabels,
    settingsCrosspostingTitle => l10n.settingsCrosspostingTitle,
    settingsBlueskyPublishing => l10n.settingsBlueskyPublishing,
    settingsCreatorAnalytics => l10n.settingsCreatorAnalytics,
    settingsBadgesTitle => l10n.settingsBadgesTitle,
    monetizationSettingsTitle =>
      usesAppleAppStoreTipPolicy
          ? l10n.monetizationTipsSettingsTitle
          : l10n.monetizationSettingsTitle,
    settingsAppLanguage => l10n.settingsAppLanguage,
    appearanceSettingsTitle => l10n.appearanceSettingsTitle,
    appearanceSettingsSystem => l10n.appearanceSettingsSystem,
    appearanceSettingsLight => l10n.appearanceSettingsLight,
    appearanceSettingsDark => l10n.appearanceSettingsDark,
    appearanceSettingsTextSize => l10n.appearanceSettingsTextSize,
    settingsStorageTitle => l10n.settingsStorageTitle,
    settingsExperimentalFeatures => l10n.settingsExperimentalFeatures,
    settingsDeveloperOptions => l10n.settingsDeveloperOptions,
    settingsIntegratedApps => l10n.settingsIntegratedApps,
    settingsIntegrationPermissions => l10n.settingsIntegrationPermissions,
    settingsNostrSettings => l10n.settingsNostrSettings,
    nostrSettingsClientAttribution => l10n.nostrSettingsClientAttribution,
    nostrSettingsRelays => l10n.nostrSettingsRelays,
    nostrSettingsRelayDiagnostics => l10n.nostrSettingsRelayDiagnostics,
    nostrSettingsMediaServers => l10n.nostrSettingsMediaServers,
    nostrSettingsSignatureVerification =>
      l10n.nostrSettingsSignatureVerification,
    privacySettingsShareUsage => l10n.privacySettingsShareUsage,
    privacySettingsTypingIndicators => l10n.privacySettingsTypingIndicators,
    settingsContentSafetyTitle => l10n.settingsContentSafetyTitle,
    safetySettingsAgeConfirmation => l10n.safetySettingsAgeConfirmation,
    safetySettingsShowDivineHostedOnly =>
      l10n.safetySettingsShowDivineHostedOnly,
    safetySettingsShowVerifiedOnly => l10n.safetySettingsShowVerifiedOnly,
    safetySettingsPeopleIFollow => l10n.safetySettingsPeopleIFollow,
    safetySettingsBlurDmVideoPreviews => l10n.safetySettingsBlurDmVideoPreviews,
    safetySettingsBlockedUsers => l10n.safetySettingsBlockedUsers,
    notificationSettingsDelivery => l10n.notificationSettingsDelivery,
    notificationSettingsLikes => l10n.notificationSettingsLikes,
    notificationSettingsComments => l10n.notificationSettingsComments,
    notificationSettingsFollows => l10n.notificationSettingsFollows,
    notificationSettingsMentions => l10n.notificationSettingsMentions,
    notificationSettingsReposts => l10n.notificationSettingsReposts,
    notificationSettingsDirectMessages =>
      l10n.notificationSettingsDirectMessages,
    notificationSettingsNewPosts => l10n.notificationSettingsNewPosts,
    notificationSettingsCampaigns => l10n.notificationSettingsCampaigns,
    notificationSettingsLiveActivity =>
      l10n.notificationSettingsLiveActivityTitle,
    notificationSettingsMarkAllAsRead => l10n.notificationSettingsMarkAllAsRead,
    accountSettingsChangeEmail => l10n.accountSettingsChangeEmail,
    accountSettingsChangePassword => l10n.accountSettingsChangePassword,
    nostrSettingsKeyManagement => l10n.nostrSettingsKeyManagement,
    nostrSettingsNip05Address => l10n.nostrSettingsNip05Address,
    nostrSettingsMoveAccount => l10n.nostrSettingsMoveAccount,
    nostrSettingsRemoveKeys => l10n.nostrSettingsRemoveKeys,
    nostrSettingsDeleteAccount => l10n.nostrSettingsDeleteAccount,
    settingsSupportCenter => l10n.settingsSupportCenter,
    supportReportBug => l10n.supportReportBug,
    supportRequestFeature => l10n.supportRequestFeature,
    settingsLegal => l10n.settingsLegal,
    legalTermsOfService => l10n.legalTermsOfService,
    legalPrivacyPolicy => l10n.legalPrivacyPolicy,
    legalSafetyStandards => l10n.legalSafetyStandards,
    legalDmca => l10n.legalDmca,
    legalOpenSourceLicenses => l10n.legalOpenSourceLicenses,
  };

  String breadcrumb(AppLocalizations l10n) => switch (this) {
    verifyTitle => l10n.settingsAccountTitle,
    settingsShareDivine => l10n.settingsHelpAboutTitle,
    safetySettingsAddCustomLabelerListTitle =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    settingsStorageFreeUpSpace ||
    settingsStorageVideoCacheTitle ||
    settingsStorageFixProblemsTitle =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.settingsStorageTitle}',
    settingsStorageAutoCacheTitle =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.settingsStorageTitle} · '
          '${l10n.settingsStorageVideoCacheTitle}',
    settingsStorageScanButton || settingsStorageRepairButton =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.settingsStorageTitle} · '
          '${l10n.settingsStorageFixProblemsTitle}',
    settingsAccountTitle => l10n.settingsTitle,
    settingsWhatYouSeeTitle => l10n.settingsTitle,
    watchHistoryTitle => l10n.settingsTitle,
    settingsCreateShareTitle => l10n.settingsTitle,
    settingsNotifications => l10n.settingsTitle,
    settingsPrivacySafetyTitle => l10n.settingsTitle,
    settingsAppPreferencesTitle => l10n.settingsTitle,
    settingsConnectionsTitle => l10n.settingsTitle,
    settingsHelpAboutTitle => l10n.settingsTitle,
    contentPreferencesContentLanguage => l10n.settingsWhatYouSeeTitle,
    generalSettingsClosedCaptions => l10n.settingsWhatYouSeeTitle,
    generalSettingsVideoShapeSquareOnly => l10n.settingsWhatYouSeeTitle,
    generalSettingsShowTotalLoops => l10n.settingsWhatYouSeeTitle,
    generalSettingsShowVideoLoops => l10n.settingsWhatYouSeeTitle,
    generalSettingsShowPublishedDate => l10n.settingsWhatYouSeeTitle,
    contentPreferencesContentFilters => l10n.settingsWhatYouSeeTitle,
    generalSettingsHoldToRecord => l10n.settingsCreateShareTitle,
    settingsMirrorFrontCamera => l10n.settingsCreateShareTitle,
    contentPreferencesMusicMode => l10n.settingsCreateShareTitle,
    contentPreferencesAudioSharing => l10n.settingsCreateShareTitle,
    remixSettingAllowTitle => l10n.settingsCreateShareTitle,
    settingsBackUpRecordings => l10n.settingsCreateShareTitle,
    contentPreferencesAccountLabels => l10n.settingsCreateShareTitle,
    settingsCrosspostingTitle => l10n.settingsCreateShareTitle,
    settingsBlueskyPublishing => l10n.settingsCreateShareTitle,
    settingsCreatorAnalytics => l10n.settingsCreateShareTitle,
    settingsBadgesTitle => l10n.settingsCreateShareTitle,
    monetizationSettingsTitle => l10n.settingsCreateShareTitle,
    settingsAppLanguage => l10n.settingsAppPreferencesTitle,
    appearanceSettingsTitle => l10n.settingsAppPreferencesTitle,
    appearanceSettingsSystem =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.appearanceSettingsTitle}',
    appearanceSettingsLight =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.appearanceSettingsTitle}',
    appearanceSettingsDark =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.appearanceSettingsTitle}',
    appearanceSettingsTextSize =>
      '${l10n.settingsAppPreferencesTitle} · ${l10n.appearanceSettingsTitle}',
    settingsStorageTitle => l10n.settingsAppPreferencesTitle,
    settingsExperimentalFeatures => l10n.settingsAppPreferencesTitle,
    settingsDeveloperOptions => l10n.settingsAppPreferencesTitle,
    settingsIntegratedApps => l10n.settingsConnectionsTitle,
    settingsIntegrationPermissions => l10n.settingsConnectionsTitle,
    settingsNostrSettings => l10n.settingsConnectionsTitle,
    nostrSettingsClientAttribution => l10n.settingsConnectionsTitle,
    nostrSettingsRelays => l10n.settingsConnectionsTitle,
    nostrSettingsRelayDiagnostics => l10n.settingsConnectionsTitle,
    nostrSettingsMediaServers => l10n.settingsConnectionsTitle,
    nostrSettingsSignatureVerification => l10n.settingsConnectionsTitle,
    privacySettingsShareUsage => l10n.settingsPrivacySafetyTitle,
    privacySettingsTypingIndicators => l10n.settingsPrivacySafetyTitle,
    settingsContentSafetyTitle => l10n.settingsPrivacySafetyTitle,
    safetySettingsAgeConfirmation =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    safetySettingsShowDivineHostedOnly =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    safetySettingsShowVerifiedOnly =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    safetySettingsPeopleIFollow =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    safetySettingsBlurDmVideoPreviews =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    safetySettingsBlockedUsers =>
      '${l10n.settingsPrivacySafetyTitle} · ${l10n.settingsContentSafetyTitle}',
    notificationSettingsDelivery => l10n.settingsNotifications,
    notificationSettingsLikes => l10n.settingsNotifications,
    notificationSettingsComments => l10n.settingsNotifications,
    notificationSettingsFollows => l10n.settingsNotifications,
    notificationSettingsMentions => l10n.settingsNotifications,
    notificationSettingsReposts => l10n.settingsNotifications,
    notificationSettingsDirectMessages => l10n.settingsNotifications,
    notificationSettingsNewPosts => l10n.settingsNotifications,
    notificationSettingsCampaigns => l10n.settingsNotifications,
    notificationSettingsLiveActivity => l10n.settingsNotifications,
    notificationSettingsMarkAllAsRead => l10n.settingsNotifications,
    accountSettingsChangeEmail => l10n.settingsAccountTitle,
    accountSettingsChangePassword => l10n.settingsAccountTitle,
    nostrSettingsKeyManagement => l10n.settingsAccountTitle,
    nostrSettingsNip05Address => l10n.settingsAccountTitle,
    nostrSettingsMoveAccount => l10n.settingsAccountTitle,
    nostrSettingsRemoveKeys => l10n.settingsAccountTitle,
    nostrSettingsDeleteAccount => l10n.settingsAccountTitle,
    settingsSupportCenter => l10n.settingsHelpAboutTitle,
    supportReportBug => l10n.settingsHelpAboutTitle,
    supportRequestFeature => l10n.settingsHelpAboutTitle,
    settingsLegal => l10n.settingsHelpAboutTitle,
    legalTermsOfService => l10n.settingsHelpAboutTitle,
    legalPrivacyPolicy => l10n.settingsHelpAboutTitle,
    legalSafetyStandards => l10n.settingsHelpAboutTitle,
    legalDmca => l10n.settingsHelpAboutTitle,
    legalOpenSourceLicenses => l10n.settingsHelpAboutTitle,
  };

  String get location => switch (this) {
    verifyTitle => const VerifyRouteData().location,
    settingsShareDivine => HelpAboutSettingsRouteData(setting: name).location,
    safetySettingsAddCustomLabelerListTitle => SafetySettingsRouteData(
      setting: name,
    ).location,
    settingsStorageFreeUpSpace ||
    settingsStorageVideoCacheTitle ||
    settingsStorageFixProblemsTitle => StorageManagementRouteData(
      setting: name,
    ).location,
    settingsStorageAutoCacheTitle => StorageVideoCacheRouteData(
      setting: name,
    ).location,
    settingsStorageScanButton || settingsStorageRepairButton =>
      StorageFixProblemsRouteData(setting: name).location,
    settingsAccountTitle => const SettingsAccountRouteData().location,
    settingsWhatYouSeeTitle => const ViewingSettingsRouteData().location,
    watchHistoryTitle => const WatchHistoryRouteData().location,
    settingsCreateShareTitle => const CreatingSettingsRouteData().location,
    settingsNotifications => const NotificationSettingsRouteData().location,
    settingsPrivacySafetyTitle => const PrivacySettingsRouteData().location,
    settingsAppPreferencesTitle =>
      const AppPreferencesSettingsRouteData().location,
    settingsConnectionsTitle => const ConnectionsSettingsRouteData().location,
    settingsHelpAboutTitle => const HelpAboutSettingsRouteData().location,
    contentPreferencesContentLanguage => ViewingSettingsRouteData(
      setting: name,
    ).location,
    generalSettingsClosedCaptions => ViewingSettingsRouteData(
      setting: name,
    ).location,
    generalSettingsVideoShapeSquareOnly => ViewingSettingsRouteData(
      setting: name,
    ).location,
    generalSettingsShowTotalLoops => ViewingSettingsRouteData(
      setting: name,
    ).location,
    generalSettingsShowVideoLoops => ViewingSettingsRouteData(
      setting: name,
    ).location,
    generalSettingsShowPublishedDate => ViewingSettingsRouteData(
      setting: name,
    ).location,
    contentPreferencesContentFilters =>
      const ContentFiltersRouteData().location,
    generalSettingsHoldToRecord => CreatingSettingsRouteData(
      setting: name,
    ).location,
    settingsMirrorFrontCamera => CreatingSettingsRouteData(
      setting: name,
    ).location,
    contentPreferencesMusicMode => CreatingSettingsRouteData(
      setting: name,
    ).location,
    contentPreferencesAudioSharing => CreatingSettingsRouteData(
      setting: name,
    ).location,
    remixSettingAllowTitle => CreatingSettingsRouteData(setting: name).location,
    settingsBackUpRecordings => CreatingSettingsRouteData(
      setting: name,
    ).location,
    contentPreferencesAccountLabels => CreatingSettingsRouteData(
      setting: name,
    ).location,
    settingsCrosspostingTitle => const CrosspostingSettingsRouteData().location,
    settingsBlueskyPublishing => const BlueskySettingsRouteData().location,
    settingsCreatorAnalytics => const CreatorAnalyticsRouteData().location,
    settingsBadgesTitle => const BadgesRouteData().location,
    monetizationSettingsTitle =>
      const MonetizationLinksSettingsRouteData().location,
    settingsAppLanguage => const AppLanguageRouteData().location,
    appearanceSettingsTitle => const AppearanceSettingsRouteData().location,
    appearanceSettingsSystem => AppearanceSettingsRouteData(
      setting: name,
    ).location,
    appearanceSettingsLight => AppearanceSettingsRouteData(
      setting: name,
    ).location,
    appearanceSettingsDark => AppearanceSettingsRouteData(
      setting: name,
    ).location,
    appearanceSettingsTextSize => AppearanceSettingsRouteData(
      setting: name,
    ).location,
    settingsStorageTitle => const StorageManagementRouteData().location,
    settingsExperimentalFeatures => const FeatureFlagRouteData().location,
    settingsDeveloperOptions => const DeveloperOptionsRouteData().location,
    settingsIntegratedApps => const AppsDirectoryRouteData().location,
    settingsIntegrationPermissions => const AppsPermissionsRouteData().location,
    settingsNostrSettings => const NostrNetworkSettingsRouteData().location,
    nostrSettingsClientAttribution => NostrNetworkSettingsRouteData(
      setting: name,
    ).location,
    nostrSettingsRelays => const RelaySettingsRouteData().location,
    nostrSettingsRelayDiagnostics => const RelayDiagnosticRouteData().location,
    nostrSettingsMediaServers => const BlossomSettingsRouteData().location,
    nostrSettingsSignatureVerification =>
      const SignatureVerificationPolicyRouteData().location,
    privacySettingsShareUsage => PrivacySettingsRouteData(
      setting: name,
    ).location,
    privacySettingsTypingIndicators => PrivacySettingsRouteData(
      setting: name,
    ).location,
    settingsContentSafetyTitle => const SafetySettingsRouteData().location,
    safetySettingsAgeConfirmation => SafetySettingsRouteData(
      setting: name,
    ).location,
    safetySettingsShowDivineHostedOnly => SafetySettingsRouteData(
      setting: name,
    ).location,
    safetySettingsShowVerifiedOnly => SafetySettingsRouteData(
      setting: name,
    ).location,
    safetySettingsPeopleIFollow => SafetySettingsRouteData(
      setting: name,
    ).location,
    safetySettingsBlurDmVideoPreviews => SafetySettingsRouteData(
      setting: name,
    ).location,
    safetySettingsBlockedUsers => SafetySettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsDelivery => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsLikes => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsComments => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsFollows => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsMentions => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsReposts => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsDirectMessages => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsNewPosts => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsCampaigns => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsLiveActivity => NotificationSettingsRouteData(
      setting: name,
    ).location,
    notificationSettingsMarkAllAsRead => NotificationSettingsRouteData(
      setting: name,
    ).location,
    accountSettingsChangeEmail => const ChangeEmailRouteData().location,
    accountSettingsChangePassword => const ChangePasswordRouteData().location,
    nostrSettingsKeyManagement => const KeyManagementRouteData().location,
    nostrSettingsNip05Address => const Nip05SettingsRouteData().location,
    nostrSettingsMoveAccount => SettingsAccountRouteData(
      setting: name,
    ).location,
    nostrSettingsRemoveKeys => SettingsAccountRouteData(setting: name).location,
    nostrSettingsDeleteAccount => SettingsAccountRouteData(
      setting: name,
    ).location,
    settingsSupportCenter => const SupportCenterRouteData().location,
    supportReportBug => const BugReportRouteData().location,
    supportRequestFeature => const FeatureRequestRouteData().location,
    settingsLegal => const LegalRouteData().location,
    legalTermsOfService => LegalRouteData(setting: name).location,
    legalPrivacyPolicy => LegalRouteData(setting: name).location,
    legalSafetyStandards => LegalRouteData(setting: name).location,
    legalDmca => LegalRouteData(setting: name).location,
    legalOpenSourceLicenses => LegalRouteData(setting: name).location,
  };

  SettingsSearchEntry entry(AppLocalizations l10n) => SettingsSearchEntry(
    id: name,
    title: title(l10n),
    breadcrumb: breadcrumb(l10n),
    keywords: switch (this) {
      settingsStorageFreeUpSpace => l10n.settingsStorageCacheLegend,
      settingsStorageVideoCacheTitle ||
      settingsStorageAutoCacheTitle => l10n.settingsStorageMaxVideoCacheLabel,
      appearanceSettingsTitle =>
        '${l10n.settingsSearchAppearanceKeywords} ${l10n.appearanceSettingsSystem} ${l10n.appearanceSettingsLight} ${l10n.appearanceSettingsDark}',
      appearanceSettingsTextSize => l10n.settingsSearchTextSizeKeywords,
      remixSettingAllowTitle => l10n.remixSettingAllowSubtitle,
      notificationSettingsDelivery =>
        '${l10n.notificationSettingsDeliveryInstant} ${l10n.notificationSettingsDeliverySummarized}',
      contentPreferencesAudioSharing =>
        l10n.contentPreferencesAudioSharingSubtitle,
      _ => '',
    },
  );
}
