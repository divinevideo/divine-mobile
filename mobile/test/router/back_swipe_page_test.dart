import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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

void main() {
  group(BackSwipePage, () {
    late int closedPages;

    Future<void> pumpPlayer(
      WidgetTester tester, {
      bool stacked = false,
    }) async {
      tester.view.physicalSize = _screenSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      closedPages = 0;
      await tester.pumpWidget(
        // Material's fallback theme caches the first platform used in the
        // isolate.
        Theme(
          data: ThemeData(platform: defaultTargetPlatform),
          child: MediaQuery(
            data: const MediaQueryData(size: _screenSize),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Navigator(
                pages: [
                  const MaterialPage<void>(
                    key: ValueKey('grid'),
                    child: _Grid(),
                  ),
                  if (stacked)
                    const BackSwipePage(
                      key: ValueKey('previous player'),
                      child: _Player(),
                    ),
                  const BackSwipePage(
                    key: ValueKey('player'),
                    child: _Player(),
                  ),
                ],
                onDidRemovePage: (page) {
                  if (page is BackSwipePage) closedPages++;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    double openness(WidgetTester tester) =>
        ModalRoute.of(tester.element(find.byType(_Player)))!.animation!.value;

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
  });
}
