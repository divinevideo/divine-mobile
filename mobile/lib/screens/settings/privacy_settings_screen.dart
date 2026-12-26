// ABOUTME: Privacy and safety entry with the analytics consent and typing
// ABOUTME: indicators controls, and a link to the existing safety controls.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/analytics_consent/analytics_consent_cubit.dart';
import 'package:openvine/blocs/analytics_consent/analytics_consent_state.dart';
import 'package:openvine/blocs/dm_typing_preference/dm_typing_preference_cubit.dart';
import 'package:openvine/blocs/dm_typing_preference/dm_typing_preference_state.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/screens/settings/search/settings_search_target.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:unified_logger/unified_logger.dart';

/// Settings → Privacy & safety.
///
/// Until #7982 the analytics consent preference had no affordance at all — it
/// could only be changed by calling `AnalyticsService.setAnalyticsEnabled`
/// from code. The switch governs every non-essential usage analytics path:
/// the first-party queue, the durable Kind 22236 view outbox, Firebase
/// Analytics, and Firebase Performance (#11398). Crash reporting stays on as
/// an operational need, and the switch's copy says so. What the shipped
/// default should be is still decided in #7978.
class PrivacySettingsScreen extends StatelessWidget {
  static const routeName = 'privacy-settings';
  static const String path = RoutePaths.privacySettings;

  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsPrivacySafetyTitle,
        showBackButton: true,
        // Reachable by deep link, where the stack has nothing to pop.
        onBackPressed: () => context.safePop(fallback: RoutePaths.settings),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SettingsSearchList(
              children: [
                DivineSectionHeader(
                  context.l10n.privacySettingsAnalyticsSection,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    context.l10n.settingsPrivacySubtitle,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.mutedText,
                    ),
                  ),
                ),
                const _AnalyticsConsentToggle(),
                DivineListTile(
                  icon: DivineIconName.shieldCheck,
                  title: SettingsSearchItem.settingsContentSafetyTitle.title(
                    context.l10n,
                  ),
                  onTap: () => context.push(SafetySettingsScreen.path),
                ),
                const _MessagesSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnalyticsConsentToggle extends ConsumerWidget {
  const _AnalyticsConsentToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `analyticsServiceProvider` rebuilds on an auth flip, so the Cubit is
    // re-keyed on the service identity rather than capturing the first one.
    final service = ref.watch(analyticsServiceProvider);
    return BlocProvider(
      key: ValueKey(service),
      create: (_) {
        final cubit = AnalyticsConsentCubit(service: service);
        runDetached(
          cubit.load(),
          'load analytics consent',
          logName: 'PrivacySettingsScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const _AnalyticsConsentTile(),
    );
  }
}

class _AnalyticsConsentTile extends StatelessWidget {
  const _AnalyticsConsentTile();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AnalyticsConsentCubit>().state;
    final isReady = state.status == AnalyticsConsentStatus.ready;
    final isSaving = state.saveStatus == AnalyticsConsentSaveStatus.saving;
    return BlocListener<AnalyticsConsentCubit, AnalyticsConsentState>(
      listenWhen: (previous, current) =>
          previous.saveStatus != current.saveStatus &&
          current.saveStatus == AnalyticsConsentSaveStatus.failure,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(context.l10n.privacySettingsSaveFailed)),
          );
      },
      child: SettingsSearchTarget(
        id: SettingsSearchItem.privacySettingsShareUsage.name,
        child: DivineSwitchTile(
          leadingIcon: DivineIconName.trendUp,
          title: SettingsSearchItem.privacySettingsShareUsage.title(
            context.l10n,
          ),
          subtitle: context.l10n.privacySettingsShareUsageSubtitle,
          value: state.isEnabled,
          // Disabled until the stored answer is known: a consent control must not
          // accept a flip away from a value the user has not been shown. Also
          // while a write is in flight, so a second flip cannot land on top of an
          // answer that has not come back yet.
          onChanged: isReady && !isSaving
              ? (value) =>
                    context.read<AnalyticsConsentCubit>().setEnabled(value)
              : null,
        ),
      ),
    );
  }
}

/// The Messages section: the typing indicators switch.
///
/// Hidden, not disabled, while [dmTypingAvailableProvider] says the account
/// has no typing indicators, for example a protected minor's.
class _MessagesSection extends ConsumerWidget {
  const _MessagesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The service is per account, so the Cubit is re-keyed on its identity
    // and an account switch never keeps showing the previous account's choice.
    final service = ref.watch(dmTypingPreferenceServiceProvider);
    final available = ref.watch(dmTypingAvailableProvider);
    if (service == null || !available) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DivineSectionHeader(context.l10n.privacySettingsMessagesSection),
        BlocProvider(
          key: ValueKey(service),
          create: (_) => DmTypingPreferenceCubit(service: service),
          child: const _TypingIndicatorsTile(),
        ),
      ],
    );
  }
}

class _TypingIndicatorsTile extends StatelessWidget {
  const _TypingIndicatorsTile();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DmTypingPreferenceCubit, DmTypingPreferenceState>(
      listenWhen: (previous, current) =>
          previous.saveStatus != current.saveStatus &&
          current.saveStatus == DmTypingPreferenceSaveStatus.failure,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(context.l10n.privacySettingsTypingSaveFailed),
            ),
          );
      },
      builder: (context, state) {
        final isSaving =
            state.saveStatus == DmTypingPreferenceSaveStatus.saving;
        return SettingsSearchTarget(
          id: SettingsSearchItem.privacySettingsTypingIndicators.name,
          child: DivineSwitchTile(
            leadingIcon: DivineIconName.chat,
            title: SettingsSearchItem.privacySettingsTypingIndicators.title(
              context.l10n,
            ),
            subtitle: context.l10n.privacySettingsTypingIndicatorsSubtitle,
            value: state.sharesTyping,
            // Disabled while a save is in flight, so a second flip cannot land
            // on top of an answer that has not come back yet.
            onChanged: isSaving
                ? null
                : (value) => context
                      .read<DmTypingPreferenceCubit>()
                      .setSharesTyping(value),
          ),
        );
      },
    );
  }
}
