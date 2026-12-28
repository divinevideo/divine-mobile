// ABOUTME: What the stores require beside an auto-renewing subscription offer:
// ABOUTME: the plan's price and period, the renewal notice, and legal links.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:url_launcher/url_launcher.dart';

/// Labels a plan with its store title and localized price, naming the
/// billing period only when the tier carries one, so a plan is never shown
/// as "/ month" when it renews yearly.
String subscriptionTierLabel(AppLocalizations l10n, SupporterTier tier) {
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

/// Whether plans on this platform are sold through Apple's App Store rather
/// than Google Play.
bool get _sellsThroughAppStore =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Links App Store Review requires beside auto-renewing subscription offers.
abstract class SubscriptionLegalLinks {
  /// Apple's standard EULA, which covers the App Store subscriptions.
  static const appleStandardEula =
      'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/';
  static const divineTerms = 'https://divine.video/terms';
  static const privacyPolicy = 'https://divine.video/privacy';

  /// The Terms of Use that govern a purchase on the current platform.
  static String get termsOfUse =>
      _sellsThroughAppStore ? appleStandardEula : divineTerms;
}

/// The auto-renewal notice and the Terms of Use and Privacy Policy links,
/// shown under the plans a screen offers.
class SubscriptionTerms extends StatelessWidget {
  /// Creates a [SubscriptionTerms].
  const SubscriptionTerms({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 16),
      child: Column(
        children: [
          SubscriptionRenewalNotice(),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              SubscriptionTermsOfUseLink(),
              SubscriptionPrivacyPolicyLink(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Says that a plan renews, and in which store to cancel it.
class SubscriptionRenewalNotice extends StatelessWidget {
  /// Creates a [SubscriptionRenewalNotice].
  const SubscriptionRenewalNotice({super.key});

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

/// Reminds someone who already holds a standalone Divine Confirmation
/// subscription to cancel it in store settings after becoming a Supporter so
/// they aren't billed for both.
class SupporterConfirmationUpgradeNotice extends StatelessWidget {
  /// Creates a [SupporterConfirmationUpgradeNotice].
  const SupporterConfirmationUpgradeNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.groupedCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          const DivineIcon(
            icon: DivineIconName.sealCheckFill,
            color: VineTheme.vineGreen,
            size: 20,
          ),
          Expanded(
            child: Text(
              // App Review rejects in-app text naming another store (2.3.10).
              _sellsThroughAppStore
                  ? l10n.supporterConfirmationUpgradeNoticeAppStore
                  : l10n.supporterConfirmationUpgradeNoticeGooglePlay,
              style: VineTheme.bodySmallFont(color: colors.secondaryText),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opens the Terms of Use that govern a purchase on this platform.
class SubscriptionTermsOfUseLink extends StatelessWidget {
  /// Creates a [SubscriptionTermsOfUseLink].
  const SubscriptionTermsOfUseLink({super.key});

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.supporterTermsOfUse;
    return SubscriptionLink(
      label: label,
      onPressed: () =>
          _openLegalPage(context, SubscriptionLegalLinks.termsOfUse, label),
    );
  }
}

/// Opens Divine's Privacy Policy.
class SubscriptionPrivacyPolicyLink extends StatelessWidget {
  /// Creates a [SubscriptionPrivacyPolicyLink].
  const SubscriptionPrivacyPolicyLink({super.key});

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.legalPrivacyPolicy;
    return SubscriptionLink(
      label: label,
      onPressed: () =>
          _openLegalPage(context, SubscriptionLegalLinks.privacyPolicy, label),
    );
  }
}

/// A text link beside a subscription offer.
class SubscriptionLink extends StatelessWidget {
  /// Creates a [SubscriptionLink].
  const SubscriptionLink({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    super.key,
  });

  /// The link's text.
  final String label;

  /// What a tap does. Null holds the link, such as during a purchase.
  final VoidCallback? onPressed;

  /// Whether to show a spinner beside the label.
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
      name: 'SubscriptionTerms',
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
