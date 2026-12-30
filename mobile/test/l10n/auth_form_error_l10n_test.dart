// ABOUTME: Tests the auth form's error reason -> localized-string mapping.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/divine_auth/divine_auth_cubit.dart';
import 'package:openvine/l10n/auth_form_error_l10n.dart';
import 'package:openvine/l10n/l10n.dart';

void main() {
  group('AuthFormErrorL10n', () {
    final english = lookupAppLocalizations(const Locale('en'));

    test('gives every reason the message that explains it', () {
      expect(
        {
          for (final error in AuthFormError.values)
            error: english.authFormErrorMessage(error),
        },
        equals({
          AuthFormError.emailAlreadyRegistered:
              english.authVerificationEmailAlreadyRegistered,
          AuthFormError.invalidEmail: english.authSignInErrorInvalidEmail,
          AuthFormError.weakPassword: english.authPasswordTooWeak,
          AuthFormError.rateLimited: english.accountCredentialsRateLimited,
          AuthFormError.network: english.authSignInErrorNetwork,
          AuthFormError.confirmationPending: english.authRegistrationComplete,
          AuthFormError.signInIncomplete: english.authSignInFailed,
          AuthFormError.unknown: english.authSignInErrorGeneric,
        }),
      );
    });

    test('is translated in every other language', () {
      for (final locale in AppLocalizations.supportedLocales) {
        if (locale.languageCode == 'en') continue;
        final l10n = lookupAppLocalizations(locale);
        for (final error in AuthFormError.values) {
          expect(
            l10n.authFormErrorMessage(error),
            allOf(isNotEmpty, isNot(english.authFormErrorMessage(error))),
            reason: '${error.name} in $locale',
          );
        }
      }
    });
  });
}
