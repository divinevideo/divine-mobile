// ABOUTME: Tests for claimLinkNavigation: a lookup opens no page while another
// ABOUTME: is about to be drawn, or from a page no longer on top (#11417).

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

    // Each lookup below ends before a frame draws the page already pushed.
    testWidgets('refuses the second of two lookups that end in one frame', (
      tester,
    ) async {
      await pumpRouter(tester);

      for (var lookup = 0; lookup < 2; lookup++) {
        if (claimLinkNavigation(homeContext)) {
          openHashtagFeed(homeContext, 'funny', logName: 'test');
        }
      }
      await tester.pumpAndSettle();

      expect(find.text('feed', skipOffstage: false), findsOneWidget);
    });

    testWidgets('refuses a lookup that ends right after another control '
        'opened its page', (tester) async {
      await pumpRouter(tester);

      openHashtagFeed(homeContext, 'funny', logName: 'test');

      expect(claimLinkNavigation(homeContext), isFalse);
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

    // A pushed route's future completes only on a pop; a go() drops it.
    testWidgets('allows a page again once the one above it left through go()', (
      tester,
    ) async {
      final router = await pumpRouter(tester);
      openHashtagFeed(homeContext, 'funny', logName: 'test');
      await tester.pumpAndSettle();
      expect(claimLinkNavigation(homeContext), isFalse);

      router.go('/');
      await tester.pumpAndSettle();

      expect(claimLinkNavigation(homeContext), isTrue);
    });

    testWidgets('refuses a shell branch that is covered', (tester) async {
      final rootKey = GlobalKey<NavigatorState>();
      final router = GoRouter(
        navigatorKey: rootKey,
        routes: [
          ShellRoute(
            builder: (context, state, child) => Scaffold(body: child),
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) {
                  homeContext = context;
                  return const Text('home');
                },
              ),
            ],
          ),
          GoRoute(
            path: HashtagScreenRouter.path,
            parentNavigatorKey: rootKey,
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
      openHashtagFeed(homeContext, 'funny', logName: 'test');
      await tester.pumpAndSettle();
      expect(find.text('feed'), findsOneWidget);

      expect(claimLinkNavigation(homeContext), isFalse);
    });
  });
}
