// ABOUTME: General app behavior and integration settings screen.
// ABOUTME: Groups viewing, creation, app language, and integration controls.

import 'dart:ui';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/providers/subtitle_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/settings/account/change_email_screen.dart';
import 'package:openvine/screens/settings/account/change_password_screen.dart';
import 'package:openvine/screens/settings/app_language_screen.dart';
import 'package:openvine/screens/settings/appearance_settings_screen.dart';
import 'package:openvine/screens/settings/bluesky_settings_screen.dart';
import 'package:openvine/screens/settings/crossposting_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/storage/storage_management_page.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/locale_preference_service.dart';

class GeneralSettingsScreen extends ConsumerWidget {
  static const routeName = 'general-settings';
  static const String path = RoutePaths.generalSettings;

  const GeneralSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showBluesky = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.blueskyPublishing),
    );
    final showCrossposting =
        ref.watch(crosspostingAvailabilityProvider) !=
        CrosspostingAvailability.unavailable;
    // Only a Divine-login account has an email and password to change; every
    // other identity signs with a key and has no credentials on file.
    final showAccountCredentials =
        ref.watch(authServiceProvider).authenticationSource ==
        AuthenticationSource.divineOAuth;

    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsGeneralTitle,
        showBackButton: true,
        onBackPressed: context.pop,
      ),
      backgroundColor: context.vineColors.background,
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            children: [
              if (showBluesky || showCrossposting)
                DivineSectionHeader(
                  context.l10n.generalSettingsSectionIntegrations,
                ),
              if (showBluesky)
                ListTile(
                  leading: Icon(
                    Icons.cloud_upload,
                    color: context.vineColors.accentPositive,
                  ),
                  title: Text(
                    SettingsSearchItem.settingsBlueskyPublishing.title(
                      context.l10n,
                    ),
                    style: _titleStyleOf(context),
                  ),
                  subtitle: Text(
                    context.l10n.settingsBlueskyPublishingSubtitle,
                    style: _subtitleStyleOf(context),
                  ),
                  trailing: DivineIcon(
                    icon: DivineIconName.caretRight,
                    color: context.vineColors.mutedText,
                  ),
                  onTap: () => context.push(BlueskySettingsScreen.path),
                ),
              if (showCrossposting)
                ListTile(
                  leading: DivineIcon(
                    icon: DivineIconName.shareNetwork,
                    color: context.vineColors.accentPositive,
                  ),
                  title: Text(
                    SettingsSearchItem.settingsCrosspostingTitle.title(
                      context.l10n,
                    ),
                    style: _titleStyleOf(context),
                  ),
                  subtitle: Text(
                    context.l10n.settingsCrosspostingSubtitle,
                    style: _subtitleStyleOf(context),
                  ),
                  trailing: DivineIcon(
                    icon: DivineIconName.caretRight,
                    color: context.vineColors.mutedText,
                  ),
                  onTap: () => context.push(CrosspostingSettingsScreen.path),
                ),
              DivineSectionHeader(context.l10n.generalSettingsSectionViewing),
              const ClosedCaptionsSetting(),
              const SquareVideosSetting(),
              const StatsVisibilitySettings(),
              DivineSectionHeader(context.l10n.generalSettingsSectionCreating),
              const AudioSharingSetting(),
              const HoldToRecordSetting(),
              DivineSectionHeader(context.l10n.generalSettingsSectionApp),
              const AppLanguageSetting(),
              ListTile(
                leading: DivineIcon(
                  icon: DivineIconName.sun,
                  color: context.vineColors.accentPositive,
                ),
                title: Text(
                  SettingsSearchItem.appearanceSettingsTitle.title(
                    context.l10n,
                  ),
                  style: _titleStyleOf(context),
                ),
                subtitle: Text(
                  context.l10n.appearanceSettingsSubtitle,
                  style: _subtitleStyleOf(context),
                ),
                trailing: DivineIcon(
                  icon: DivineIconName.caretRight,
                  color: context.vineColors.mutedText,
                ),
                onTap: () => context.push(AppearanceSettingsScreen.path),
              ),
              ListTile(
                leading: DivineIcon(
                  icon: DivineIconName.stackSimple,
                  color: context.vineColors.accentPositive,
                ),
                title: Text(
                  SettingsSearchItem.settingsStorageTitle.title(context.l10n),
                  style: _titleStyleOf(context),
                ),
                trailing: DivineIcon(
                  icon: DivineIconName.caretRight,
                  color: context.vineColors.mutedText,
                ),
                onTap: () => context.push(StorageManagementPage.path),
              ),
              DivineSectionHeader(context.l10n.generalSettingsSectionIdentity),
              if (showAccountCredentials) ...[
                ListTile(
                  leading: DivineIcon(
                    icon: DivineIconName.envelope,
                    color: context.vineColors.accentPositive,
                  ),
                  title: Text(
                    SettingsSearchItem.accountSettingsChangeEmail.title(
                      context.l10n,
                    ),
                    style: _titleStyleOf(context),
                  ),
                  subtitle: Text(
                    context.l10n.accountSettingsChangeEmailSubtitle,
                    style: _subtitleStyleOf(context),
                  ),
                  trailing: DivineIcon(
                    icon: DivineIconName.caretRight,
                    color: context.vineColors.mutedText,
                  ),
                  onTap: () => context.push(ChangeEmailScreen.path),
                ),
                ListTile(
                  leading: DivineIcon(
                    icon: DivineIconName.lockSimple,
                    color: context.vineColors.accentPositive,
                  ),
                  title: Text(
                    SettingsSearchItem.accountSettingsChangePassword.title(
                      context.l10n,
                    ),
                    style: _titleStyleOf(context),
                  ),
                  subtitle: Text(
                    context.l10n.accountSettingsChangePasswordSubtitle,
                    style: _subtitleStyleOf(context),
                  ),
                  trailing: DivineIcon(
                    icon: DivineIconName.caretRight,
                    color: context.vineColors.mutedText,
                  ),
                  onTap: () => context.push(ChangePasswordScreen.path),
                ),
              ],
              ListTile(
                leading: DivineIcon(
                  icon: DivineIconName.sealCheck,
                  color: context.vineColors.accentPositive,
                ),
                title: Text(
                  SettingsSearchItem.verifyTitle.title(context.l10n),
                  style: _titleStyleOf(context),
                ),
                subtitle: Text(
                  context.l10n.verifyIntro,
                  style: _subtitleStyleOf(context),
                ),
                trailing: DivineIcon(
                  icon: DivineIconName.caretRight,
                  color: context.vineColors.mutedText,
                ),
                onTap: () => const VerifyRouteData().push<void>(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

TextStyle _titleStyleOf(BuildContext context) =>
    VineTheme.titleMediumFont(color: context.vineColors.primaryText);

TextStyle _subtitleStyleOf(BuildContext context) =>
    VineTheme.bodyMediumFont(color: context.vineColors.mutedText);

class ClosedCaptionsSetting extends ConsumerWidget {
  const ClosedCaptionsSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(subtitleVisibilityProvider);
    return SettingsSearchTarget(
      id: SettingsSearchItem.generalSettingsClosedCaptions.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.closedCaptioning,
        title: SettingsSearchItem.generalSettingsClosedCaptions.title(
          context.l10n,
        ),
        subtitle: context.l10n.generalSettingsClosedCaptionsSubtitle,
        value: enabled,
        onChanged: (_) =>
            ref.read(subtitleVisibilityProvider.notifier).toggle(),
      ),
    );
  }
}

class SquareVideosSetting extends ConsumerWidget {
  const SquareVideosSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(feedAspectRatioPreferenceServiceProvider);

    // The service is a long-lived ChangeNotifier behind a plain Provider, so
    // the notifier — not the provider — is what reports a preference flip.
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => SettingsSearchTarget(
        id: SettingsSearchItem.generalSettingsVideoShapeSquareOnly.name,
        child: DivineSwitchTile(
          leadingIcon: DivineIconName.cropSquare,
          title: SettingsSearchItem.generalSettingsVideoShapeSquareOnly.title(
            context.l10n,
          ),
          subtitle: context.l10n.generalSettingsVideoShapeSquareOnlySubtitle,
          value: service.preference == FeedAspectRatioPreference.squareOnly,
          onChanged: (value) async {
            await service.setPreference(
              value
                  ? FeedAspectRatioPreference.squareOnly
                  : FeedAspectRatioPreference.squareAndPortrait,
            );
          },
        ),
      ),
    );
  }
}

