// ABOUTME: Tests the message for a save refused because relays stayed silent:
// ABOUTME: which relays it names, and when it offers the relay list.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/widgets/relay_gap_message.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('relayGapText', () {
    test('names every relay that did not answer, without its scheme', () {
      expect(
        relayGapText(
          l10n,
          const RelaysUnanswered([
            'wss://one.example',
            'wss://two.example:8443',
          ]),
        ),
        l10n.relaysUnansweredNothingChanged(2, 'one.example, two.example:8443'),
      );
    });

    test("asks nobody to remove Divine's own relay", () {
      expect(
        relayGapText(l10n, const DefaultRelayUnanswered()),
        l10n.divineRelayUnansweredNothingChanged,
      );
    });

    test('points at the connection when no relay answered', () {
      expect(
        relayGapText(l10n, const NoRelayAnswered()),
        l10n.relaysUnreachableNothingChanged,
      );
    });
  });

  group('showRelayGapSnackBar', () {
    Future<void> pumpAndShow(
      WidgetTester tester,
      RelayGap gap, {
      Locale locale = const Locale('en'),
      double textScale = 1,
    }) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => showRelayGapSnackBar(context, gap),
                child: const Text('save'),
              ),
            ),
          ),
          GoRoute(
            path: RoutePaths.relaySettings,
            builder: (_, _) => const Scaffold(body: Text('relay list')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          locale: locale,
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      );
      await tester.tap(find.text('save'));
      await tester.pumpAndSettle();
    }

    const silent = RelaysUnanswered(['wss://silent.example']);

    testWidgets('opens the relay list and goes away', (tester) async {
      await pumpAndShow(tester, silent);
      expect(find.text(relayGapText(l10n, silent)), findsOneWidget);

      await tester.tap(find.text(l10n.relaysManageAction));
      await tester.pumpAndSettle();

      expect(find.text('relay list'), findsOneWidget);
      expect(find.text(relayGapText(l10n, silent)), findsNothing);
    });

    for (final gap in const [DefaultRelayUnanswered(), NoRelayAnswered()]) {
      testWidgets('offers no relay list for $gap', (tester) async {
        await pumpAndShow(tester, gap);

        expect(find.text(relayGapText(l10n, gap)), findsOneWidget);
        expect(find.text(l10n.relaysManageAction), findsNothing);
      });
    }

    testWidgets('stays longer than a plain message, and can be closed', (
      tester,
    ) async {
      await pumpAndShow(tester, silent);

      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
      expect(find.text(relayGapText(l10n, silent)), findsOneWidget);

      await tester.tap(find.bySemanticsLabel(l10n.commonClose));
      await tester.pumpAndSettle();
      expect(find.text(relayGapText(l10n, silent)), findsNothing);
    });

    testWidgets('fits a narrow screen with large Dutch text', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await pumpAndShow(
        tester,
        silent,
        locale: const Locale('nl'),
        textScale: 2,
      );

      final dutch = lookupAppLocalizations(const Locale('nl'));
      expect(tester.takeException(), isNull);
      expect(find.text(dutch.relaysManageAction), findsOneWidget);
    });
  });
}
