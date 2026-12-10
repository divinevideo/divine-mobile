// ABOUTME: Age and terms notice shown above the sign-in options that count as
// ABOUTME: accepting them, with links to the terms, policies and age choices.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/minor_account_review_screen.dart';
import 'package:url_launcher/url_launcher.dart';

/// Passive age and terms notice with tappable links.
///
/// Place it above every option whose tap records the age and terms
/// acceptance, since its copy refers to "an option below".
class AuthTermsNotice extends StatefulWidget {
  const AuthTermsNotice({super.key});

  @override
  State<AuthTermsNotice> createState() => _AuthTermsNoticeState();
}

class _AuthTermsNoticeState extends State<AuthTermsNotice> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;
  late final TapGestureRecognizer _safetyRecognizer;
  late final TapGestureRecognizer _ageAuthorizationRecognizer;

  Future<void> _openUrl(String urlString) async {
    final uri = Uri.parse(urlString);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/terms');
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/privacy');
    _safetyRecognizer = TapGestureRecognizer()
      ..onTap = () => _openUrl('https://divine.video/safety');
    _ageAuthorizationRecognizer = TapGestureRecognizer()
      ..onTap = () => context.push(MinorAccountReviewScreen.pathFor());
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    _safetyRecognizer.dispose();
    _ageAuthorizationRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final linkStyle =
        VineTheme.bodySmallFont(
          color: context.vineColors.primaryText,
        ).copyWith(
          decoration: TextDecoration.underline,
          decorationColor: context.vineColors.accentPositive,
        );

    return RichText(
      textAlign: TextAlign.center,
      textScaler: MediaQuery.textScalerOf(context),
      text: TextSpan(
        style: VineTheme.bodySmallFont(color: context.vineColors.secondaryText),
        children: [
          TextSpan(text: context.l10n.authTermsPrefix),
          TextSpan(
            text: context.l10n.authTermsAgeAuthorizationCta,
            style: linkStyle,
            recognizer: _ageAuthorizationRecognizer,
          ),
          TextSpan(text: context.l10n.authTermsAfterAgeAuthorization),
          TextSpan(
            text: context.l10n.authTermsOfService,
            style: linkStyle,
            recognizer: _termsRecognizer,
          ),
          const TextSpan(text: ', '),
          TextSpan(
            text: context.l10n.authPrivacyPolicy,
            style: linkStyle,
            recognizer: _privacyRecognizer,
          ),
          TextSpan(text: context.l10n.authTermsAnd),
          TextSpan(
            text: context.l10n.authSafetyStandards,
            style: linkStyle,
            recognizer: _safetyRecognizer,
          ),
          const TextSpan(text: '.'),
          TextSpan(text: context.l10n.authTermsZeroToleranceNotice),
        ],
      ),
    );
  }
}
