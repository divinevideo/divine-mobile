// ABOUTME: Maps the sign-in and sign-up form's error reasons to localized strings.
// ABOUTME: State stores the reason; the UI layer localizes for display.

import 'package:openvine/blocs/divine_auth/divine_auth_cubit.dart';
import 'package:openvine/l10n/l10n.dart';

/// User-facing wording for the auth form's error reasons.
extension AuthFormErrorL10n on AppLocalizations {
  String authFormErrorMessage(AuthFormError error) => switch (error) {
    AuthFormError.emailAlreadyRegistered =>
      authVerificationEmailAlreadyRegistered,
    AuthFormError.invalidEmail => authSignInErrorInvalidEmail,
    AuthFormError.weakPassword => authPasswordTooWeak,
    AuthFormError.rateLimited => accountCredentialsRateLimited,
    AuthFormError.network => authSignInErrorNetwork,
    AuthFormError.confirmationPending => authRegistrationComplete,
    AuthFormError.signInIncomplete => authSignInFailed,
    AuthFormError.unknown => authSignInErrorGeneric,
  };
}
