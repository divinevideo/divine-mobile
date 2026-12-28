// ABOUTME: Widget tests for VerifiedAccountsRow — empty, heading, and multi-chip rendering.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/verified_account_chip.dart';
import 'package:openvine/widgets/profile/verified_accounts_row.dart';
import 'package:profile_repository/profile_repository.dart';

const _hex64 =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(VerifiedAccountsRow, () {
    testWidgets('renders no chips or heading when claims is empty', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(const VerifiedAccountsRow(claims: [], showHeading: true)),
      );
      await tester.pump();
      expect(find.byType(VerifiedAccountChip), findsNothing);
      expect(find.text(l10n.profileLinkedAccountsHeading), findsNothing);
    });

    testWidgets('renders one chip per claim without heading by default', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const VerifiedAccountsRow(
            claims: [
              IdentityClaim(
                pubkey: _hex64,
                platform: 'github',
                identity: 'octocat',
                proof: 'abc',
              ),
              IdentityClaim(
                pubkey: _hex64,
                platform: 'twitter',
                identity: 'example',
                proof: 'def',
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(VerifiedAccountChip), findsNWidgets(2));
      expect(find.text(l10n.profileLinkedAccountsHeading), findsNothing);
    });

    testWidgets('renders Linked accounts heading when showHeading is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const VerifiedAccountsRow(
            claims: [
              IdentityClaim(
                pubkey: _hex64,
                platform: 'github',
                identity: 'octocat',
                proof: 'abc',
              ),
            ],
            showHeading: true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text(l10n.profileLinkedAccountsHeading), findsOneWidget);
      expect(find.byType(VerifiedAccountChip), findsOneWidget);
    });

    testWidgets('does not add inset or centering unless requested', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 320,
            child: VerifiedAccountsRow(
              claims: [
                IdentityClaim(
                  pubkey: _hex64,
                  platform: 'github',
                  identity: 'octocat',
                  proof: 'abc',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final rowLeft = tester.getTopLeft(find.byType(VerifiedAccountsRow)).dx;
      final chipLeft = tester.getTopLeft(find.byType(VerifiedAccountChip)).dx;
      expect(chipLeft, rowLeft);
    });

    testWidgets('can center and inset the profile-header row', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const SizedBox(
            width: 320,
            child: VerifiedAccountsRow(
              claims: [
                IdentityClaim(
                  pubkey: _hex64,
                  platform: 'github',
                  identity: 'octocat',
                  proof: 'abc',
                ),
              ],
              padding: EdgeInsets.symmetric(horizontal: 16),
              center: true,
              showHeading: true,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text(l10n.profileLinkedAccountsHeading), findsOneWidget);
      final scroll = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
      );
      expect(scroll.padding, const EdgeInsets.symmetric(horizontal: 16));
      expect(
        find.ancestor(
          of: find.byType(SingleChildScrollView),
          matching: find.byType(Center),
        ),
        findsWidgets,
      );
    });
  });
}
