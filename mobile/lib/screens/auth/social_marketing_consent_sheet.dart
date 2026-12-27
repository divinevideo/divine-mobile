// ABOUTME: Post-signup modal sheet asking brand-new Google/Apple accounts
// ABOUTME: whether they want Divine email updates before entering the app.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/social_sign_in/social_sign_in_cubit.dart';
import 'package:openvine/l10n/l10n.dart';

/// One-tap email marketing consent prompt shown after a brand-new Google or
/// Apple account is created via one-tap sign-in.
///
/// Offers an explicit opt-in and an explicit decline. Dismissing without
/// choosing leaves the account in `never_asked` and completes sign-in.
class SocialMarketingConsentSheet extends StatelessWidget {
  @visibleForTesting
  const SocialMarketingConsentSheet({super.key});

  /// Shows the consent sheet over [context]'s screen, sharing its [cubit].
  static Future<void> show(
    BuildContext context,
    SocialSignInCubit cubit,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.vineColors.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const SocialMarketingConsentSheet(),
      ),
    );
    // If the sheet was swiped/dismissed before choosing, finish sign-in
    // without recording an answer.
    if (!cubit.isClosed && cubit.state.needsMarketingConsent) {
      await cubit.skipMarketingConsent();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<SocialSignInCubit>().state;
    final isSubmitting =
        state.status == SocialSignInStatus.submittingMarketingConsent;

    return BlocListener<SocialSignInCubit, SocialSignInState>(
      listenWhen: (previous, current) =>
          previous.needsMarketingConsent && !current.needsMarketingConsent,
      listener: (context, _) {
        final route = ModalRoute.of(context);
        if (route != null && route.isCurrent) Navigator.of(context).pop();
      },
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            20,
            24,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.vineColors.onSurfaceMuted.withValues(
                      alpha: 0.4,
                    ),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  l10n.authSocialMarketingConsentTitle,
                  style: VineTheme.headlineSmallFont(
                    color: context.vineColors.primaryText,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                l10n.authSocialMarketingConsentBody,
                style: VineTheme.bodyLargeFont(
                  color: context.vineColors.secondaryText,
                ),
              ),
              const SizedBox(height: 24),
              DivineButton(
                label: l10n.authSocialMarketingConsentOptIn,
                expanded: true,
                isLoading: isSubmitting,
                onPressed: isSubmitting
                    ? null
                    : () => context
                          .read<SocialSignInCubit>()
                          .submitMarketingConsent(true),
              ),
              const SizedBox(height: 12),
              DivineButton(
                label: l10n.authSocialMarketingConsentDecline,
                type: DivineButtonType.secondary,
                expanded: true,
                onPressed: isSubmitting
                    ? null
                    : () => context
                          .read<SocialSignInCubit>()
                          .submitMarketingConsent(false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
