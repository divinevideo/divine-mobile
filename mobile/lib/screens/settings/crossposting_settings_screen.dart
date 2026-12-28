// ABOUTME: Repository-backed crossposting connection and mode settings.
// ABOUTME: Presents compact platform controls through a BLoC Page/View split.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/crossposting_settings/crossposting_settings_cubit.dart';
import 'package:openvine/features/crossposting/crossposting_navigation.dart';
import 'package:openvine/features/oauth/app_oauth_callback.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/crossposting/crossposting_auto_card.dart';
import 'package:openvine/widgets/crossposting/crossposting_benefit_card.dart';
import 'package:openvine/widgets/crossposting/crossposting_platform_icon.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/settings/settings_card.dart';
import 'package:unified_logger/unified_logger.dart';

/// Wires authenticated dependencies for the crossposting settings view.
class CrosspostingSettingsScreen extends ConsumerWidget {
  const CrosspostingSettingsScreen({
    super.key,
    this.launchOAuth = launchAppOAuth,
    this.nonceGenerator = generateCrosspostingOAuthNonce,
  });

  static const routeName = 'crossposting-settings';
  static const String path = RoutePaths.crosspostingSettings;

  final CrosspostingOAuthLauncher launchOAuth;
  final CrosspostingNonceGenerator nonceGenerator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(crosspostingAvailabilityProvider) ==
        CrosspostingAvailability.unavailable) {
      return _CrosspostingScaffold(
        child: Center(
          child: Text(
            context.l10n.crosspostingSignInRequired,
            style: VineTheme.bodyLargeFont(color: context.vineColors.mutedText),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final repository = ref.watch(crosspostingRepositoryProvider);
    return BlocProvider(
      key: ValueKey(repository),
      create: (_) {
        final cubit = CrosspostingSettingsCubit(
          repository: repository,
          launchOAuth: launchOAuth,
          analytics: ref.read(analyticsEventSinkProvider),
          nonceGenerator: nonceGenerator,
        );
        runDetached(
          cubit.load(),
          'load crossposting settings',
          logName: 'CrosspostingSettingsScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: const CrosspostingSettingsView(),
    );
  }
}

/// Renders repository state and sends user intent to the owning Cubit.
class CrosspostingSettingsView extends StatefulWidget {
  const CrosspostingSettingsView({super.key});

  @override
  State<CrosspostingSettingsView> createState() =>
      _CrosspostingSettingsViewState();
}

class _CrosspostingSettingsViewState extends State<CrosspostingSettingsView> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: () => context.read<CrosspostingSettingsCubit>().refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CrosspostingSettingsCubit, CrosspostingSettingsState>(
      listenWhen: (previous, current) =>
          (current.error != null &&
              (previous.error != current.error ||
                  previous.errorAttempt != current.errorAttempt)) ||
          (current.outcome != null &&
              (previous.outcome != current.outcome ||
                  previous.outcomeAttempt != current.outcomeAttempt)),
      listener: _onTransientEvent,
      builder: (context, state) {
        final canRefresh =
            state.status == CrosspostingSettingsStatus.loaded &&
            state.entries.isNotEmpty;
        final refreshLabel = MaterialLocalizations.of(
          context,
        ).refreshIndicatorSemanticLabel;
        return _CrosspostingScaffold(
          actions: [
            if (canRefresh)
              DiVineAppBarAction(
                icon: SvgIconSource(DivineIconName.arrowsClockwise.assetPath),
                tooltip: refreshLabel,
                semanticLabel: refreshLabel,
                onPressed: state.hasPendingAction
                    ? null
                    : () => runDetached(
                        context.read<CrosspostingSettingsCubit>().refresh(),
                        'refresh crossposting settings',
                        logName: 'CrosspostingSettingsScreen',
                        category: LogCategory.ui,
                      ),
              ),
          ],
          child: switch (state.status) {
            CrosspostingSettingsStatus.initial ||
            CrosspostingSettingsStatus.loading => const Center(
              child: BrandedLoadingIndicator(),
            ),
            CrosspostingSettingsStatus.failure => const _LoadFailed(),
            CrosspostingSettingsStatus.loaded when state.entries.isEmpty =>
              const _NoPlatforms(),
            CrosspostingSettingsStatus.loaded => _LoadedSettingsList(
              state: state,
            ),
          },
        );
      },
    );
  }

  void _onTransientEvent(
    BuildContext context,
    CrosspostingSettingsState state,
  ) {
    final cubit = context.read<CrosspostingSettingsCubit>();
    final messenger = ScaffoldMessenger.of(context);

    if (state.error != null) {
      if (state.status == CrosspostingSettingsStatus.failure) {
        cubit.acknowledgeError();
        return;
      }
      final message = switch (state.error!) {
        CrosspostingSettingsError.notConnected =>
          context.l10n.crosspostingNotConnectedError,
        CrosspostingSettingsError.callbackTimeout =>
          context.l10n.crosspostingCallbackTimeoutError,
        CrosspostingSettingsError.generic =>
          context.l10n.crosspostingGenericError,
      };
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        DivineSnackbarContainer.snackBar(message, error: true),
      );
      cubit.acknowledgeError();
      return;
    }

    final outcome = state.outcome;
    final platform = state.outcomePlatform;
    if (outcome == null || platform == null) return;
    final message = switch (outcome) {
      CrosspostingOAuthOutcome.connected =>
        context.l10n.crosspostingConnectionSuccess(platform.displayName),
      CrosspostingOAuthOutcome.denied =>
        context.l10n.crosspostingConnectionDenied(platform.displayName),
      CrosspostingOAuthOutcome.failed =>
        context.l10n.crosspostingConnectionFailed(platform.displayName),
    };
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      DivineSnackbarContainer.snackBar(
        message,
        error: outcome != CrosspostingOAuthOutcome.connected,
      ),
    );
    cubit.acknowledgeOutcome();
  }
}

