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
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        children: [
          Text(
            // App Review rejects in-app text naming another store (2.3.10).
            _sellsThroughAppStore
                ? l10n.supporterAutoRenewNoticeAppStore
                : l10n.supporterAutoRenewNoticeGooglePlay,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              DivineButton(
                type: DivineButtonType.link,
                label: l10n.supporterTermsOfUse,
                onPressed: () => _openLegalPage(
                  context,
                  SubscriptionLegalLinks.termsOfUse,
                  l10n.supporterTermsOfUse,
                ),
              ),
              DivineButton(
                type: DivineButtonType.link,
                label: l10n.legalPrivacyPolicy,
                onPressed: () => _openLegalPage(
                  context,
                  SubscriptionLegalLinks.privacyPolicy,
                  l10n.legalPrivacyPolicy,
                ),
              ),
            ],
          ),
        ],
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