/// Viewer-scoped toggles for which engagement stats render across the app.
///
/// Three independent switches; any subset may be on, including none. The
/// choice applies everywhere the figures appear, including the viewer's own
/// profile and videos.
class StatsVisibilitySettings extends ConsumerWidget {
  const StatsVisibilitySettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(statsVisibilityPreferencesProvider);

    return ListenableBuilder(
      listenable: service,
      builder: (context, _) => Column(
        children: [
          SettingsSearchTarget(
            id: SettingsSearchItem.generalSettingsShowTotalLoops.name,
            child: DivineSwitchTile(
              leadingIcon: DivineIconName.trendUp,
              title: SettingsSearchItem.generalSettingsShowTotalLoops.title(
                context.l10n,
              ),
              subtitle: context.l10n.generalSettingsShowTotalLoopsSubtitle,
              value: service.showTotalLoops,
              onChanged: service.setShowTotalLoops,
            ),
          ),
          SettingsSearchTarget(
            id: SettingsSearchItem.generalSettingsShowVideoLoops.name,
            child: DivineSwitchTile(
              leadingIcon: DivineIconName.repeat,
              title: SettingsSearchItem.generalSettingsShowVideoLoops.title(
                context.l10n,
              ),
              subtitle: context.l10n.generalSettingsShowVideoLoopsSubtitle,
              value: service.showVideoLoops,
              onChanged: service.setShowVideoLoops,
            ),
          ),
          SettingsSearchTarget(
            id: SettingsSearchItem.generalSettingsShowPublishedDate.name,
            child: DivineSwitchTile(
              leadingIcon: DivineIconName.timer,
              title: SettingsSearchItem.generalSettingsShowPublishedDate.title(
                context.l10n,
              ),
              subtitle: context.l10n.generalSettingsShowPublishedDateSubtitle,
              value: service.showPublishedDate,
              onChanged: service.setShowPublishedDate,
            ),
          ),
        ],
      ),
    );
  }
}

