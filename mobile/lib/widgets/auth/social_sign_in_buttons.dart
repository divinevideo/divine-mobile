// ABOUTME: "Continue with Apple / Google" buttons for the welcome screen, and
// ABOUTME: the scope that provides their SocialSignInCubit and failure snackbar.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:keycast_flutter/keycast_flutter.dart' show SocialProvider;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';
import 'package:openvine/screens/auth/social_mailbox_code_screen.dart';
import 'package:openvine/screens/auth/social_marketing_consent_sheet.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/auth/auth_terms_notice.dart';
import 'package:unified_logger/unified_logger.dart';

/// The order of the sign-in buttons on [platform]: Apple first on iOS, as
/// Apple's guidelines show it, and Google first on Android, where it is the
/// platform's own account.
List<SocialProvider> socialProviderOrderFor(TargetPlatform platform) =>
    platform == TargetPlatform.iOS
    ? const [SocialProvider.apple, SocialProvider.google]
    : const [SocialProvider.google, SocialProvider.apple];

/// Lines a button label may take before it is cut. The screens these buttons
/// sit on scroll, so this only has to be enough for the longest label at the
/// largest text size on a small phone.
const int _maxLabelLines = 5;

/// Provides the [SocialSignInCubit] that [SocialSignInButtons] read, and
/// opens [SocialMailboxCodeScreen] when Keycast asks for an emailed code.
class SocialSignInScope extends ConsumerWidget {
  const SocialSignInScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.watch(socialSignInRepositoryProvider);
    final hosted = ref.watch(hostedSignInRepositoryProvider);
    final authService = ref.watch(authServiceProvider);
    final analyticsTracker = ref.watch(authAnalyticsTrackerProvider);
    return BlocProvider(
      key: ValueKey((repository, hosted, authService, analyticsTracker)),
      create: (_) {
        final cubit = SocialSignInCubit(
          repository: repository,
          hostedRepository: hosted,
          authService: authService,
          displayOrder: socialProviderOrderFor(defaultTargetPlatform),
          analyticsTracker: analyticsTracker,
        );
        runDetached(
          cubit.confirmProviders(),
          'confirm social sign-in providers',
          logName: 'SocialSignInScope',
          category: LogCategory.auth,
        );
        return cubit;
      },
      child: MultiBlocListener(
        listeners: [
          BlocListener<SocialSignInCubit, SocialSignInState>(
            listenWhen: (previous, current) =>
                current.needsMailboxCode && !previous.needsMailboxCode,
            listener: (context, _) => runDetached(
              SocialMailboxCodeScreen.show(
                context,
                context.read<SocialSignInCubit>(),
              ),
              'show social sign-in code screen',
              logName: 'SocialSignInScope',
              category: LogCategory.auth,
            ),
          ),
          BlocListener<SocialSignInCubit, SocialSignInState>(
            listenWhen: (previous, current) =>
                current.needsMarketingConsent &&
                !previous.needsMarketingConsent,
            listener: (context, _) => runDetached(
              SocialMarketingConsentSheet.show(
                context,
                context.read<SocialSignInCubit>(),
              ),
              'show social marketing consent sheet',
              logName: 'SocialSignInScope',
              category: LogCategory.auth,
            ),
          ),
        ],
        child: SocialSignInFailureListener(child: child),
      ),
    );
  }
}

/// Shows a snackbar when a Google or Apple sign-in fails.
///
/// Lives in [SocialSignInScope] rather than in [SocialSignInButtons], which
/// the welcome screen hides while the app signs in, so a failure reported
/// after that point still reaches the person.
class SocialSignInFailureListener extends StatelessWidget {
  const SocialSignInFailureListener({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<SocialSignInCubit, SocialSignInState>(
      listenWhen: (previous, current) =>
          current.status == SocialSignInStatus.failed &&
          previous.status != SocialSignInStatus.failed,
      listener: (context, state) {
        final reason = state.failureReason;
        if (reason == null) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(socialSignInFailureMessage(context.l10n, reason)),
            backgroundColor: VineTheme.error,
          ),
        );
      },
      child: child,
    );
  }
}

