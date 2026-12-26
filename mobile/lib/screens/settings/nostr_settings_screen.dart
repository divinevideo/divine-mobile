// ABOUTME: Nostr settings hub screen for relays, media servers, keys, and account
// ABOUTME: Organizes network and account settings with danger zone actions

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_client/nostr_client.dart' show Nip89ClientTag;
import 'package:nostr_key_manager/nostr_key_manager.dart'
    show SecureKeyStorageException;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/blossom_settings_screen.dart';
import 'package:openvine/screens/key_management_screen.dart';
import 'package:openvine/screens/relay_diagnostic_screen.dart';
import 'package:openvine/screens/relay_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/screens/settings/signature_verification_policy_screen.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:openvine/widgets/delete_account_action.dart';
import 'package:openvine/widgets/delete_account_dialog.dart';
import 'package:openvine/widgets/modal_progress_overlay.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:unified_logger/unified_logger.dart';

class NostrSettingsScreen extends ConsumerWidget {
  static const routeName = 'nostr-settings';
  static const String path = RoutePaths.nostrSettings;

  /// The route name of the Connections destination, which opens
  /// [networkOnly].
  static const networkRouteName = 'settings-nostr-network';

  const NostrSettingsScreen({this.networkOnly = false, super.key});

  /// Hide account controls when reached through the Connections destination.
  final bool networkOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showAdvancedRelaySettings = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.advancedRelaySettings),
    );
    final isAuthenticated =
        ref.watch(currentAuthStateProvider) == AuthState.authenticated;
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsNostrSettings,
        showBackButton: true,
        onBackPressed: networkOnly
            ? () => context.safePop(fallback: RoutePaths.settingsConnections)
            : () => context.safePop(fallback: RoutePaths.settings),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SettingsSearchList(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(
                    context.l10n.nostrSettingsIntro,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.mutedText,
                    ),
                  ),
                ),

                // Network section
                DivineSectionHeader(context.l10n.nostrSettingsSectionNetwork),
                if (showAdvancedRelaySettings) ...[
                  DivineListTile(
                    leading: Icon(
                      Icons.hub,
                      size: DivineIcon.scaleSize(context, 24),
                      color: context.vineColors.onSurfaceVariant,
                    ),
                    title: SettingsSearchItem.nostrSettingsRelays.title(
                      context.l10n,
                    ),
                    subtitle: context.l10n.nostrSettingsRelaysSubtitle,
                    onTap: () => context.push(RelaySettingsScreen.path),
                  ),
                  DivineListTile(
                    leading: Icon(
                      Icons.troubleshoot,
                      size: DivineIcon.scaleSize(context, 24),
                      color: context.vineColors.onSurfaceVariant,
                    ),
                    title: SettingsSearchItem.nostrSettingsRelayDiagnostics
                        .title(
                          context.l10n,
                        ),
                    subtitle:
                        context.l10n.nostrSettingsRelayDiagnosticsSubtitle,
                    onTap: () => context.push(RelayDiagnosticScreen.path),
                  ),
                ],
                DivineListTile(
                  leading: Icon(
                    Icons.cloud_upload,
                    size: DivineIcon.scaleSize(context, 24),
                    color: context.vineColors.onSurfaceVariant,
                  ),
                  title: SettingsSearchItem.nostrSettingsMediaServers.title(
                    context.l10n,
                  ),
                  subtitle: context.l10n.nostrSettingsMediaServersSubtitle,
                  onTap: () => context.push(BlossomSettingsScreen.path),
                ),
                const _SignatureVerificationTile(),
                // Attribution tags the signed-in account's events.
                if (isAuthenticated) const _ClientAttributionToggle(),
                if (!networkOnly) const NostrAccountSettingsSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Account ownership actions shared by the Settings account destination.
class NostrAccountSettingsSection extends ConsumerWidget {
  const NostrAccountSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(currentAuthStateProvider) != AuthState.authenticated) {
      return const SizedBox.shrink();
    }
    return Column(
      children: [
        DivineSectionHeader(context.l10n.nostrSettingsSectionAccount),
        DivineListTile(
          icon: DivineIconName.key,
          title: SettingsSearchItem.nostrSettingsKeyManagement.title(
            context.l10n,
          ),
          subtitle: context.l10n.nostrSettingsKeyManagementSubtitle,
          semanticIdentifier: SemanticIds.settingsKeyManagementRow,
          onTap: () => context.push(KeyManagementScreen.path),
        ),
        DivineListTile(
          icon: DivineIconName.globe,
          title: SettingsSearchItem.nostrSettingsNip05Address.title(
            context.l10n,
          ),
          subtitle: context.l10n.nostrSettingsNip05AddressSubtitle,
          onTap: () => const Nip05SettingsRouteData().push<void>(context),
        ),
        SettingsSearchTarget(
          id: SettingsSearchItem.nostrSettingsMoveAccount.name,
          child: DivineListTile(
            icon: DivineIconName.downloadSimple,
            title: SettingsSearchItem.nostrSettingsMoveAccount.title(
              context.l10n,
            ),
            subtitle: context.l10n.nostrSettingsMoveAccountSubtitle,
            semanticIdentifier: SemanticIds.settingsMoveAccountRow,
            onTap: () =>
                openExternalLink(context, AppConstants.accountPortabilityUrl),
          ),
        ),
        _RemoveKeysTile(ref: ref),
        DivineSectionHeader(context.l10n.nostrSettingsSectionDangerZone),
        SettingsSearchTarget(
          id: SettingsSearchItem.nostrSettingsDeleteAccount.name,
          child: DivineListTile(
            icon: DivineIconName.trash,
            title: SettingsSearchItem.nostrSettingsDeleteAccount.title(
              context.l10n,
            ),
            subtitle: context.l10n.nostrSettingsDeleteAccountSubtitle,
            iconColor: VineTheme.error,
            titleColor: VineTheme.error,
            trailingColor: VineTheme.error,
            onTap: () => startAccountDeletionFlow(
              context: context,
              ref: ref,
              screenName: 'SettingsScreen',
            ),
          ),
        ),
      ],
    );
  }
}

