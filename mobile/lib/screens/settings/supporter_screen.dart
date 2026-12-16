// ABOUTME: Settings screen for the Divine supporter subscription, and the
// ABOUTME: content and cubit scope the profile's supporter sheet reuses.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/supporter/supporter_cubit.dart';
import 'package:openvine/blocs/supporter/supporter_state.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/supporter_failure_l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/settings/settings_screen.dart';
import 'package:openvine/widgets/profile/supporter_halo_wings.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/settings/settings_card.dart';
import 'package:openvine/widgets/supporter_benefits.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

class SupporterScreen extends ConsumerWidget {
  static const routeName = 'supporter';
  static const path = '/settings/supporter';

  const SupporterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final storeBillingAvailable = ref.watch(
      supporterStoreBillingAvailableProvider,
    );
    return SupporterCubitScope(
      child: SupporterScreenView(storeBillingAvailable: storeBillingAvailable),
    );
  }
}

/// Provides the [SupporterCubit] that [SupporterContent] reads, recording
/// supporter events in analytics.
///
/// Shared by [SupporterScreen] and the profile's supporter prompt, so both
/// purchase through the same flow.
class SupporterCubitScope extends ConsumerWidget {
  const SupporterCubitScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(supporterRepositoryProvider);
    final analytics = ref.watch(analyticsEventSinkProvider);
    return BlocProvider(
      key: ValueKey((repository, analytics)),
      create: (_) => SupporterCubit(
        repository: repository,
        trackEvent: (event) =>
            analytics.logEvent(name: event, parameters: const {}),
      ),
      child: child,
    );
  }
}

class SupporterScreenView extends StatelessWidget {
  const SupporterScreenView({this.storeBillingAvailable = true, super.key});

  /// Forwarded to [SupporterContent.storeBillingAvailable].
  final bool storeBillingAvailable;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.supporterTitle,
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
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SupporterContent(storeBillingAvailable: storeBillingAvailable),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The supporter membership pitch, plans, and purchase controls.
///
/// Reads the [SupporterCubit] from a [SupporterCubitScope] above it and starts
/// the cubit when it mounts. Has no scroll view of its own, so the host
/// decides how it scrolls.
class SupporterContent extends StatefulWidget {
  const SupporterContent({
    required this.storeBillingAvailable,
    super.key,
  });

  /// Whether a store can bill this build. When false, plans and restore are
  /// replaced by a note, because no checkout can succeed here.
  final bool storeBillingAvailable;

  @override
  State<SupporterContent> createState() => _SupporterContentState();
}

class _SupporterContentState extends State<SupporterContent> {
  @override
  void initState() {
    super.initState();
    // Reading the lazy cubit creates it; start its entitlement listener.
    context.read<SupporterCubit>().start();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SupporterCubit, SupporterState>(
      builder: (context, state) {
        final showPurchaseStatus =
            state.status == SupporterStatus.purchasing ||
            state.status == SupporterStatus.pending ||
            state.status == SupporterStatus.confirming;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Hero(isSupporter: state.isSupporter),
            const SizedBox(height: 24),
            SupporterBenefits(
              badgeColor: context.vineColors.groupedCard,
              labelStyle: VineTheme.bodySmallFont(
                color: context.vineColors.secondaryText,
              ),
            ),
            const SizedBox(height: 28),
            if (showPurchaseStatus) ...[
              _PurchaseStatusNote(status: state.status),
              const SizedBox(height: 16),
            ],
            if (state.isSupporter)
              _RecognitionCard(state: state)
            else if (!widget.storeBillingAvailable)
              const _NonStoreBuildNote()
            else if (state.hasTiers)
              _Plans(state: state)
            else if (!showPurchaseStatus)
              _UnavailableNote(loading: state.isBusy),
            if (!state.isSupporter && widget.storeBillingAvailable) ...[
              const SizedBox(height: 16),
              if (state.hasTiers) const _RenewalNotice(),
              _MembershipLinks(state: state),
            ],
            if (state.failure != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _FailureBanner(
                  failure: state.failure!,
                  onDismiss: () =>
                      context.read<SupporterCubit>().dismissError(),
                ),
              ),
            const SizedBox(height: 16),
            const _Disclaimer(),
          ],
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.isSupporter});

