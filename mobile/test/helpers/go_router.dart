import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/ui/page_push_tap_guard.dart';

/// A [MaterialApp.router] builder that drops taps after a push of [router], as
/// the app does above every page.
TransitionBuilder guardPagePushes(GoRouter router) =>
    (context, child) => PagePushTapGuard(
      routeInformationProvider: router.routeInformationProvider,
      child: child!,
    );

class MockGoRouter extends Mock implements GoRouter {
  /// A real one, because a link reads it to see whether a push is pending.
  @override
  final GoRouteInformationProvider routeInformationProvider =
      GoRouteInformationProvider(initialLocation: '/', initialExtra: null);
}

class MockGoRouterProvider extends StatelessWidget {
  const MockGoRouterProvider({
    required this.goRouter,
    required this.child,
    super.key,
  });

  final MockGoRouter goRouter;

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      InheritedGoRouter(goRouter: goRouter, child: child);
}
