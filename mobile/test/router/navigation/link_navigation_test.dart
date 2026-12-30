// ABOUTME: Tests for claimLinkNavigation: one page opens per frame whatever
// ABOUTME: the links are, and none from a page no longer on top (#11417).

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/navigation/hashtag_feed_navigation.dart';
import 'package:openvine/router/navigation/link_navigation.dart';
import 'package:openvine/screens/hashtag_screen_router.dart';

void main() {
  group('claimLinkNavigation', () {
    late BuildContext homeContext;

    Future<GoRouter> pumpRouter(WidgetTester tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) {
              homeContext = context;
              return const Scaffold(body: Text('home'));
            },
          ),
          GoRoute(
            path: HashtagScreenRouter.path,
            builder: (context, state) => const Scaffold(body: Text('feed')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets('allows one navigation per frame', (tester) async {
      await pumpRouter(tester);

      expect(claimLinkNavigation(homeContext), isTrue);
      expect(claimLinkNavigation(homeContext), isFalse);
      await tester.pump();

      expect(claimLinkNavigation(homeContext), isTrue);
    });

    testWidgets('refuses a link of another kind tapped in the same frame', (
      tester,
    ) async {
      await pumpRouter(tester);

      expect(claimLinkNavigation(homeContext), isTrue);
      openHashtagFeed(homeContext, 'funny', logName: 'test');
      await tester.pumpAndSettle();

      expect(find.text('feed', skipOffstage: false), findsNothing);
    });

    testWidgets('refuses a page that is covered until it is back on top', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      openHashtagFeed(homeContext, 'funny', logName: 'test');
      await tester.pumpAndSettle();
      expect(find.text('feed'), findsOneWidget);

      expect(claimLinkNavigation(homeContext), isFalse);

      router.pop();
      await tester.pumpAndSettle();
      expect(claimLinkNavigation(homeContext), isTrue);
    });
  });
}