  final bool isSupporter;

  static const double _invitationAvatarSize = 96;
  static const double _supporterAvatarSize = 144;

  /// The inset of the list this sits in, on the settings page and in the
  /// profile's sheet alike.
  static const double _pagePadding = 16;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Reaches past the page's own padding, so the glow fades out instead
        // of ending in a line.
        Positioned(
          left: -_pagePadding,
          right: -_pagePadding,
          top: -_pagePadding,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.35),
                radius: 0.7,
                colors: [
                  VineTheme.vineGreen.withValues(alpha: 0.22),
                  VineTheme.vineGreen.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
        Column(
          children: [
            _OwnAvatarWithWings(
              size: isSupporter ? _supporterAvatarSize : _invitationAvatarSize,
            ),
            const SizedBox(height: 20),
            Text(
              isSupporter ? l10n.supporterActiveBadge : l10n.supporterHeroTitle,
              style: VineTheme.headlineSmallFont(color: colors.primaryText),
              textAlign: TextAlign.center,
            ),
            if (!isSupporter) ...[
              const SizedBox(height: 8),
              Text(
                l10n.supporterMembershipBody,
                style: VineTheme.bodyMediumFont(color: colors.secondaryText),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// The signed-in person's avatar in the supporter treatment: what they have,
/// or what they would get.
class _OwnAvatarWithWings extends ConsumerWidget {
  const _OwnAvatarWithWings({required this.size});

  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final picture = pubkey == null
        ? null
        : ref.watch(userProfileReactiveProvider(pubkey)).value?.picture;
    // The words below say what the picture shows.
    return ExcludeSemantics(
      child: Padding(
        // The halo floats above the avatar, outside its layout box.
        padding: EdgeInsets.only(top: size * 0.28),
        child: SupporterHaloWings(
          avatarSize: size,
          sparkles: kAlwaysCompleteAnimation,
          avatar: UserAvatar(
            imageUrl: picture,
            placeholderSeed: pubkey,
            size: size,
          ),
        ),
      ),
    );
  }
}

class _RecognitionCard extends StatelessWidget {
  const _RecognitionCard({required this.state});

  final SupporterState state;

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      child: DivineSwitchTile(
        title: context.l10n.supporterPublicRecognition,
        subtitle: context.l10n.supporterPublicRecognitionBody,
        value: state.haloVisible,
        onChanged: state.snapshot == null || state.savingRecognition
            ? null
            : context.read<SupporterCubit>().setPublicRecognition,
      ),
    );
  }
}

class _PurchaseStatusNote extends StatelessWidget {
  const _PurchaseStatusNote({required this.status});

  final SupporterStatus status;

  @override
  Widget build(BuildContext context) {
    final message = switch (status) {
      SupporterStatus.purchasing => context.l10n.supporterPreparingCheckout,
      SupporterStatus.pending => context.l10n.supporterPurchasePending,
      _ => context.l10n.supporterPurchaseConfirming,
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          if (status == SupporterStatus.purchasing) ...[
            const DivineCircularProgressIndicator(),
            const SizedBox(height: 12),
          ],
          Text(
            message,
            style: VineTheme.bodyLargeFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// The plans on offer, one of them chosen, and the button that buys it.
class _Plans extends StatelessWidget {
  const _Plans({required this.state});

  final SupporterState state;

  @override
  Widget build(BuildContext context) {
    final selected = state.selectedTier;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final tier in state.tiers)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _PlanCard(
              tier: tier,
              savingsPercent: state.savingsPercent(tier),
              selected: tier == selected,
              onTap: state.isBusy
                  ? null
                  : () => context.read<SupporterCubit>().selectTier(
                      tier.productId,
                    ),
            ),
          ),
        const SizedBox(height: 8),
        DivineButton(
          label: context.l10n.supporterJoinLabel,
          expanded: true,
          onPressed: state.isBusy || selected == null
              ? null
              : () => context.read<SupporterCubit>().subscribe(
                  selected.productId,
                  quotedTier: selected,
                ),
        ),
      ],
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.tier,
    required this.savingsPercent,
    required this.selected,
    required this.onTap,
  });

  final SupporterTier tier;
  final int? savingsPercent;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final savings = switch (savingsPercent) {
      final percent? => l10n.supporterSavePercent(
        NumberFormat.percentPattern(l10n.localeName).format(percent / 100),
      ),
      null => null,
    };
    final radius = BorderRadius.circular(SettingsCard.radius);
    // Named only when the tier carries one, so a plan is never shown as
    // monthly when it renews yearly.
    final period = switch (tier.billingPeriod) {
      SupporterBillingPeriod.monthly => l10n.supporterPricePerMonth,
      SupporterBillingPeriod.annual => l10n.supporterPricePerYear,
      null => null,
    };
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: onTap != null,
      label: [
        _tierLabel(context, tier),
        ?savings,
      ].join(', '),
      onTap: onTap,
      excludeSemantics: true,
      child: SettingsCard(
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            constraints: const BoxConstraints(minHeight: 76),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 20, 14),
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: selected ? colors.accentPositive : colors.outlineMuted,
                width: 2,
              ),
            ),
            child: Row(
              spacing: 12,
              children: [
                _PlanRadio(selected: selected),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text(
                        tier.title,
                        style: VineTheme.titleMediumFont(
                          color: colors.primaryText,
                        ),
                      ),
                      if (savings != null) _SavingsChip(savings),
                    ],
                  ),
                ),
                // Capped so a long localized price wraps beside the title
                // instead of squeezing it out.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        tier.price,
                        textAlign: TextAlign.end,
                        style: VineTheme.titleLargeFont(
                          color: colors.primaryText,
                        ),
                      ),
                      if (period != null)
                        Text(
                          period,
                          textAlign: TextAlign.end,
                          style: VineTheme.bodySmallFont(
                            color: colors.secondaryText,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlanRadio extends StatelessWidget {
  const _PlanRadio({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? VineTheme.vineGreen : VineTheme.transparent,
        border: selected
            ? null
            : Border.all(color: context.vineColors.onSurfaceMuted, width: 2),
      ),
      child: selected
          ? const DivineIcon(
              icon: DivineIconName.check,
              size: 16,
              color: VineTheme.onPrimaryButton,
            )
          : null,
    );
  }
}

class _SavingsChip extends StatelessWidget {
  const _SavingsChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final chip = context.vineColors.accentChipOrange;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: chip.container,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        child: Text(
          label,
          style: VineTheme.labelMediumFont(color: chip.onContainer),
        ),
      ),
    );
  }
}

