// ABOUTME: Widget tests for the confirmation detail sheet opened from the
// ABOUTME: clickable Confirmed checkmark on a profile header.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/confirmed_profile_checkmark.dart';
import 'package:openvine/widgets/profile/profile_confirmation_sheet.dart';
import 'package:profile_repository/profile_repository.dart';

const _hex64 =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Widget _wrap(Widget child) => ProviderScope(
  child: MaterialApp(
    theme: VineTheme.theme,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(ConfirmedProfileCheckmark, () {
    testWidgets('renders the Divine Green seal-check icon', (tester) async {
      await tester.pumpWidget(
        _wrap(const ConfirmedProfileCheckmark()),
      );

      final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
      expect(icon.icon, DivineIconName.sealCheckFill);
      expect(
        icon.color,
        tester.element(find.byType(DivineIcon)).vineColors.accentPositive,
      );
    });
  });

  group(ProfileConfirmationSheetContent, () {
    testWidgets(
      'lists each verified external account with icon, label, handle, and '
      'account-control disclaimer',
      (tester) async {
        final launched = <Uri>[];
        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: ProfileConfirmationSheetContent(
                claims: const [
                  IdentityClaim(
                    pubkey: _hex64,
                    platform: 'github',
                    identity: 'octocat',
                    proof: 'gist123',
                  ),
                  IdentityClaim(
                    pubkey: _hex64,
                    platform: 'bluesky',
                    identity: 'example.bsky.social',
                    proof: 'oauth',
                  ),
                  IdentityClaim(
                    pubkey: _hex64,
                    platform: 'discord',
                    identity: 'example_user',
                    proof: 'msg123',
                  ),
                ],
                launcher: (uri) async {
                  launched.add(uri);
                  return true;
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.profileConfirmedSheetSubtitle), findsOneWidget);
        expect(
          find.text(l10n.profileConfirmedAccountControlDisclaimer),
          findsOneWidget,
        );

        // Platform labels and handles appear for every account.
        expect(find.text('GitHub'), findsOneWidget);
        expect(find.text('octocat'), findsOneWidget);
        expect(find.text('Bluesky'), findsOneWidget);
        expect(find.text('example.bsky.social'), findsOneWidget);
        expect(find.text('Discord'), findsOneWidget);
        expect(find.text('example_user'), findsOneWidget);

        // Platform icons render for each claim.
        final icons = tester
            .widgetList<DivineIcon>(find.byType(DivineIcon))
            .map((icon) => icon.icon)
            .toList();
        expect(
          icons,
          containsAll([
            DivineIconName.sealCheckFill,
            DivineIconName.githubLogo,
            DivineIconName.blueskyLogo,
            DivineIconName.discordLogo,
            DivineIconName.info,
          ]),
        );

        // Linkable accounts (GitHub, Bluesky) have external arrows and launch
        // their public profile URLs; Discord has no public URL so stays plain.
        expect(
          icons.where((icon) => icon == DivineIconName.arrowUpRight),
          hasLength(2),
        );
        expect(
          find.ancestor(
            of: find.text('octocat'),
            matching: find.byType(InkWell),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.text('example.bsky.social'),
            matching: find.byType(InkWell),
          ),
          findsOneWidget,
        );
        expect(
          find.ancestor(
            of: find.text('example_user'),
            matching: find.byType(InkWell),
          ),
          findsNothing,
        );

        await tester.tap(find.text('octocat'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('example.bsky.social'));
        await tester.pumpAndSettle();

        expect(launched, [
          Uri.parse('https://github.com/octocat'),
          Uri.parse('https://bsky.app/profile/example.bsky.social'),
        ]);
      },
    );

    testWidgets(
      'preserves tap semantics on linkable rows and omits them on Discord',
      (tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            _wrap(
              SingleChildScrollView(
                child: ProfileConfirmationSheetContent(
                  claims: const [
                    IdentityClaim(
                      pubkey: _hex64,
                      platform: 'twitter',
                      identity: 'example',
                      proof: 'oauth',
                    ),
                    IdentityClaim(
                      pubkey: _hex64,
                      platform: 'discord',
                      identity: 'example_disc',
                      proof: 'msg',
                    ),
                  ],
                  launcher: (_) async => true,
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final xNode = tester.getSemantics(
            find.bySemanticsLabel(
              l10n.profileConfirmedAccountOpenSemanticLabel(
                'Twitter / X',
                'example',
              ),
            ),
          );
          expect(
            xNode.getSemanticsData().hasAction(SemanticsAction.tap),
            isTrue,
          );

          final discordNode = tester.getSemantics(
            find.bySemanticsLabel(
              l10n.verifiedAccountChipSemanticLabel('Discord', 'example_disc'),
            ),
          );
          expect(
            discordNode.getSemanticsData().hasAction(SemanticsAction.tap),
            isFalse,
          );
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    for (final isOwnProfile in [true, false]) {
      testWidgets('purchase action on own profile: $isOwnProfile', (
        tester,
      ) async {
        var openedPurchase = false;
        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showProfileConfirmationSheet(
                  context,
                  claims: const [
                    IdentityClaim(
                      pubkey: _hex64,
                      platform: 'github',
                      identity: 'octocat',
                      proof: 'gist123',
                    ),
                  ],
                  isOwnProfile: isOwnProfile,
                  onGetConfirmation: () => openedPurchase = true,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        final purchase = find.text(l10n.verifyGetConfirmation);
        if (isOwnProfile) {
          expect(purchase, findsNothing);
          return;
        }
        await tester.tap(purchase);
        await tester.pumpAndSettle();
        expect(openedPurchase, isTrue);
        expect(find.byType(ProfileConfirmationSheetContent), findsNothing);
      });
    }

    testWidgets('showProfileConfirmationSheet opens and closes cleanly', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showProfileConfirmationSheet(
                context,
                claims: const [
                  IdentityClaim(
                    pubkey: _hex64,
                    platform: 'github',
                    identity: 'octocat',
                    proof: 'gist123',
                  ),
                ],
                launcher: (_) async => true,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileConfirmedBadgeTitle), findsOneWidget);
      expect(find.text(l10n.verifyGetConfirmation), findsNothing);
      expect(find.text('octocat'), findsOneWidget);
      expect(
        find.text(l10n.profileConfirmedAccountControlDisclaimer),
        findsOneWidget,
      );

      await tester.tap(find.text(l10n.commonClose));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.profileConfirmedAccountControlDisclaimer),
        findsNothing,
      );
    });

    testWidgets(
      'shows inline error inside open modal sheet when external launcher '
      'returns false or throws, and clears on subsequent success',
      (tester) async {
        var behavior = 'false';

        await tester.pumpWidget(
          _wrap(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => showProfileConfirmationSheet(
                  context,
                  claims: const [
                    IdentityClaim(
                      pubkey: _hex64,
                      platform: 'github',
                      identity: 'octocat',
                      proof: 'gist123',
                    ),
                  ],
                  launcher: (_) async {
                    if (behavior == 'throw') {
                      throw Exception('boom');
                    }
                    return behavior == 'true';
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        // Launcher returns false: inline error renders inside the modal sheet,
        // not behind it in a background SnackBar.
        await tester.tap(find.text('octocat'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ProfileConfirmationSheetContent),
            matching: find.text(l10n.profileCouldNotOpenWebsite),
          ),
          findsOneWidget,
        );
        expect(find.byType(SnackBar), findsNothing);

        // Subsequent successful tap clears the inline error.
        behavior = 'true';
        await tester.tap(find.text('octocat'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.profileCouldNotOpenWebsite), findsNothing);

        // Launcher throws: inline error reappears inside the modal sheet.
        behavior = 'throw';
        await tester.tap(find.text('octocat'));
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: find.byType(ProfileConfirmationSheetContent),
            matching: find.text(l10n.profileCouldNotOpenWebsite),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders cleanly in light mode without theme fallback and places Close '
      'on the logical end (left side) in RTL',
      (tester) async {
        VineThemeColors.debugFallbackCount = 0;
        addTearDown(() => VineThemeColors.debugFallbackCount = 0);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              theme: VineTheme.lightTheme,
              locale: const Locale('ar'),
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: SingleChildScrollView(
                  child: ProfileConfirmationSheetContent(
                    claims: [
                      IdentityClaim(
                        pubkey: _hex64,
                        platform: 'github',
                        identity: 'octocat',
                        proof: 'gist123',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(VineThemeColors.debugFallbackCount, isZero);
        final sheetCenter = tester.getCenter(
          find.byType(ProfileConfirmationSheetContent),
        );
        final closeCenter = tester.getCenter(find.byType(DivineButton));
        expect(closeCenter.dx, lessThan(sheetCenter.dx));
      },
    );
  });
}
