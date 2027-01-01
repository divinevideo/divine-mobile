// ABOUTME: Tests for PagePushTapGuard: a go_router page opens once per double
// ABOUTME: tap (#12824), and single taps, drags and other pushes still work.

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/ui/page_push_tap_guard.dart';

const _androidAndIos = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

void main() {
  group(PagePushTapGuard, () {
    GoRouter buildRouter(WidgetBuilder home) {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(body: home(context)),
          ),
          GoRoute(
            path: '/page/:id',
            builder: (context, state) => Scaffold(
              body: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('page ${state.pathParameters['id']}'),
                  const _Row(id: 'deeper'),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      return router;
    }

    Widget app(GoRouter router) => MaterialApp.router(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (_, child) => PagePushTapGuard(
        routeInformationProvider: router.routeInformationProvider,
        child: child!,
      ),
    );

    Future<GoRouter> pumpHome(WidgetTester tester, WidgetBuilder home) async {
      final router = buildRouter(home);
      await tester.pumpWidget(app(router));
      await tester.pumpAndSettle();
      return router;
    }

    Finder page(String id) => find.text('page $id', skipOffstage: false);

    group('opens one page', () {
      testWidgets('when a row is tapped twice in one frame', (tester) async {
        final router = await pumpHome(tester, (_) => const _Row(id: 'a'));

        await tester.tap(find.byType(_Row));
        await tester.tap(find.byType(_Row), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(page('a'), findsOneWidget);
        router.pop();
        await tester.pumpAndSettle();
        expect(page('a'), findsNothing);
      }, variant: _androidAndIos);

      testWidgets('when two rows are tapped in one frame', (tester) async {
        await pumpHome(
          tester,
          (_) => const Column(
            children: [
              _Row(id: 'a'),
              _Row(id: 'b'),
            ],
          ),
        );

        await tester.tap(find.text('row a'));
        await tester.tap(find.text('row b'), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(page('a'), findsOneWidget);
        expect(page('b'), findsNothing);
      }, variant: _androidAndIos);

      testWidgets('when a second finger lifts after the page is drawn', (
        tester,
      ) async {
        await pumpHome(tester, (_) => const _Row(id: 'a'));
        final row = tester.getCenter(find.byType(_Row));

        await tester.tapAt(row);
        final secondFinger = await tester.startGesture(row);
        await tester.pump();
        await secondFinger.up();
        await tester.pumpAndSettle();

        expect(page('a'), findsOneWidget);
      }, variant: _androidAndIos);

      testWidgets('when a finger already down lifts after the push', (
        tester,
      ) async {
        await pumpHome(
          tester,
          (_) => const Column(
            children: [
              _Row(id: 'a'),
              _Row(id: 'b'),
            ],
          ),
        );

        final firstFinger = await tester.startGesture(
          tester.getCenter(find.text('row b')),
        );
        await tester.tap(find.text('row a'));
        await tester.pump();
        await firstFinger.up();
        await tester.pumpAndSettle();

        expect(page('a'), findsOneWidget);
        expect(page('b'), findsNothing);
      }, variant: _androidAndIos);
    });

    group('leaves alone', () {
      testWidgets('taps on the page that opened, and on the row after Back', (
        tester,
      ) async {
        final router = await pumpHome(tester, (_) => const _Row(id: 'a'));

        await tester.tap(find.text('row a'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('row deeper'));
        await tester.pumpAndSettle();
        expect(page('deeper'), findsOneWidget);

        router
          ..pop()
          ..pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text('row a'));
        await tester.pumpAndSettle();
        expect(page('a'), findsOneWidget);
      });

      testWidgets('pushes that follow each other without a tap', (
        tester,
      ) async {
        final router = await pumpHome(tester, (_) => const _Row(id: 'a'));

        unawaited(router.push('/page/a'));
        unawaited(router.push('/page/b'));
        await tester.pumpAndSettle();

        expect(page('a'), findsOneWidget);
        expect(page('b'), findsOneWidget);
      });

      // A recognized long press gets no callback when its finger is cancelled,
      // so a held camera shutter would go on recording.
      testWidgets('a hold that a page pushed from elsewhere interrupts', (
        tester,
      ) async {
        var holding = false;
        final router = await pumpHome(
          tester,
          (_) => GestureDetector(
            onLongPressStart: (_) => holding = true,
            onLongPressUp: () => holding = false,
            child: const Text('hold'),
          ),
        );

        final finger = await tester.startGesture(
          tester.getCenter(find.text('hold')),
        );
        await tester.pump(kLongPressTimeout);
        expect(holding, isTrue);
        unawaited(router.push('/page/a'));
        await tester.pumpAndSettle();
        expect(page('a'), findsOneWidget);
        await finger.up();
        await tester.pumpAndSettle();

        expect(holding, isFalse);
      }, variant: _androidAndIos);

      // The home feed writes its position to the URL with go() mid-swipe.
      testWidgets('a drag in progress when the location changes with go()', (
        tester,
      ) async {
        var dragged = 0.0;
        final router = await pumpHome(
          tester,
          (_) => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragUpdate: (details) => dragged += details.delta.dx,
            child: const SizedBox.expand(),
          ),
        );

        final finger = await tester.startGesture(const Offset(200, 300));
        await finger.moveBy(const Offset(60, 0));
        final beforeGo = dragged;
        router.go('/?position=2');
        await tester.pump();
        await finger.moveBy(const Offset(60, 0));
        await finger.up();

        expect(dragged - beforeGo, equals(60));
      });
    });

    testWidgets('follows the router it is given next', (tester) async {
      final first = buildRouter((_) => const _Row(id: 'a'));
      final second = buildRouter((_) => const _Row(id: 'b'));
      await tester.pumpWidget(app(first));
      await tester.pumpWidget(app(second));
      await tester.pumpAndSettle();

      await tester.tap(find.text('row b'));
      await tester.tap(find.text('row b'), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(page('b'), findsOneWidget);
    });
  });
}

class _Row extends StatelessWidget {
  const _Row({required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text('row $id'),
    onTap: () => unawaited(context.push('/page/$id')),
  );
}