class _LoadedSettingsList extends StatelessWidget {
  const _LoadedSettingsList({required this.state});

  final CrosspostingSettingsState state;

  @override
  Widget build(BuildContext context) {
    final benefitPlatform = state.benefitCardPlatform;
    final automaticModePlatform = state.automaticModeCardPlatform;
    return RefreshIndicator(
      color: context.vineColors.accentPositive,
      backgroundColor: context.vineColors.surfaceContainer,
      onRefresh: context.read<CrosspostingSettingsCubit>().refresh,
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          32 + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          if (benefitPlatform != null)
            CrosspostingBenefitCard(
              platform: benefitPlatform,
              busy: state.hasPendingAction,
              connecting:
                  state.pendingPlatform == benefitPlatform &&
                  state.pendingAction == CrosspostingPlatformAction.connecting,
            ),
          if (automaticModePlatform != null)
            CrosspostingAutoCard(platform: automaticModePlatform),
          for (final (index, entry) in state.platformCardEntries.indexed) ...[
            if (index > 0 ||
                benefitPlatform != null ||
                automaticModePlatform != null)
              const SizedBox(height: 12),
            _PlatformCard(entry: entry, state: state),
          ],
        ],
      ),
    );
  }
}

class _CrosspostingScaffold extends StatelessWidget {
  const _CrosspostingScaffold({required this.child, this.actions = const []});

