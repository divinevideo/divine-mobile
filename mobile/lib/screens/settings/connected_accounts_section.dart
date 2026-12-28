// ABOUTME: Shared connected account choices for Account and legacy General Settings.
// ABOUTME: Keep free sharing, public profile verification and Divine sign-in independent.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/router/routes/profile_routes.dart';
import 'package:openvine/screens/settings/crossposting_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/utils/external_link_launcher.dart';

/// Shows account actions that are available for the current sign-in method.
class ConnectedAccountsSection extends ConsumerWidget {
  const ConnectedAccountsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showCrossposting =
        ref.watch(crosspostingAvailabilityProvider) !=
        CrosspostingAvailability.unavailable;
    final showAccountCredentials =
        ref.watch(authServiceProvider).authenticationSource ==
        AuthenticationSource.divineOAuth;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DivineSectionHeader(context.l10n.connectedAccountsTitle),
        if (showCrossposting)
          DivineListItem(
            title: SettingsSearchItem.settingsCrosspostingTitle.title(
              context.l10n,
            ),
            subtitle: context.l10n.connectedShareDetail,
            leading: DivineIcon(
              icon: DivineIconName.shareNetwork,
              color: context.vineColors.onSurfaceVariant,
            ),
            trailing: DivineIcon(
              icon: DivineIconName.caretRight,
              color: context.vineColors.accentBrand,
            ),
            onTap: () => context.push(CrosspostingSettingsScreen.path),
          ),
        DivineListItem(
          title: SettingsSearchItem.verifyTitle.title(context.l10n),
          subtitle: context.l10n.connectedVerifyDetail,
          leading: DivineIcon(
            icon: DivineIconName.sealCheck,
            color: context.vineColors.onSurfaceVariant,
          ),
          trailing: DivineIcon(
            icon: DivineIconName.caretRight,
            color: context.vineColors.accentBrand,
          ),
          onTap: () => const VerifyRouteData().push<void>(context),
        ),
        if (showAccountCredentials)
          DivineListItem(
            title: context.l10n.connectedLoginTitle,
            subtitle: context.l10n.connectedLoginDetail,
            leading: DivineIcon(
              icon: DivineIconName.lockSimple,
              color: context.vineColors.onSurfaceVariant,
            ),
            trailing: DivineIcon(
              icon: DivineIconName.caretRight,
              color: context.vineColors.accentBrand,
            ),
            onTap: () => openExternalLink(
              context,
              'https://login.divine.video/settings/security',
            ),
          ),
      ],
    );
  }
}
