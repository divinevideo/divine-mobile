// ABOUTME: Widget tests for CameraTipsTutorialCredit: the one-line music
// ABOUTME: credit, its sheet with creator and license, and their links.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_tutorial_credit.dart';

final _credit = TutorialCredit(
  'Elevator Music – YellowTree via Freesound …',
  work: 'Elevator Music',
  author: 'YellowTree',
  source: (
    name: 'Freesound',
    url: Uri.parse('https://freesound.org/people/YellowTree/sounds/686020/'),
  ),
  license: (
    name: 'CC BY 4.0',
    url: Uri.parse('https://creativecommons.org/licenses/by/4.0/'),
  ),
  isEdited: true,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget buildCredit(TutorialCredit credit) => MaterialApp(
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(
        child: CameraTipsTutorialCredit(credit: credit),
      ),
    ),
  );

  Finder creditLine() => find.bySemanticsLabel(
    l10n.cameraTipsCreditMusicLabel('Elevator Music', 'YellowTree'),
  );

  group(CameraTipsTutorialCredit, () {
    group('renders', () {
      testWidgets('the work, its author and the license on one line', (
        tester,
      ) async {
        await tester.pumpWidget(buildCredit(_credit));

        expect(
          find.text('Elevator Music · YellowTree · CC BY 4.0'),
          findsOneWidget,
        );
        expect(find.text(l10n.cameraTipsCreditCreatorLabel), findsNothing);
        expect(
          tester.getSemantics(creditLine()),
          isSemantics(isButton: true, hasTapAction: true),
        );
      });

      testWidgets('a credit of another shape as written', (tester) async {
        await tester.pumpWidget(
          buildCredit(const TutorialCredit('Music by a friend')),
        );

        expect(find.text('Music by a friend'), findsOneWidget);
        expect(creditLine(), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('a tap opens the creator, the license and the edit note', (
        tester,
      ) async {
        await tester.pumpWidget(buildCredit(_credit));

        await tester.tap(creditLine());
        await tester.pumpAndSettle();

        expect(find.text('Elevator Music'), findsOneWidget);
        expect(find.text(l10n.cameraTipsCreditCreatorLabel), findsOneWidget);
        expect(
          find.text(
            l10n.cameraTipsCreditCreatorOnSource('YellowTree', 'Freesound'),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.cameraTipsCreditLicenseLabel), findsOneWidget);
        expect(find.text('CC BY 4.0'), findsOneWidget);
        expect(find.text(l10n.cameraTipsCreditEdited), findsOneWidget);
      });

      testWidgets('the license asks before leaving for its deed', (
        tester,
      ) async {
        await tester.pumpWidget(buildCredit(_credit));
        await tester.tap(creditLine());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.cameraTipsCreditLicenseLabel));
        await tester.pumpAndSettle();

        expect(
          find.text(
            l10n.messageExternalLinkDialogBody(
              'https://creativecommons.org/licenses/by/4.0/',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('shows the creator without a source as plain text', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildCredit(
            const TutorialCredit(
              'Elevator Music – YellowTree, CC BY 4.0',
              work: 'Elevator Music',
              author: 'YellowTree',
              license: (name: 'CC BY 4.0', url: null),
            ),
          ),
        );
        await tester.tap(creditLine());
        await tester.pumpAndSettle();

        await tester.tap(find.text('YellowTree'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.messageExternalLinkDialogTitle), findsNothing);
        expect(find.text(l10n.cameraTipsCreditEdited), findsNothing);
      });
    });
  });
}
