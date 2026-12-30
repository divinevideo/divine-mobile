// ABOUTME: Tests the notice about relays that did not answer: which relays it
// ABOUTME: names, and when it offers the relay list and a retry.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/widgets/profile/profile_relays_unanswered_notice.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';

void main() {
  group(ProfileRelaysUnansweredNotice, () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    Future<void> pumpNotice(
      WidgetTester tester,
      UnansweredProfileRelays relays, {
      VoidCallback? onRetry,
      MockGoRouter? goRouter,
      Locale locale = const Locale('en'),
      double textScale = 1,
    }) => tester.pumpWidget(
      testMaterialApp(
        locale: locale,
        theme: VineTheme.theme,
        home: MockGoRouterProvider(
          goRouter: goRouter ?? MockGoRouter(),
          child: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(textScale)),
              child: SingleChildScrollView(
                child: ProfileRelaysUnansweredNotice(
                  relays: relays,
                  onRetry: onRetry,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('every relay that did not answer, without its scheme', (
        tester,
      ) async {
        await pumpNotice(
          tester,
          const UnansweredProfileRelays([
            'wss://one.example',
            'wss://two.example:8443',
          ]),
        );

        expect(
          find.text(
            l10n.profileRelaysUnanswered(2, 'one.example, two.example:8443'),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.relaysManageAction), findsOneWidget);
        expect(find.text(l10n.commonRetry), findsNothing);
      });

      testWidgets("no relay to remove when Divine's own relay is silent", (
        tester,
      ) async {
        await pumpNotice(
          tester,
          const UnansweredProfileRelays([
            'wss://relay.divine.test',
            'wss://one.example',
          ], includesDefaultRelay: true),
        );

        expect(find.text(l10n.profileDivineRelayUnanswered), findsOneWidget);
        expect(find.text(l10n.relaysManageAction), findsNothing);
      });

      testWidgets('within a narrow screen with large Dutch text', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final dutch = lookupAppLocalizations(const Locale('nl'));

        await pumpNotice(
          tester,
          const UnansweredProfileRelays(['wss://silent.example']),
          onRetry: () {},
          locale: const Locale('nl'),
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
        expect(find.text(dutch.commonRetry), findsOneWidget);
        expect(find.text(dutch.relaysManageAction), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('Retry asks the relays again', (tester) async {
        var retries = 0;
        await pumpNotice(
          tester,
          const UnansweredProfileRelays(['wss://silent.example']),
          onRetry: () => retries++,
        );

        await tester.tap(find.text(l10n.commonRetry));

        expect(retries, 1);
      });

      testWidgets('Manage relays opens the relay list on top of the screen', (
        tester,
      ) async {
        final goRouter = MockGoRouter();
        when(
          () => goRouter.push<Object?>(RoutePaths.relaySettings),
        ).thenAnswer((_) async => null);
        await pumpNotice(
          tester,
          const UnansweredProfileRelays(['wss://silent.example']),
          goRouter: goRouter,
        );

        await tester.tap(find.text(l10n.relaysManageAction));

        verify(
          () => goRouter.push<Object?>(RoutePaths.relaySettings),
        ).called(1);
      });
    });
  });
}
