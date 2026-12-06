import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart' show CustomTransitionPage;
import 'package:material_ui/material_ui.dart'
    show MaterialPage, Theme, ThemeData;
import 'package:openvine/router/back_swipe_page.dart';

const _screenSize = Size(400, 800);

class _Grid extends StatelessWidget {
  const _Grid();

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF00FF00));
}

class _Player extends StatelessWidget {
  const _Player();

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF000000));
}

/// A page opened over the player.
class _Above extends StatelessWidget {
  const _Above();

  @override
  Widget build(BuildContext context) =>
      const ColoredBox(color: Color(0xFF0000FF));
}

const _gridPage = MaterialPage<void>(key: ValueKey('grid'), child: _Grid());

const _playerPage = BackSwipePage(key: ValueKey('player'), child: _Player());

/// A page that fades in and out, as `fadeUpwardsPage` builds.
final _fadePage = CustomTransitionPage<void>(
  key: const ValueKey('fade'),
  child: const _Above(),
  transitionsBuilder: (_, animation, _, child) =>
      FadeTransition(opacity: animation, child: child),
);

void main() {
  group(BackSwipePage, () {
    late int closedPages;
    late ValueNotifier<List<Page<void>>> pages;

    Future<void> pumpPages(
      WidgetTester tester,
      List<Page<void>> initialPages,
    ) async {
      tester.view.physicalSize = _screenSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      closedPages = 0;
      pages = ValueNotifier(initialPages);
      addTearDown(pages.dispose);
      await tester.pumpWidget(
        // Material's fallback theme caches the first platform used in the
        // isolate.
        Theme(
          data: ThemeData(platform: defaultTargetPlatform),
          child: MediaQuery(
            data: const MediaQueryData(size: _screenSize),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ValueListenableBuilder(
                valueListenable: pages,
                builder: (context, pages, _) => Navigator(
                  pages: pages,
                  onDidRemovePage: (page) {
                    if (page is BackSwipePage) closedPages++;
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pumpPlayer(
      WidgetTester tester, {
      bool stacked = false,
    }) => pumpPages(tester, [
      _gridPage,
      if (stacked)
        const BackSwipePage(
          key: ValueKey('previous player'),
          child: _Player(),
        ),
      _playerPage,
    ]);

    double openness(WidgetTester tester) => ModalRoute.of(
      tester.element(find.byType(_Player, skipOffstage: false)),
    )!.animation!.value;

    double gridCovered(WidgetTester tester) => ModalRoute.of(
      tester.element(find.byType(_Grid, skipOffstage: false)),
    )!.secondaryAnimation!.value;

    testWidgets(
      'slides the page below back in along with a swipe from mid-screen',
      (tester) async {
        await pumpPlayer(tester);
        expect(gridCovered(tester), equals(1));

        final gesture = await tester.startGesture(const Offset(200, 400));
        for (var moved = 0.0; moved < 160; moved += 10) {
          await gesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 100));
        }

        expect(openness(tester), closeTo(0.65, 0.001));
        expect(gridCovered(tester), closeTo(0.65, 0.001));
        expect(
          tester.getTopLeft(find.byType(_Player)).dx,
          closeTo(140, 0.001),
        );
        expect(
          tester.getTopLeft(find.byType(_Grid)).dx,
          closeTo(-260 / 3, 0.001),
        );

        await gesture.up();
        await tester.pumpAndSettle();
        expect(closedPages, equals(1));
        expect(find.byType(_Player), findsNothing);
        expect(find.byType(_Grid), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'a swipe started during the first dismissal leaves the next page open',
      (tester) async {
        await pumpPlayer(tester, stacked: true);

        final first = await tester.startGesture(const Offset(100, 400));
        await first.moveBy(const Offset(20, 0));
        await first.moveBy(const Offset(230, 0));
        await first.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        expect(closedPages, equals(1));

        final second = await tester.startGesture(const Offset(150, 400));
        for (var moved = 0.0; moved < 160; moved += 10) {
          await second.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 20));
        }

        await second.up();
        await tester.pumpAndSettle();
        expect(closedPages, equals(1));
        expect(find.byType(_Player), findsOneWidget);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );

    testWidgets(
      'pops from the leading edge as readily as from mid-screen',
      (tester) async {
        await pumpPlayer(tester);

        // Past three tenths, short of the half the platform's swipe needs.
        final gesture = await tester.startGesture(const Offset(5, 400));
        for (var moved = 0.0; moved < 160; moved += 10) {
          await gesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(openness(tester), closeTo(0.65, 0.001));

        await gesture.up();
        await tester.pumpAndSettle();
        expect(closedPages, equals(1));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
    testWidgets(
      'holds a swipe until a fading page above has finished closing',
      (tester) async {
        await pumpPages(tester, [_gridPage, _playerPage, _fadePage]);

        pages.value = [_gridPage, _playerPage];
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
        expect(find.byType(_Above), findsOneWidget);

        final gesture = await tester.startGesture(const Offset(200, 400));
        for (var moved = 0.0; moved < 160; moved += 10) {
          await gesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 20));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(closedPages, equals(0));
        expect(openness(tester), equals(1));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  });
}
