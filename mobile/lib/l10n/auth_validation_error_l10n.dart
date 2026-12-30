// ABOUTME: Maps auth field validation errors to localized strings.
// ABOUTME: State stores the reason; the UI layer localizes for display.

import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/validators.dart';

/// User-facing wording for a field that failed validation, or null for a field
/// that did not.
extension AuthValidationErrorL10n on AppLocalizations {
  String? emailValidationMessage(EmailValidationError? error) =>
      switch (error) {
        EmailValidationError.missing => authEmailRequired,
        EmailValidationError.invalid => authEmailInvalid,
        null => null,
      };

  String? passwordValidationMessage(PasswordValidationError? error) =>
      switch (error) {
        PasswordValidationError.missing => authPasswordRequired,
        PasswordValidationError.tooShort => authPasswordTooShort,
        null => null,
      };

  String? confirmPasswordValidationMessage(
    ConfirmPasswordValidationError? error,
  ) => switch (error) {
    ConfirmPasswordValidationError.missing => authConfirmPasswordRequired,
    ConfirmPasswordValidationError.mismatch => authPasswordsDoNotMatch,
    null => null,
  };
}
