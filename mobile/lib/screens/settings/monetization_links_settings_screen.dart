// ABOUTME: Settings screen for profile support and subscription links.
// ABOUTME: Persists normalized outbound monetization links in Kind 0 metadata.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/monetization_links_settings/monetization_links_settings_cubit.dart';
import 'package:openvine/blocs/monetization_links_settings/monetization_links_settings_state.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/monetization/monetization_analytics.dart';
import 'package:openvine/features/monetization/monetization_storefront_policy.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/settings_screen.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/profile/profile_relays_unanswered_notice.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/settings/settings_card.dart';
import 'package:profile_repository/profile_repository.dart';

class MonetizationLinksSettingsScreen extends ConsumerWidget {
  static const routeName = 'monetization-links-settings';
  static const String path = RoutePaths.monetizationLinksSettings;

  const MonetizationLinksSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(currentAuthStateProvider);
    ref.watch(currentAccountActivationReceiptProvider);
    final pubkey = ref.watch(authServiceProvider).currentPublicKeyHex;
    final repository = ref.watch(profileRepositoryProvider);
    final appStoreTipPolicy = usesAppleAppStoreTipPolicy;
    final providers = monetizationProvidersForCurrentStorefront();
    final analytics = ref.watch(analyticsEventSinkProvider);

    return BlocProvider(
      key: ValueKey((
        pubkey,
        repository,
        appStoreTipPolicy,
      )),
      create: (_) {
        final cubit = MonetizationLinksSettingsCubit(
          repository: repository,
          pubkey: pubkey,
          visibleProviders: providers,
          trackConfiguredLink: (link) =>
              trackMonetizationLinkConfigured(analytics: analytics, link: link),
          onProfileSaved: (saved) {
            ref
              ..invalidate(userProfileReactiveProvider(saved.pubkey))
              ..invalidate(fetchUserProfileProvider(saved.pubkey));
          },
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: MonetizationLinksSettingsView(
        appStoreTipPolicy: appStoreTipPolicy,
      ),
    );
  }
}

class MonetizationLinksSettingsView extends StatefulWidget {
  const MonetizationLinksSettingsView({
    required this.appStoreTipPolicy,
    super.key,
  });

  final bool appStoreTipPolicy;