class _RemoveKeysTile extends StatelessWidget {
  const _RemoveKeysTile({required this.ref});

  final WidgetRef ref;

  @override
  Widget build(BuildContext context) {
    return SettingsSearchTarget(
      id: SettingsSearchItem.nostrSettingsRemoveKeys.name,
      child: DivineListTile(
        leading: Icon(
          Icons.key_off,
          size: DivineIcon.scaleSize(context, 24),
          color: VineTheme.warning,
        ),
        title: SettingsSearchItem.nostrSettingsRemoveKeys.title(context.l10n),
        subtitle: context.l10n.nostrSettingsRemoveKeysSubtitle,
        semanticIdentifier: SemanticIds.settingsRemoveKeysRow,
        onTap: () => _handleRemoveLocalAccount(context, ref),
        trailingColor: VineTheme.warning,
        titleColor: VineTheme.warning,
      ),
    );
  }

  Future<void> _handleRemoveLocalAccount(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final authService = ref.read(authServiceProvider);
    final couldNotRemoveKeysMessage =
        context.l10n.nostrSettingsCouldNotRemoveKeys;

    final confirmed = await showRemoveKeysWarningSheet(context);
    if (!confirmed || !context.mounted) return;

    // Resolved before the await: the spinner is an overlay entry, not a
    // route, so a back press during sign-out pops this screen instead of
    // the spinner. The app-level messenger outlives that pop; a
    // post-await `ScaffoldMessenger.of(context)` would not, and the user
    // would be left with no word on a key deletion that failed.
    final messenger = ScaffoldMessenger.of(context);
    final progressOverlay = ModalProgressOverlay.show(context);

    try {
      await authService.signOut(
        deleteKeys: true,
        abortOnKeyDeletionFailure: true,
      );
      progressOverlay.dismiss();
      if (!context.mounted) return;
      const WelcomeRouteData().go(context);
    } on SecureKeyStorageException {
      progressOverlay.dismiss();
      // Platform key deletion failed — user stays signed in and can
      // retry without having to log back in.
      if (!messenger.mounted) return;
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(
          couldNotRemoveKeysMessage,
          error: true,
        ),
      );
    } catch (e) {
      Log.error(
        'Local account removal failed: $e',
        name: 'NostrSettingsScreen',
        category: LogCategory.ui,
      );
      progressOverlay.dismiss();
      if (!messenger.mounted) return;
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(
          couldNotRemoveKeysMessage,
          error: true,
        ),
      );
    }
  }
}

class _ClientAttributionToggle extends ConsumerWidget {
  const _ClientAttributionToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabledAsync = ref.watch(nip89ClientTagEnabledProvider);
    final enabled = enabledAsync.value ?? true;

    return SettingsSearchTarget(
      id: SettingsSearchItem.nostrSettingsClientAttribution.name,
      child: DivineSwitchTile(
        leadingIcon: DivineIconName.globe,
        title: SettingsSearchItem.nostrSettingsClientAttribution.title(
          context.l10n,
        ),
        subtitle: context.l10n.nostrSettingsClientAttributionSubtitle,
        value: enabled,
        onChanged: enabledAsync.isLoading
            ? null
            : (value) async {
                await Nip89ClientTag.setEnabled(enabled: value);
                ref.invalidate(nip89ClientTagEnabledProvider);
              },
      ),
    );
  }
}

class _SignatureVerificationTile extends ConsumerWidget {
  const _SignatureVerificationTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final policy = ref.watch(nostrSignatureVerificationPolicyProvider);

    return DivineListTile(
      icon: DivineIconName.shieldCheck,
      title: SettingsSearchItem.nostrSettingsSignatureVerification.title(
        context.l10n,
      ),
      subtitle: signatureVerificationPolicySubtitle(context, policy),
      onTap: () =>
          const SignatureVerificationPolicyRouteData().push<void>(context),
    );
  }
}