class AudioSharingSetting extends ConsumerStatefulWidget {
  const AudioSharingSetting({super.key});

  @override
  ConsumerState<AudioSharingSetting> createState() =>
      _AudioSharingSettingState();
}

class _AudioSharingSettingState extends ConsumerState<AudioSharingSetting> {
  @override
  Widget build(BuildContext context) {
    final audioSharingService = ref.watch(
      audioSharingPreferenceServiceProvider,
    );
    final isEnabled = audioSharingService.isAudioSharingEnabled;

    return SettingsSearchTarget(
      id: SettingsSearchItem.contentPreferencesAudioSharing.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.musicNote,
        title: SettingsSearchItem.contentPreferencesAudioSharing.title(
          context.l10n,
        ),
        subtitle: context.l10n.contentPreferencesAudioSharingSubtitle,
        value: isEnabled,
        onChanged: (value) async {
          await audioSharingService.setAudioSharingEnabled(value);
          setState(() {});
        },
      ),
    );
  }
}

class HoldToRecordSetting extends ConsumerWidget {
  const HoldToRecordSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(holdToRecordPreferenceServiceProvider);
    final isEnabled = service.isHoldToRecordEnabled;

    return SettingsSearchTarget(
      id: SettingsSearchItem.generalSettingsHoldToRecord.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.cameraRetro,
        title: SettingsSearchItem.generalSettingsHoldToRecord.title(
          context.l10n,
        ),
        subtitle: context.l10n.generalSettingsHoldToRecordSubtitle,
        value: isEnabled,
        onChanged: (value) async {
          await service.setHoldToRecordEnabled(value);
          ref.invalidate(holdToRecordPreferenceServiceProvider);
        },
      ),
    );
  }
}

class AppLanguageSetting extends StatelessWidget {
  const AppLanguageSetting({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocaleCubit, LocaleState>(
      builder: (context, state) {
        final locale = state.locale;
        final subtitle = locale == null
            ? context.l10n.settingsAppLanguageDeviceDefault(
                LocalePreferenceService.nativeNameFor(
                  PlatformDispatcher.instance.locale.languageCode,
                ),
              )
            : LocalePreferenceService.nativeNameFor(locale.languageCode);

        return ListTile(
          leading: DivineIcon(
            icon: DivineIconName.globe,
            color: context.vineColors.accentPositive,
          ),
          title: Text(
            SettingsSearchItem.settingsAppLanguage.title(context.l10n),
            style: _titleStyleOf(context),
          ),
          subtitle: Text(subtitle, style: _subtitleStyleOf(context)),
          trailing: DivineIcon(
            icon: DivineIconName.caretRight,
            color: context.vineColors.mutedText,
          ),
          onTap: () => context.push(AppLanguageScreen.path),
        );
      },
    );
  }
}
