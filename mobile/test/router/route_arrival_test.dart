// ABOUTME: Tests goOnceRouteHasArrived: go() only once the calling route has
// ABOUTME: arrived, and never for a route popped before it arrives (#9602).

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/router/route_arrival.dart';

/// Bounces to the inbox as the denied conversation does.
class _BouncesToInbox extends StatefulWidget {
  const _BouncesToInbox();

  @override
  State<_BouncesToInbox> createState() => _BouncesToInboxState();
}

class _BouncesToInboxState extends State<_BouncesToInbox> {
  @override
  void initState() {
    super.initState();
    goOnceRouteHasArrived(context, '/inbox');
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('thread'));
}

void main() {
  group('goOnceRouteHasArrived', () {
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
          GoRoute(path: '/thread', builder: (_, _) => const _BouncesToInbox()),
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
