// ABOUTME: Widget tests for ConfirmedProfileCheckmark and
// ABOUTME: showProfileConfirmationSheet (how a confirmed profile is verified).

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/confirmed_profile_checkmark.dart';
import 'package:openvine/widgets/profile/profile_confirmation_sheet.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/l10n.dart';

const _hex64 =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

const _githubClaim = IdentityClaim(
  pubkey: _hex64,
  platform: 'github',
  identity: 'octocat',
  proof: 'gist123',
);

const _twitterClaim = IdentityClaim(
  pubkey: _hex64,
  platform: 'twitter',
  identity: 'alice',
  proof: 'tweet456',
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(ConfirmedProfileCheckmark, () {
    testWidgets('renders the Divine Green seal-check icon', (tester) async {
      await tester.pumpWidget(
        buildLocalizedWidget(const ConfirmedProfileCheckmark()),
      );

      final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
      expect(icon.icon, DivineIconName.sealCheckFill);
      expect(
        icon.color,
        tester.element(find.byType(DivineIcon)).vineColors.accentPositive,
      );
    });
  });

  group('showProfileConfirmationSheet', () {
    Future<void> openSheet(
      WidgetTester tester, {
      required List<IdentityClaim> claims,
      required bool isOwnProfile,
      bool showGetConfirmationCta = false,
      VoidCallback? onGetConfirmation,
      Future<bool> Function(Uri)? launcher,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          child: buildLocalizedWidget(
            Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => showProfileConfirmationSheet(
                    context,
                    claims: claims,
                    isOwnProfile: isOwnProfile,
                    onGetConfirmation: showGetConfirmationCta
                        ? onGetConfirmation
                        : null,
                    launcher: launcher ?? (_) async => true,
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'shows verified external accounts and launches profile URL on tap',
      (tester) async {
        final launched = <Uri>[];
        final semantics = tester.ensureSemantics();
        try {
          await openSheet(
            tester,
            claims: const [_githubClaim, _twitterClaim],
            isOwnProfile: false,
            launcher: (uri) async {
              launched.add(uri);
              return true;
            },
          );

          expect(find.text(l10n.profileConfirmedBadgeTitle), findsOneWidget);
          expect(
            find.text(l10n.profileConfirmedAccountControlDisclaimer),
            findsOneWidget,
          );
          expect(find.text('GitHub'), findsOneWidget);
          expect(find.text('octocat'), findsOneWidget);
          expect(find.text('Twitter / X'), findsOneWidget);
          expect(find.text('alice'), findsOneWidget);

          final githubSemantics = tester.getSemantics(
            find.bySemanticsLabel(
              l10n.profileConfirmedAccountOpenSemanticLabel(
                'GitHub',
                'octocat',
              ),
            ),
          );
          expect(
            githubSemantics.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          await tester.tap(find.text('octocat'));
          await tester.pump();
          expect(launched, [Uri.parse('https://github.com/octocat')]);
        } finally {
          semantics.dispose();
        }
      },
    );

    testWidgets(
      'shows Get Divine Confirmation CTA on another profile when enabled',
      (tester) async {
        var ctaTapped = false;
        await openSheet(
          tester,
          claims: const [_githubClaim],
          isOwnProfile: false,
          showGetConfirmationCta: true,
          onGetConfirmation: () => ctaTapped = true,
        );

        final cta = find.text(l10n.verifyGetConfirmation);
        expect(cta, findsOneWidget);
        await tester.tap(cta);
        await tester.pumpAndSettle();
        expect(ctaTapped, isTrue);
      },
    );

    testWidgets('hides Get Divine Confirmation CTA on own profile', (
      tester,
    ) async {
      await openSheet(
        tester,
        claims: const [_githubClaim],
        isOwnProfile: true,
        showGetConfirmationCta: true,
        onGetConfirmation: () {},
      );

      expect(find.text(l10n.verifyGetConfirmation), findsNothing);
    });

    testWidgets('handles launcher failures without throwing uncaught errors', (
      tester,
    ) async {
      await openSheet(
        tester,
        claims: const [_githubClaim],
        isOwnProfile: false,
        launcher: (_) async => throw StateError('no browser'),
      );

      await tester.tap(find.text('octocat'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
