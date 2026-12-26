import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:profile_repository/profile_repository.dart';

void main() {
  group('profile setup username copy', () {
    final exampleUsername = RegExp(
      r"[\p{L}\p{M}\p{N}._'’-]+(?=\.divine\.video)",
      unicode: true,
    );

    for (final locale in AppLocalizations.supportedLocales) {
      group('in $locale', () {
        final l10n = lookupAppLocalizations(locale);

        test('hint and error name a-z as the allowed letters', () {
          expect(l10n.profileSetupUsernameHelper, contains('a-z'));
          expect(l10n.profileSetupUsernameInvalidFormat, contains('a-z'));
        });

        test('hint names the Display Name field by its label', () {
          expect(
            l10n.profileSetupUsernameHelper,
            contains(l10n.profileSetupDisplayNameLabel),
          );
        });

        test('hint shows an example username the app accepts', () {
          final hint = l10n.profileSetupUsernameHelper;
          final example = exampleUsername.firstMatch(hint)?[0] ?? '';

          expect(
            validateDivineUsername(example),
            isA<DivineUsernameValid>(),
            reason: '"$example" in "$hint"',
          );
        });

        test('About Nostr calls the address NIP-05', () {
          expect(l10n.nostrInfoUsernameLabel, contains('NIP-05'));
        });

        test('row caption spells out the divine.video domain', () {
          expect(l10n.profileSetupUseOwnNip05Helper, contains('divine.video'));
        });
      });
    }
  });
}
