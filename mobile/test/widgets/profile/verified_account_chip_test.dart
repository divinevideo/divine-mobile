// ABOUTME: Widget tests for interactive and informational verified-account chips.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/verified_account_chip.dart';
import 'package:profile_repository/profile_repository.dart';

const _hex64 =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group(VerifiedAccountChip, () {
    testWidgets(
      'renders the platform logo and handle alone for recognized platforms',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            VerifiedAccountChip(
              claim: const IdentityClaim(
                pubkey: _hex64,
                platform: 'github',
                identity: 'octocat',
                proof: 'abc',
              ),
              launcher: (_) async => true,
            ),
          ),
        );
        await tester.pump();

        expect(find.text('octocat'), findsOneWidget);
        expect(find.textContaining('github/'), findsNothing);

        final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
        expect(icon.icon, equals(DivineIconName.githubLogo));

        final semantics = tester.getSemantics(find.byType(VerifiedAccountChip));
        expect(semantics.label, equals('Verified GitHub account: octocat'));
        expect(
          semantics.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
      },
    );

    testWidgets('maps each supported platform to its own logo icon', (
      tester,
    ) async {
      const expected = <String, DivineIconName>{
        'github': DivineIconName.githubLogo,
        'twitter': DivineIconName.xLogo,
        'bluesky': DivineIconName.blueskyLogo,
        'mastodon': DivineIconName.mastodonLogo,
        'telegram': DivineIconName.telegramLogo,
        'discord': DivineIconName.discordLogo,
        'youtube': DivineIconName.youtubeLogo,
        'tiktok': DivineIconName.tiktokLogo,
        'instagram': DivineIconName.instagramLogoFill,
      };

      for (final entry in expected.entries) {
        await tester.pumpWidget(
          _wrap(
            VerifiedAccountChip(
              claim: IdentityClaim(
                pubkey: _hex64,
                platform: entry.key,
                identity: entry.key == 'mastodon'
                    ? 'fosstodon.org/@alice'
                    : 'alice',
                proof: 'abc',
              ),
              launcher: (_) async => true,
            ),
          ),
        );
        await tester.pump();

        final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
        expect(icon.icon, equals(entry.value), reason: entry.key);
      }
    });

    testWidgets('falls back to platform/identity for unrecognized platforms', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          VerifiedAccountChip(
            claim: const IdentityClaim(
              pubkey: _hex64,
              platform: 'customnet',
              identity: 'alice',
              proof: 'abc',
            ),
            launcher: (_) async => true,
          ),
        ),
      );
      await tester.pump();

      expect(find.text('customnet/alice'), findsOneWidget);
      expect(
        tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
        DivineIconName.globe,
      );
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('does not render a Confirmed checkmark on the chip', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          VerifiedAccountChip(
            claim: const IdentityClaim(
              pubkey: _hex64,
              platform: 'twitter',
              identity: 'alice',
              proof: 'abc',
            ),
            launcher: (_) async => true,
          ),
        ),
      );
      await tester.pump();

      final icons = tester
          .widgetList<DivineIcon>(find.byType(DivineIcon))
          .map((w) => w.icon)
          .toList();
      expect(icons, equals([DivineIconName.xLogo]));
      expect(icons, isNot(contains(DivineIconName.sealCheckFill)));
      expect(icons, isNot(contains(DivineIconName.checkCircle)));
    });

    testWidgets('taps launch a github URL for github claims', (tester) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          VerifiedAccountChip(
            claim: const IdentityClaim(
              pubkey: _hex64,
              platform: 'github',
              identity: 'octocat',
              proof: 'abc',
            ),
            launcher: (uri) async {
              launched = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(launched.toString(), equals('https://github.com/octocat'));
    });

    testWidgets('mastodon claims launch the public profile', (
      tester,
    ) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          VerifiedAccountChip(
            claim: const IdentityClaim(
              pubkey: _hex64,
              platform: 'mastodon',
              identity: 'fosstodon.org/@alice',
              proof: 'abc',
            ),
            launcher: (uri) async {
              launched = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(launched, Uri.parse('https://fosstodon.org/@alice'));
    });

    testWidgets('youtube channel claims launch the channel profile', (
      tester,
    ) async {
      Uri? launched;
      await tester.pumpWidget(
        _wrap(
          VerifiedAccountChip(
            claim: const IdentityClaim(
              pubkey: _hex64,
              platform: 'youtube',
              identity: 'UC_x5XG1OV2P6uZZ5FSM9Ttw',
              proof: 'abc',
            ),
            launcher: (uri) async {
              launched = uri;
              return true;
            },
          ),
        ),
      );
      await tester.tap(find.byType(InkWell));
      await tester.pumpAndSettle();
      expect(
        launched,
        Uri.parse(
          'https://www.youtube.com/channel/UC_x5XG1OV2P6uZZ5FSM9Ttw',
        ),
      );
    });

    testWidgets(
      'discord claims show the Discord logo and handle without interactivity',
      (tester) async {
        var launches = 0;
        await tester.pumpWidget(
          _wrap(
            VerifiedAccountChip(
              claim: const IdentityClaim(
                pubkey: _hex64,
                platform: 'discord',
                identity: 'alice',
                proof: 'abc',
              ),
              launcher: (_) async {
                launches++;
                return true;
              },
            ),
          ),
        );

        expect(find.text('alice'), findsOneWidget);
        expect(find.byType(InkWell), findsNothing);
        final icon = tester.widget<DivineIcon>(find.byType(DivineIcon));
        expect(icon.icon, equals(DivineIconName.discordLogo));

        final semantics = tester.getSemantics(find.byType(VerifiedAccountChip));
        expect(semantics.label, equals('Verified Discord account: alice'));
        expect(
          semantics.getSemanticsData().hasAction(SemanticsAction.tap),
          isFalse,
        );
        expect(launches, isZero);
      },
    );

    testWidgets(
      'shows error snackbar when launcher returns false or throws',
      (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          _wrap(
            VerifiedAccountChip(
              claim: const IdentityClaim(
                pubkey: _hex64,
                platform: 'github',
                identity: 'octocat',
                proof: 'abc',
              ),
              launcher: (_) async => false,
            ),
          ),
        );
        await tester.tap(find.byType(InkWell));
        await tester.pumpAndSettle();
        expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);

        await tester.pumpWidget(
          _wrap(
            VerifiedAccountChip(
              claim: const IdentityClaim(
                pubkey: _hex64,
                platform: 'github',
                identity: 'octocat',
                proof: 'abc',
              ),
              launcher: (_) async => throw Exception('launch failed'),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(InkWell));
        await tester.pumpAndSettle();
        expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
      },
    );
  });
}
