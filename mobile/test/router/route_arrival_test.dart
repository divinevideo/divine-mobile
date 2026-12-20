// ABOUTME: Tests RouteArrivalRedirect: go() only once the calling route has
// ABOUTME: arrived, and never for a route popped before it arrives (#9602).

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_arrival.dart';

void main() {
  group('RouteArrivalRedirect', () {
    late GoRouter router;

    setUp(() {
      router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (_, _) => const Scaffold(body: Text('home')),
          ),
          GoRoute(
            path: '/inbox',
            builder: (_, _) => const Scaffold(body: Text('inbox')),
          ),
          GoRoute(
            path: '/profile',
            builder: (_, _) => const Scaffold(body: Text('profile')),
          ),
          GoRoute(
            path: '/thread',
            builder: (_, _) => const RouteArrivalRedirect(
              location: '/inbox',
              child: Scaffold(body: Text('thread')),
            ),
          ),
        ],
      );
    });

    tearDown(() => router.dispose());

    // Pushes the page and stops partway through its entrance transition.
    Future<void> pushThreadMidEntrance(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      unawaited(router.push<void>('/thread'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('thread'), findsOneWidget);
    }

    testWidgets('goes once the route has finished arriving', (tester) async {
      await pushThreadMidEntrance(tester);
      expect(find.text('inbox'), findsNothing);

      await tester.pumpAndSettle();

      expect(find.text('inbox'), findsOneWidget);
      expect(find.text('thread'), findsNothing);
    });

    testWidgets('waits for a profile pushed during entrance to close '
        'before redirecting exactly once', (tester) async {
      var redirects = 0;
      router.routeInformationProvider.addListener(() {
        if (router.routeInformationProvider.value.uri.path == '/inbox') {
          redirects++;
        }
      });
      await pushThreadMidEntrance(tester);

      unawaited(router.push<void>('/profile'));
      // Finish the entrance on the same frame that builds the profile.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('profile'), findsOneWidget);
      expect(redirects, 0);

      router.pop();
      await tester.pumpAndSettle();

      expect(find.text('inbox'), findsOneWidget);
      expect(redirects, 1);
    });

    testWidgets('drops a covered redirect when the thread is removed', (
      tester,
    ) async {
      await pushThreadMidEntrance(tester);
      unawaited(router.push<void>('/profile'));
      await tester.pumpAndSettle();
      expect(find.text('profile'), findsOneWidget);

      router.go('/home');
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
      expect(find.text('inbox'), findsNothing);
    });

    testWidgets('does not navigate when the route is popped before it '
        'arrives', (tester) async {
      await pushThreadMidEntrance(tester);

      router.pop();
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
      expect(find.text('inbox'), findsNothing);
    });
  });
}
