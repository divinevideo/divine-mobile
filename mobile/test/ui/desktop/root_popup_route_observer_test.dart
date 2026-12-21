// ABOUTME: Tests that the root popup observer counts dialogs and sheets,
// ABOUTME: and nothing else, so the desktop rail goes inert only under those

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/ui/desktop/root_popup_route_observer.dart';

void main() {
  group(RootPopupRouteObserver, () {
    late RootPopupRouteObserver observer;
    late GlobalKey<NavigatorState> navigatorKey;

    setUp(() {
      observer = RootPopupRouteObserver();
      navigatorKey = GlobalKey<NavigatorState>();
    });

    Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        navigatorKey: navigatorKey,
        navigatorObservers: [observer],
        home: const Scaffold(body: Text('home')),
      ),
    );

    DialogRoute<void> dialog() => DialogRoute<void>(
      context: navigatorKey.currentContext!,
      builder: (_) => const Text('dialog'),
    );

    testWidgets('counts a dialog while it is open', (tester) async {
      await pumpApp(tester);
      addTearDown(observer.dispose);
      expect(observer.openPopups.value, equals(0));

      navigatorKey.currentState!.push(dialog()).ignore();
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(1));

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(0));
    });

    testWidgets('counts every popup of a stack of them', (tester) async {
      await pumpApp(tester);
      addTearDown(observer.dispose);

      navigatorKey.currentState!.push(dialog()).ignore();
      navigatorKey.currentState!.push(dialog()).ignore();
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(2));

      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(1));
    });

    testWidgets('does not count a page', (tester) async {
      await pumpApp(tester);
      addTearDown(observer.dispose);

      navigatorKey.currentState!
          .push(
            MaterialPageRoute<void>(builder: (_) => const Text('page')),
          )
          .ignore();
      await tester.pumpAndSettle();

      expect(find.text('page'), findsOneWidget);
      expect(observer.openPopups.value, equals(0));
    });

    testWidgets('forgets a popup removed without a pop', (tester) async {
      await pumpApp(tester);
      addTearDown(observer.dispose);
      final route = dialog();

      navigatorKey.currentState!.push(route).ignore();
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(1));

      navigatorKey.currentState!.removeRoute(route);
      await tester.pumpAndSettle();
      expect(observer.openPopups.value, equals(0));
    });

    testWidgets('tells its listeners when the count changes', (tester) async {
      await pumpApp(tester);
      addTearDown(observer.dispose);
      final seen = <int>[];
      observer.openPopups.addListener(
        () => seen.add(observer.openPopups.value),
      );

      navigatorKey.currentState!.push(dialog()).ignore();
      await tester.pumpAndSettle();
      navigatorKey.currentState!.pop();
      await tester.pumpAndSettle();

      expect(seen, equals([1, 0]));
    });
  });
}