/// What screen readers say for a plan.
///
/// Names the billing period only when the tier carries one, so a plan is
/// never announced as monthly when it renews yearly.
String _tierLabel(BuildContext context, SupporterTier tier) {
  final l10n = context.l10n;
  return switch (tier.billingPeriod) {
    SupporterBillingPeriod.monthly => l10n.supporterTierMonthlyLabel(
      tier.title,
      tier.price,
    ),
    SupporterBillingPeriod.annual => l10n.supporterTierAnnualLabel(
      tier.title,
      tier.price,
    ),
    null => l10n.supporterTierLabel(tier.title, tier.price),
  };
}

class _UnavailableNote extends StatelessWidget {
  const _UnavailableNote({required this.loading});

  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Text(
      loading
          ? context.l10n.supporterStoreChecking
          : context.l10n.supporterUnavailable,
      style: VineTheme.bodyMediumFont(
        color: context.vineColors.secondaryText,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _NonStoreBuildNote extends StatelessWidget {
  const _NonStoreBuildNote();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.supporterStoreNotInThisBuild,
      style: VineTheme.bodyMediumFont(
        color: context.vineColors.secondaryText,
      ),
      textAlign: TextAlign.center,
    );
  }
}

/// Whether plans on this platform are sold through Apple's App Store rather
/// than Google Play.
bool get _sellsThroughAppStore =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Links App Store Review requires beside auto-renewing subscription offers.
abstract class SupporterLegalLinks {
  /// Apple's standard EULA, which covers the App Store subscriptions.
  static const appleStandardEula =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const divineTerms = 'https://divine.video/terms';
  static const privacyPolicy = 'https://divine.video/privacy';