  final Widget child;
  final List<DiVineAppBarAction> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.settingsCrosspostingTitle,
        showBackButton: true,
        onBackPressed: context.pop,
        actions: actions,
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Text(
              context.l10n.crosspostingLoadFailed,
              style: VineTheme.bodyLargeFont(
                color: context.vineColors.mutedText,
              ),
              textAlign: TextAlign.center,
            ),
            DivineButton(
              label: context.l10n.crosspostingRetry,
              size: DivineButtonSize.small,
              onPressed: () =>
                  unawaited(context.read<CrosspostingSettingsCubit>().load()),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoPlatforms extends StatelessWidget {
  const _NoPlatforms();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          context.l10n.crosspostingNoPlatforms,
          style: VineTheme.bodyLargeFont(color: context.vineColors.mutedText),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _PlatformCard extends StatelessWidget {
  static const double _rowGap = 10;

  /// The padding a small DivineButton adds around its label.
  static const double _actionButtonInsets = 40;

  /// The narrowest account name that stays readable beside the button.
  static const double _minNameWidth = 96;

  const _PlatformCard({required this.entry, required this.state});

  final CrosspostingPlatformSettings entry;
  final CrosspostingSettingsState state;

  @override
  Widget build(BuildContext context) {
    final busy = state.hasPendingAction;
    final pending = state.pendingPlatform == entry.platform;
    final identity = _accountIdentity(entry);
    final colors = context.vineColors;
    if (!entry.enabled) {
      return SettingsCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            SettingsCardIntro(
              icon: entry.platform.icon,
              title: entry.platform.displayName,
              body: context.l10n.crosspostingUnavailable,
            ),
            if (identity != null)
              _StatusLine(
                text: identity,
                dotColor: null,
                textColor: colors.secondaryText,
              ),
            if (entry.connection != null)
              DivineButton(
                type: DivineButtonType.secondary,
                label: context.l10n.crosspostingDisconnect,
                onPressed: busy
                    ? null
                    : () => context
                          .read<CrosspostingSettingsCubit>()
                          .disconnect(entry.platform),
              ),
          ],
        ),
      );
    }
    final label = entry.isConnected
        ? context.l10n.crosspostingDisconnect
        : entry.needsReauth
        ? context.l10n.crosspostingReconnect
        : context.l10n.crosspostingConnect;
    final action = _ConnectionAction(
      label: label,
      entry: entry,
      busy: busy,
      pending:
          pending &&
          state.pendingAction != CrosspostingPlatformAction.savingMode,
    );
    final modeExplanation = switch (entry.mode) {
      CrosspostingMode.manual => context.l10n.crosspostingModeManualSubtitle,
      CrosspostingMode.automatic =>
        context.l10n.crosspostingModeAutomaticSubtitle,
      CrosspostingMode.disabled => null,
    };

    return SettingsCard(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final actionTextWidth = TextPainter.computeWidth(
            text: TextSpan(
              text: label,
              style: VineTheme.titleMediumFont(color: colors.primaryText),
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          );
          // The button shares the row only if a readable name still fits.
          const inlineSpace =
              SettingsIconTile.defaultSize +
              2 * _rowGap +
              _actionButtonInsets +
              _minNameWidth;
          final stacked = constraints.maxWidth < actionTextWidth + inlineSpace;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Row(
                spacing: _rowGap,
                children: [
                  SettingsIconTile(icon: entry.platform.icon),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 2,
                      children: [
                        Text(
                          entry.platform.displayName,
                          style: VineTheme.titleMediumFont(
                            color: colors.primaryText,
                          ),
                        ),
                        if (identity != null)
                          _StatusLine(
                            text: identity,
                            maxLines: 2,
                            dotColor: entry.isConnected
                                ? colors.accentPositive
                                : null,
                            textColor: colors.secondaryText,
                          ),
                        if (identity == null || entry.needsReauth)
                          _StatusLine(
                            text: _statusText(context, entry),
                            dotColor: entry.isConnected
                                ? colors.accentPositive
                                : entry.needsReauth
                                ? colors.accentWarning
                                : null,
                            textColor: entry.needsReauth
                                ? colors.accentWarning
                                : colors.secondaryText,
                          ),
                      ],
                    ),
                  ),
                  if (!stacked) action,
                ],
              ),
              if (stacked) action,
              if (entry.isConnected ||
                  entry.activeConnection?.isConnected == true) ...[
                _ModeSelector(
                  entry: entry,
                  busy: busy,
                  saving:
                      pending &&
                      state.pendingAction ==
                          CrosspostingPlatformAction.savingMode,
                ),
                if (modeExplanation != null)
                  Text(
                    modeExplanation,
                    style: VineTheme.bodyMediumFont(
                      color: colors.secondaryText,
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  String _statusText(
    BuildContext context,
    CrosspostingPlatformSettings settings,
  ) {
    if (settings.needsReauth) {
      return context.l10n.crosspostingNeedsReconnect;
    }
    if (!settings.isConnected) {
      return context.l10n.crosspostingNotConnected;
    }
    return context.l10n.crosspostingConnected;
  }

  String? _accountIdentity(CrosspostingPlatformSettings settings) {
    final accountName = settings.connection?.externalAccountName?.trim();
    if (accountName != null && accountName.isNotEmpty) return accountName;
    final accountId = settings.connection?.externalAccountId?.trim();
    if (accountId != null && accountId.isNotEmpty) return accountId;
    return null;
  }
}

/// A line under the platform's name, with a dot when the state matters.
class _StatusLine extends StatelessWidget {
  const _StatusLine({
    required this.text,
    required this.dotColor,
    required this.textColor,
    this.maxLines,
  });

  final String text;
  final Color? dotColor;
  final Color textColor;

  /// Cuts off an account name of any length. Null shows every word.
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final dot = dotColor;
    return Row(
      spacing: 6,
      children: [
        if (dot != null)
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
        Flexible(
          child: Text(
            text,
            // Keeps the @ in front of a handle in right-to-left languages.
            textDirection: text.startsWith('@') ? TextDirection.ltr : null,
            style: VineTheme.bodySmallFont(color: textColor),
            maxLines: maxLines,
            overflow: maxLines == null ? null : TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ConnectionAction extends StatelessWidget {
  const _ConnectionAction({
    required this.entry,
    required this.label,
    required this.busy,
    required this.pending,
  });

  final CrosspostingPlatformSettings entry;
  final String label;
  final bool busy;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CrosspostingSettingsCubit>();
    return DivineButton(
      key: ValueKey('crossposting-action-${entry.platform.wireName}'),
      label: label,
      // Reconnecting is the one thing that needs doing, so only it is filled.
      type: entry.isConnected
          ? DivineButtonType.ghostSecondary
          : entry.needsReauth
          ? DivineButtonType.primary
          : DivineButtonType.secondary,
      size: DivineButtonSize.small,
      maxLines: 2,
      isLoading: pending && busy,
      onPressed: busy
          ? null
          : () {
              if (entry.isConnected) {
                unawaited(cubit.disconnect(entry.platform));
              } else {
                unawaited(_connect(context, cubit));
              }
            },
    );
  }

  Future<void> _connect(
    BuildContext context,
    CrosspostingSettingsCubit cubit,
  ) async {
    final container = ProviderScope.containerOf(context, listen: false);
    if (await openCrosspostingWebSetupIfRequired(container)) return;
    if (!context.mounted) return;
    await cubit.connect(entry.platform);
  }
}

class _ModeSelector extends StatelessWidget {
  const _ModeSelector({
    required this.entry,
    required this.busy,
    required this.saving,
  });

  final CrosspostingPlatformSettings entry;
  final bool busy;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DivineSegmentedControl<CrosspostingMode>(
      key: ValueKey('crossposting-mode-${entry.platform.wireName}'),
      semanticLabel: entry.platform.displayName,
      style: DivineSegmentedControlStyle.filled,
      isLoading: saving,
      segments: [
        DivineSegment(
          value: CrosspostingMode.disabled,
          label: l10n.crosspostingModeOff,
        ),
        DivineSegment(
          value: CrosspostingMode.manual,
          label: l10n.crosspostingModeManual,
        ),
        if (entry.supportsAutomatic)
          DivineSegment(
            value: CrosspostingMode.automatic,
            label: l10n.crosspostingModeAutomatic,
          ),
      ],
      selected: entry.mode,
      onChanged: busy
          ? null
          : (mode) => unawaited(
              context.read<CrosspostingSettingsCubit>().setMode(
                entry.platform,
                mode,
              ),
            ),
    );
  }
}