  @override
  State<MonetizationLinksSettingsView> createState() =>
      _MonetizationLinksSettingsViewState();
}

class _MonetizationLinksSettingsViewState
    extends State<MonetizationLinksSettingsView> {
  late final Map<MonetizationLinkProvider, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final provider in MonetizationLinkProvider.values)
        provider: TextEditingController(),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<
      MonetizationLinksSettingsCubit,
      MonetizationLinksSettingsState
    >(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.savedProfile?.eventId != current.savedProfile?.eventId ||
          previous.unansweredRelays != current.unansweredRelays,
      listener: _onStateChanged,
      builder: (context, state) {
        _syncControllers(state);
        return _buildScaffold(context, state);
      },
    );
  }

  Widget _buildScaffold(
    BuildContext context,
    MonetizationLinksSettingsState state,
  ) {
    final appStoreTipPolicy = widget.appStoreTipPolicy;
    final providers = state.visibleProviders;
    final tipProviders = providers
        .where((provider) => provider.category == MonetizationLinkCategory.tip)
        .toList(growable: false);
    final subscriptionProviders = providers
        .where(
          (provider) =>
              provider.category == MonetizationLinkCategory.subscription,
        )
        .toList(growable: false);

    return Scaffold(
      appBar: DiVineAppBar(
        title: appStoreTipPolicy
            ? context.l10n.monetizationTipsSettingsTitle
            : context.l10n.monetizationSettingsTitle,
        showBackButton: true,
        // safePop: this screen has a registered path, so the back stack
        // can be empty on a cold entry and a raw pop would throw GoError.
        onBackPressed: () => context.safePop(fallback: SettingsScreen.path),
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                _SectionIntro(
                  profile: state.currentProfile,
                  appStoreTipPolicy: appStoreTipPolicy,
                ),
                if (state.isLoading)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: DivineCircularProgressIndicator(
                        semanticsLabel: context.l10n.commonLoading,
                      ),
                    ),
                  ),
                if (state.loadStatus ==
                    MonetizationLinksSettingsLoadStatus.failure)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _LoadFailure(relays: state.unansweredRelays),
                  ),
                SettingsCardHeader(
                  context.l10n.monetizationSettingsTipSection,
                ),
                for (final provider in tipProviders)
                  _ProviderEditor(
                    provider: provider,
                    controller: _controllers[provider]!,
                    enabled: state.isEnabled(provider),
                    canEdit: state.canEdit,
                    errorText: _errorTextFor(context, state.errorFor(provider)),
                    onEnabledChanged: (value) => context
                        .read<MonetizationLinksSettingsCubit>()
                        .setEnabled(provider, value),
                    onChanged: (value) => context
                        .read<MonetizationLinksSettingsCubit>()
                        .setValue(provider, value),
                  ),
                if (subscriptionProviders.isNotEmpty) ...[
                  SettingsCardHeader(
                    context.l10n.monetizationSettingsSubscriptionSection,
                  ),
                  for (final provider in subscriptionProviders)
                    _ProviderEditor(
                      provider: provider,
                      controller: _controllers[provider]!,
                      enabled: state.isEnabled(provider),
                      canEdit: state.canEdit,
                      errorText: _errorTextFor(
                        context,
                        state.errorFor(provider),
                      ),
                      onEnabledChanged: (value) => context
                          .read<MonetizationLinksSettingsCubit>()
                          .setEnabled(provider, value),
                      onChanged: (value) => context
                          .read<MonetizationLinksSettingsCubit>()
                          .setValue(provider, value),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: context.vineColors.surface,
            border: Border(
              top: BorderSide(color: context.vineColors.outlineMuted),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (state.unansweredRelays case final relays?
                        when state.isReady)
                      _SaveRelaysNotice(relays: relays),
                    DivineButton(
                      label: state.isSaving
                          ? context.l10n.monetizationSettingsSaving
                          : appStoreTipPolicy
                          ? context.l10n.monetizationTipsSettingsSave
                          : context.l10n.monetizationSettingsSave,
                      expanded: true,
                      onPressed: state.canSave
                          ? () => context
                                .read<MonetizationLinksSettingsCubit>()
                                .save()
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _syncControllers(MonetizationLinksSettingsState state) {
    for (final provider in MonetizationLinkProvider.values) {
      final controller = _controllers[provider]!;
      final value = state.valueFor(provider);
      if (controller.text != value) {
        controller.text = value;
      }
    }
  }

  void _onStateChanged(
    BuildContext context,
    MonetizationLinksSettingsState state,
  ) {
    // The notice on the screen names the relays until the next edit or try.
    if (state.unansweredRelays case final relays?) {
      announceDetached(
        context,
        profileRelaysUnansweredText(context.l10n, relays),
        description: 'announce relays that did not answer',
        logName: 'MonetizationLinksSettingsScreen',
      );
      return;
    }
    switch (state.status) {
      case MonetizationLinksSettingsSaveStatus.success:
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            widget.appStoreTipPolicy
                ? context.l10n.monetizationTipsSettingsSaved
                : context.l10n.monetizationSettingsSaved,
          ),
        );
      case MonetizationLinksSettingsSaveStatus.failure:
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            _failureTextFor(context, state.failure),
            error: true,
          ),
        );
      case MonetizationLinksSettingsSaveStatus.idle:
      case MonetizationLinksSettingsSaveStatus.saving:
        break;
    }
  }

  String? _errorTextFor(
    BuildContext context,
    MonetizationLinkInputInvalidReason? reason,
  ) {
    return switch (reason) {
      MonetizationLinkInputInvalidReason.empty =>
        context.l10n.monetizationSettingsErrorEmpty,
      MonetizationLinkInputInvalidReason.invalidFormat =>
        context.l10n.monetizationSettingsErrorInvalid,
      MonetizationLinkInputInvalidReason.wrongProvider =>
        context.l10n.monetizationSettingsErrorWrongProvider,
      null => null,
    };
  }

  String _failureTextFor(
    BuildContext context,
    MonetizationLinksSettingsSaveFailure? failure,
  ) {
    return switch (failure) {
      MonetizationLinksSettingsSaveFailure.noRelays =>
        context.l10n.profileSetupNoRelaysConnected,
      MonetizationLinksSettingsSaveFailure.relaysUnanswered ||
      MonetizationLinksSettingsSaveFailure.publishFailed ||
      null => context.l10n.monetizationSettingsSaveFailed,
    };
  }
}

/// Names the relays that stopped a save, above the save button.
class _SaveRelaysNotice extends StatelessWidget {
  const _SaveRelaysNotice({required this.relays});