  /// The Terms of Use that govern a purchase on the current platform.
  static String get termsOfUse =>
      _sellsThroughAppStore ? appleStandardEula : divineTerms;
}

class _RenewalNotice extends StatelessWidget {
  const _RenewalNotice();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Text(
      // App Review rejects in-app text naming another store (2.3.10).
      _sellsThroughAppStore
          ? l10n.supporterAutoRenewNoticeAppStore
          : l10n.supporterAutoRenewNoticeGooglePlay,
      style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
      textAlign: TextAlign.center,
    );
  }
}

/// Restoring a purchase, and beside the plans the terms that govern one.
class _MembershipLinks extends StatelessWidget {
  const _MembershipLinks({required this.state});

  final SupporterState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        _MembershipLink(
          isLoading: state.status == SupporterStatus.restoring,
          onPressed: state.isBusy
              ? null
              : () => context.read<SupporterCubit>().restore(),
          label: l10n.supporterRestorePurchases,
        ),
        if (state.hasTiers) ...[
          _MembershipLink(
            label: l10n.supporterTermsOfUse,
            onPressed: () => _openLegalPage(
              context,
              SupporterLegalLinks.termsOfUse,
              l10n.supporterTermsOfUse,
            ),
          ),
          _MembershipLink(
            label: l10n.legalPrivacyPolicy,
            onPressed: () => _openLegalPage(
              context,
              SupporterLegalLinks.privacyPolicy,
              l10n.legalPrivacyPolicy,
            ),
          ),
        ],
      ],
    );
  }
}

class _MembershipLink extends StatelessWidget {
  const _MembershipLink({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;

  /// What a tap does. Null holds the link, such as during a purchase.
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final color = context.vineColors.accentPositive;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Opacity(
          opacity: onPressed == null ? 0.5 : 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  if (isLoading)
                    SizedBox.square(
                      dimension: 14,
                      child: DivineCircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(color),
                      ),
                    ),
                  Flexible(
                    child: Text(
                      label,
                      style: VineTheme.labelMediumFont(color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openLegalPage(
  BuildContext context,
  String url,
  String pageName,
) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (e, stackTrace) {
    Log.error(
      'Failed to open $url',
      name: 'SupporterScreen',
      category: LogCategory.ui,
      error: e,
      stackTrace: stackTrace,
    );
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.legalCouldNotOpenPage(pageName),
        error: true,
      ),
    );
  }
}

class _FailureBanner extends StatelessWidget {
  const _FailureBanner({required this.failure, required this.onDismiss});

  final SupporterFailure failure;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const DivineIcon(
          icon: DivineIconName.warning,
          color: VineTheme.accentOrange,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(failure.message(context.l10n))),
        DivineIconButton(
          icon: DivineIconName.x,
          type: DivineIconButtonType.ghostSecondary,
          onPressed: onDismiss,
          semanticLabel: context.l10n.supporterDismissError,
        ),
      ],
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.supporterRecognitionDisclaimer,
      style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
      textAlign: TextAlign.center,
    );
  }
}