/// One full-width button per provider this device offers, followed by the
/// same gap the welcome screen leaves between its buttons. Renders nothing
/// when no provider is offered.
class SocialSignInButtons extends ConsumerWidget {
  const SocialSignInButtons({
    this.enabled = true,
    this.showTerms = false,
    super.key,
  });

  /// The welcome screen already shows the notice above all its actions.
  final bool showTerms;

  /// False while another sign-in on the screen is running, such as signing
  /// back in to a saved account.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hosted = context.read<SocialSignInCubit>().offersHostedSignIn;
    final hasTikTok =
        hosted && (ref.watch(hostedTikTokAvailableProvider).value ?? false);
    final showHosted = hosted && (kIsWeb || hasTikTok);
    return BlocBuilder<SocialSignInCubit, SocialSignInState>(
      builder: (context, state) {
        final cubit = context.read<SocialSignInCubit>();
        if (!showHosted && state.availableProviders.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            spacing: 12,
            children: [
              if (showTerms) const AuthTermsNotice(),
              for (final provider in state.availableProviders)
                _ProviderButton(
                  provider: provider,
                  isLoading: state.isBusy && state.activeProvider == provider,
                  enabled: enabled && !state.isBusy,
                ),
              if (showHosted)
                DivineButton(
                  expanded: true,
                  maxLines: _maxLabelLines,
                  type: .outline,
                  label: hasTikTok
                      ? context.l10n.authHostedOptions
                      : context.l10n.authContinueWithGoogleOrApple,
                  semanticIdentifier: SemanticIds.authHostedSignInButton,
                  isLoading: state.isBusy && state.activeProvider == null,
                  onPressed: enabled && !state.isBusy
                      ? cubit.signInHosted
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.provider,
    required this.isLoading,
    required this.enabled,
  });

  final SocialProvider provider;
  final bool isLoading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Both use the quiet outlined style, so the green "create account"
    // button stays in front. Apple's custom-button rules allow it as long as
    // the logo and title are pure white or black, which is what `contrast`
    // adds; Google's G keeps its own colours.
    final (label, icon, type, semanticIdentifier) = switch (provider) {
      SocialProvider.apple => (
        l10n.authContinueWithApple,
        DivineIconName.appleSignIn,
        DivineButtonType.contrast,
        SemanticIds.authContinueWithAppleButton,
      ),
      SocialProvider.google => (
        l10n.authContinueWithGoogle,
        DivineIconName.googleSignIn,
        DivineButtonType.outline,
        SemanticIds.authContinueWithGoogleButton,
      ),
    };
    return DivineButton(
      label: label,
      type: type,
      expanded: true,
      maxLines: _maxLabelLines,
      leadingIcon: icon,
      tintLeadingIcon: provider != SocialProvider.google,
      isLoading: isLoading,
      semanticIdentifier: semanticIdentifier,
      onPressed: enabled
          ? () => context.read<SocialSignInCubit>().signIn(provider)
          : null,
    );
  }
}

/// Localized copy for a failed Google or Apple sign-in.
String socialSignInFailureMessage(
  AppLocalizations l10n,
  SocialSignInFailureReason reason,
) => switch (reason) {
  SocialSignInFailureReason.unavailable => l10n.authSocialSignInUnavailable,
  SocialSignInFailureReason.accountLinkRequired =>
    l10n.authSocialSignInAccountLinkRequired,
  SocialSignInFailureReason.emailMissing => l10n.authSocialSignInEmailMissing,
  SocialSignInFailureReason.emailNotVerified =>
    l10n.authSocialSignInEmailNotVerified,
  SocialSignInFailureReason.rateLimited => l10n.accountCredentialsRateLimited,
  SocialSignInFailureReason.network => l10n.authSignInErrorNetwork,
  SocialSignInFailureReason.accountCleanupFailed =>
    l10n.authAccountCleanupFailed,
  SocialSignInFailureReason.failed => l10n.authSignInErrorGeneric,
};