  final UnansweredProfileRelays relays;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    // Large text or many relays must not push the form or the save button off
    // the screen.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height / 3,
    ),
    child: SingleChildScrollView(
      child: ProfileRelaysUnansweredNotice(relays: relays),
    ),
  );
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.relays});

  /// The relays that did not answer, or null when something else failed.
  final UnansweredProfileRelays? relays;

  @override
  Widget build(BuildContext context) {
    void retry() => context.read<MonetizationLinksSettingsCubit>().load();
    if (relays case final relays?) {
      return ProfileRelaysUnansweredNotice(relays: relays, onRetry: retry);
    }
    return Column(
      children: [
        Text(
          context.l10n.commonSomethingWentWrong,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
        DivineButton(label: context.l10n.commonRetry, onPressed: retry),
      ],
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({required this.profile, required this.appStoreTipPolicy});

  final UserProfile? profile;
  final bool appStoreTipPolicy;

  @override
  Widget build(BuildContext context) {
    final configured = monetizationLinksForCurrentStorefront(
      profile?.enabledMonetizationLinks ?? const [],
    ).length;
    final colors = context.vineColors;
    return SettingsCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SettingsCardIntro(
            icon: DivineIconName.heart,
            title: appStoreTipPolicy
                ? context.l10n.monetizationTipsSettingsIntroTitle
                : context.l10n.monetizationSettingsIntroTitle,
            body: appStoreTipPolicy
                ? context.l10n.monetizationTipsSettingsIntroBody
                : context.l10n.monetizationSettingsIntroBody,
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.containerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                spacing: 8,
                children: [
                  if (configured > 0)
                    DivineIcon(
                      icon: DivineIconName.check,
                      size: 18,
                      color: colors.accentPositive,
                    ),
                  Expanded(
                    child: Text(
                      appStoreTipPolicy
                          ? context.l10n
                                .monetizationTipsSettingsConfiguredCount(
                                  configured,
                                )
                          : context.l10n.monetizationSettingsConfiguredCount(
                              configured,
                            ),
                      style: VineTheme.bodySmallFont(
                        color: colors.accentPositive,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderEditor extends StatelessWidget {
  const _ProviderEditor({
    required this.provider,
    required this.controller,
    required this.enabled,
    required this.canEdit,
    required this.onEnabledChanged,
    required this.onChanged,
    this.errorText,
  });

  final MonetizationLinkProvider provider;
  final TextEditingController controller;
  final bool enabled;
  final bool canEdit;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SettingsCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Opacity(
              opacity: canEdit ? 1 : DivineSwitchTile.disabledOpacity,
              child: MergeSemantics(
                child: InkWell(
                  onTap: canEdit ? () => onEnabledChanged(!enabled) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    child: Row(
                      spacing: 12,
                      children: [
                        _ProviderTile(provider),
                        Expanded(
                          child: Text(
                            provider.displayName,
                            style: VineTheme.titleMediumFont(
                              color: context.vineColors.primaryText,
                            ),
                          ),
                        ),
                        DivineSwitch(
                          value: enabled,
                          onChanged: canEdit ? onEnabledChanged : null,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedReveal(
              child: enabled
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: DivineAuthTextField(
                        label: _hintForProvider(context, provider),
                        controller: controller,
                        enabled: canEdit,
                        autocorrect: false,
                        keyboardType: TextInputType.url,
                        textInputAction: TextInputAction.next,
                        errorText: errorText,
                        fillColor: context.vineColors.containerLow,
                        onChanged: onChanged,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  String _hintForProvider(
    BuildContext context,
    MonetizationLinkProvider provider,
  ) {
    return switch (provider) {
      MonetizationLinkProvider.cashApp =>
        context.l10n.monetizationSettingsHintCashApp,
      MonetizationLinkProvider.paypal =>
        context.l10n.monetizationSettingsHintPayPal,
      MonetizationLinkProvider.venmo =>
        context.l10n.monetizationSettingsHintVenmo,
      MonetizationLinkProvider.patreon =>
        context.l10n.monetizationSettingsHintPatreon,
      MonetizationLinkProvider.substack =>
        context.l10n.monetizationSettingsHintSubstack,
      MonetizationLinkProvider.medium =>
        context.l10n.monetizationSettingsHintMedium,
      MonetizationLinkProvider.openCollective =>
        context.l10n.monetizationSettingsHintOpenCollective,
    };
  }
}

/// The service's logo, or its initial where we have no logo for it.
class _ProviderTile extends StatelessWidget {
  const _ProviderTile(this.provider);

  final MonetizationLinkProvider provider;

  @override
  Widget build(BuildContext context) {
    final logo = switch (provider) {
      MonetizationLinkProvider.cashApp => DivineIconName.currencyDollar,
      MonetizationLinkProvider.paypal => DivineIconName.paypalLogo,
      MonetizationLinkProvider.patreon => DivineIconName.patreonLogo,
      MonetizationLinkProvider.venmo ||
      MonetizationLinkProvider.substack ||
      MonetizationLinkProvider.medium ||
      MonetizationLinkProvider.openCollective => null,
    };
    return logo == null
        ? SettingsIconTile.letter(provider.displayName[0])
        : SettingsIconTile(icon: logo);
  }
}
