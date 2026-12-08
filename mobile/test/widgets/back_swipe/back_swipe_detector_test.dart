import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialPage, Theme, ThemeData;
import 'package:openvine/router/back_swipe_page.dart';
import 'package:openvine/widgets/back_swipe/back_swipe_detector.dart';

const _screenSize = Size(400, 800);

/// The middle of the screen, far from either edge.
const _middle = Offset(200, 400);

class _Player extends StatelessWidget {
  const _Player({this.child = const SizedBox.expand()});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      ColoredBox(color: const Color(0xFF000000), child: child);
}

/// A player with a horizontal list across the middle of the screen.
class _ListPlayer extends StatelessWidget {
  const _ListPlayer({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => _Player(
    child: Align(
      child: SizedBox(
        height: 100,
        child: ListView.builder(
          controller: controller,
          scrollDirection: Axis.horizontal,
          itemCount: 20,
          itemBuilder: (_, _) => const SizedBox(width: 100),
        ),
      ),
    ),
  );
}

class _PagedPlayer extends StatelessWidget {
  const _PagedPlayer();

  @override
  Widget build(BuildContext context) => _Player(
    child: PageView(
      scrollDirection: Axis.vertical,
      children: const [SizedBox.expand(), SizedBox.expand()],
    ),
  );
}

/// A grid page with a player page swiped back from anywhere opened over it.
class _Host extends StatelessWidget {
  const _Host({
    required this.player,
    required this.onClosed,
    this.textDirection = TextDirection.ltr,
    this.padding = EdgeInsets.zero,
  });

  final Widget player;
  final TextDirection textDirection;

  /// The screen's safe area insets, as a notch adds.
  final EdgeInsets padding;
  final VoidCallback onClosed;

  @override
  Widget build(BuildContext context) {
    // Material's fallback theme caches the first platform used in the isolate.
    return Theme(
      data: ThemeData(platform: defaultTargetPlatform),
      child: MediaQuery(
        data: MediaQueryData(size: _screenSize, padding: padding),
        child: Directionality(
          textDirection: textDirection,
          child: Navigator(
            pages: [
              const MaterialPage<void>(
                key: ValueKey('grid'),
                child: ColoredBox(color: Color(0xFF00FF00)),
              ),
              BackSwipePage(key: const ValueKey('player'), child: player),
            ],
            onDidRemovePage: (page) {
              if (page is BackSwipePage) onClosed();
            },
          ),
        ),
      ),
    );
  }
}

double _openness(WidgetTester tester) =>
    ModalRoute.of(tester.element(find.byType(_Player)))!.animation!.value;

/// Drags from [start] by [by] in steps of 10, slowly enough that letting go
/// is no fling.
Future<TestGesture> _slowDrag(
  WidgetTester tester, {
  required Offset start,
  required double by,
  PointerDeviceKind kind = PointerDeviceKind.touch,
}) async {
  final gesture = await tester.startGesture(start, kind: kind);
  await _slowMove(tester, gesture, by: by);
  return gesture;
}

Future<void> _slowMove(
  WidgetTester tester,
  TestGesture gesture, {
  required double by,
}) async {
  final step = Offset(by.sign * 10, 0);
  for (var moved = 0.0; moved < by.abs(); moved += 10) {
    await gesture.moveBy(step);
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  group(BackSwipeDetector, () {
    late bool closed;

    Future<void> pumpPlayer(
      WidgetTester tester, {
      Widget player = const _Player(),
      TextDirection textDirection = TextDirection.ltr,
      EdgeInsets padding = EdgeInsets.zero,
    }) async {
      tester.view.physicalSize = _screenSize;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      closed = false;
      await tester.pumpWidget(
        _Host(
          player: player,
          textDirection: textDirection,
          padding: padding,
          onClosed: () => closed = true,
        ),
      );
      await tester.pumpAndSettle();
      expect(_openness(tester), equals(1));
    }

    group('a drag towards the trailing edge', () {
      testWidgets(
        'drags the page back from the middle of the screen',
        (tester) async {
          await pumpPlayer(tester);

          final gesture = await _slowDrag(tester, start: _middle, by: 60);
          final before = _openness(tester);
          await gesture.moveBy(const Offset(100, 0));
          await tester.pump();

          // A quarter of the screen's width closes a quarter of the way.
          expect(before - _openness(tester), closeTo(0.25, 0.001));

          await gesture.up();
          await tester.pumpAndSettle();
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.macOS,
        }),
      );

      testWidgets(
        'closes the page when let go past three tenths of the screen',
        (tester) async {
          await pumpPlayer(tester);

          // The first 20 of the 160 are the touch slop, which moves nothing.
          final gesture = await _slowDrag(tester, start: _middle, by: 160);
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isTrue);
          expect(find.byType(_Player), findsNothing);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'settles the page back open when let go before three tenths',
        (tester) async {
          await pumpPlayer(tester);

          final gesture = await _slowDrag(tester, start: _middle, by: 100);
          expect(_openness(tester), closeTo(0.8, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isFalse);
          expect(_openness(tester), equals(1));
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'closes the page on a quick flick below the distance threshold',
        (tester) async {
          await pumpPlayer(tester);

          await tester.flingFrom(_middle, const Offset(80, 0), 1000);
          await tester.pumpAndSettle();

          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'drags the page back towards the left in right-to-left text',
        (tester) async {
          await pumpPlayer(tester, textDirection: TextDirection.rtl);

          final gesture = await _slowDrag(tester, start: _middle, by: -160);
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'takes a drag on the leading edge before a horizontal list does',
        (tester) async {
          final list = ScrollController();
          addTearDown(list.dispose);
          await pumpPlayer(tester, player: _ListPlayer(controller: list));
          list.jumpTo(300);

          final gesture = await _slowDrag(
            tester,
            start: const Offset(5, 400),
            by: 160,
          );

          expect(list.offset, equals(300));
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'takes a drag across a notch on the leading edge before a list does',
        (tester) async {
          final list = ScrollController();
          addTearDown(list.dispose);
          await pumpPlayer(
            tester,
            player: _ListPlayer(controller: list),
            padding: const EdgeInsets.only(left: 44),
          );
          list.jumpTo(300);

          // Past the 20 points the strip is wide without a notch.
          final gesture = await _slowDrag(
            tester,
            start: const Offset(40, 400),
            by: 160,
          );

          expect(list.offset, equals(300));
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'takes a drag on the right edge before a list does in right-to-left '
        'text',
        (tester) async {
          final list = ScrollController();
          addTearDown(list.dispose);
          await pumpPlayer(
            tester,
            player: _ListPlayer(controller: list),
            textDirection: TextDirection.rtl,
          );
          list.jumpTo(300);

          final gesture = await _slowDrag(
            tester,
            start: const Offset(395, 400),
            by: -160,
          );

          expect(list.offset, equals(300));
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'closes the page from mid-screen on a vertical pager',
        (tester) async {
          await pumpPlayer(tester, player: const _PagedPlayer());

          final gesture = await _slowDrag(tester, start: _middle, by: 160);
          expect(_openness(tester), closeTo(0.65, 0.001));
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'closes the page on a vertical pager after a pinch has ended',
        (tester) async {
          await pumpPlayer(tester, player: const _PagedPlayer());
          final first = await tester.startGesture(_middle);
          final second = await tester.startGesture(const Offset(300, 500));
          await _slowMove(tester, first, by: 160);
          await first.up();
          await second.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);

          final gesture = await _slowDrag(tester, start: _middle, by: 160);
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'drags the page back with a mouse from the leading edge',
        (tester) async {
          await pumpPlayer(tester);

          final gesture = await _slowDrag(
            tester,
            start: const Offset(5, 400),
            by: 160,
            kind: PointerDeviceKind.mouse,
          );
          expect(_openness(tester), lessThan(1));
          await gesture.up();
          await tester.pumpAndSettle();

          expect(closed, isTrue);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      );

      testWidgets(
        'is left to the system back gesture on Android',
        (tester) async {
          await pumpPlayer(tester);

          final gesture = await _slowDrag(tester, start: _middle, by: 250);

          expect(_openness(tester), equals(1));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );
    });

    testWidgets(
      'preserves a macOS mouse click with slight pointer movement',
      (tester) async {
        var clicks = 0;
        await pumpPlayer(
          tester,
          player: _Player(
            child: GestureDetector(onTap: () => clicks++),
          ),
        );

        final mouse = await tester.startGesture(
          _middle,
          kind: PointerDeviceKind.mouse,
        );
        await mouse.moveBy(const Offset(2, 0));
        await mouse.moveBy(const Offset(1, 0));
        await mouse.up();
        await tester.pumpAndSettle();

        expect(clicks, equals(1));
        expect(closed, isFalse);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.macOS),
    );

    group('leaves the page alone', () {
      testWidgets(
        'once a drag has set off towards the leading edge on a vertical pager',
        (tester) async {
          await pumpPlayer(tester, player: const _PagedPlayer());

          final gesture = await _slowDrag(tester, start: _middle, by: -40);
          await _slowMove(tester, gesture, by: 200);

          expect(_openness(tester), equals(1));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'when an edge drag sets off towards the leading edge then reverses',
        (tester) async {
          await pumpPlayer(tester);

          final gesture = await _slowDrag(
            tester,
            start: const Offset(19, 400),
            by: -20,
          );
          await _slowMove(tester, gesture, by: 250);

          expect(_openness(tester), equals(1));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'while a horizontal list on the page takes the drag',
        (tester) async {
          final list = ScrollController();
          addTearDown(list.dispose);
          await pumpPlayer(tester, player: _ListPlayer(controller: list));
          list.jumpTo(300);

          final gesture = await _slowDrag(tester, start: _middle, by: 160);

          expect(list.offset, lessThan(300));
          expect(_openness(tester), equals(1));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'when a second finger makes the touch a pinch on a vertical pager',
        (tester) async {
          await pumpPlayer(tester, player: const _PagedPlayer());

          final first = await tester.startGesture(_middle);
          final second = await tester.startGesture(const Offset(300, 500));
          await _slowMove(tester, first, by: 160);

          expect(_openness(tester), equals(1));
          await first.up();
          await second.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'when a pinch starts at the leading edge',
        (tester) async {
          await pumpPlayer(tester);

          final first = await tester.startGesture(const Offset(5, 400));
          final second = await tester.startGesture(const Offset(300, 500));
          await _slowMove(tester, first, by: 250);

          expect(_openness(tester), equals(1));
          await first.up();
          await second.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets(
        'for a pointer a descendant handles itself',
        (tester) async {
          await pumpPlayer(
            tester,
            player: _Player(
              child: Builder(
                builder: (context) => Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (event) =>
                      BackSwipeDetector.excludePointer(context, event.pointer),
                ),
              ),
            ),
          );

          final gesture = await _slowDrag(tester, start: _middle, by: 160);

          expect(_openness(tester), equals(1));
          await gesture.up();
          await tester.pumpAndSettle();
          expect(closed, isFalse);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );
    });
  });
}
