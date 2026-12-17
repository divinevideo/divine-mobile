// ABOUTME: Tests for FloatingHeaderSliver: hiding, coming back, finishing a
// ABOUTME: slide, and staying below a nested scroll view's pinned bar.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/widgets/floating_header_sliver.dart';

void main() {
  group(FloatingHeaderSliver, () {
    const headerHeight = 70.0;
    const pinnedHeight = 100.0;
    final header = find.byKey(const ValueKey('header'));

    Widget content({
      Duration duration = const Duration(milliseconds: 200),
      int count = 100,
    }) => CustomScrollView(
      slivers: [
        FloatingHeaderSliver(
          duration: duration,
          child: const SizedBox(
            key: ValueKey('header'),
            height: headerHeight,
          ),
        ),
        SliverFixedExtentList.builder(
          itemExtent: 100,
          itemCount: count,
          itemBuilder: (_, index) => Text('$index'),
        ),
      ],
    );

    Widget app(Widget child) => Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: child,
      ),
    );

    double top(WidgetTester tester) => tester.getTopLeft(header).dy;

    Future<void> scroll(WidgetTester tester, double by) async {
      await tester.drag(
        find.byType(CustomScrollView).last,
        Offset(0, -by),
        touchSlopY: 0,
        warnIfMissed: false,
      );
      await tester.pump();
    }

    group('interactions', () {
      testWidgets('scrolls away and comes back as far as the scroll goes', (
        tester,
      ) async {
        await tester.pumpWidget(app(content()));
        final start = top(tester);
        await scroll(tester, 500);
        await tester.pumpAndSettle();
        expect(header, findsNothing);

        final gesture = await tester.startGesture(const Offset(400, 300));
        await gesture.moveBy(const Offset(0, 20));
        await gesture.moveBy(const Offset(0, 30));
        await tester.pump();
        expect(
          top(tester),
          allOf(greaterThan(start - headerHeight), lessThan(start)),
        );

        await gesture.up();
        await tester.pumpAndSettle();
        expect(top(tester), start);
      });

      testWidgets('finishes hiding when a scroll down leaves it halfway', (
        tester,
      ) async {
        await tester.pumpWidget(app(content()));
        await scroll(tester, 500);
        await scroll(tester, -200);
        await tester.pumpAndSettle();
        expect(top(tester), 0);

        await scroll(tester, 30);
        await tester.pumpAndSettle();
        expect(header, findsNothing);
      });

      testWidgets('comes back at once when the slide takes no time', (
        tester,
      ) async {
        await tester.pumpWidget(app(content(duration: Duration.zero)));
        await scroll(tester, 500);
        await scroll(tester, -20);

        expect(top(tester), 0);
      });

      testWidgets('waits for the layout that ends a scroll', (tester) async {
        VoidCallback? duringLayout;
        await tester.pumpWidget(
          app(
            Stack(
              children: [
                content(),
                _DuringLayout(callback: () => duringLayout?.call()),
              ],
            ),
          ),
        );
        await scroll(tester, 500);
        await scroll(tester, -200);
        expect(top(tester), 0);
        final gesture = await tester.startGesture(const Offset(400, 300));
        await gesture.moveBy(const Offset(0, -20));
        await gesture.moveBy(const Offset(0, -30));
        await tester.pump();
        expect(top(tester), lessThan(0));

        // As a nested scroll view does on a resize.
        final position =
            tester.state<ScrollableState>(find.byType(Scrollable)).position
                as ScrollActivityDelegate;
        duringLayout = position.goIdle;
        tester.view.physicalSize += const Offset(0, -10);
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pump();
        expect(tester.takeException(), isNull);
        await tester.pumpAndSettle();
        expect(header, findsNothing);
        await gesture.up();
      });
    });

    group('at the edges', () {
      testWidgets('stays away when the content gets shorter at its end', (
        tester,
      ) async {
        await tester.pumpWidget(app(content(count: 50)));
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        while (position.pixels < position.maxScrollExtent) {
          await scroll(tester, 300);
        }
        await tester.pumpAndSettle();
        expect(header, findsNothing);
        final before = position.pixels;

        await tester.pumpWidget(app(content(count: 44)));
        await tester.pumpAndSettle();

        expect(position.pixels, lessThan(before));
        expect(position.pixels, position.maxScrollExtent);
        expect(header, findsNothing);
      });

      testWidgets('stays away while the end springs back', (tester) async {
        await tester.pumpWidget(
          app(
            ScrollConfiguration(
              behavior: const _Bouncing(),
              child: content(count: 50),
            ),
          ),
        );
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        while (position.pixels < position.maxScrollExtent) {
          await scroll(tester, 300);
        }
        await tester.pumpAndSettle();
        expect(header, findsNothing);

        final gesture = await tester.startGesture(const Offset(400, 300));
        await gesture.moveBy(const Offset(0, -30));
        await gesture.moveBy(const Offset(0, -150));
        await tester.pump();
        expect(position.pixels, greaterThan(position.maxScrollExtent));
        await gesture.up();
        for (var frame = 0; frame < 5; frame++) {
          await tester.pump(const Duration(milliseconds: 50));
          expect(header, findsNothing);
        }
        await tester.pumpAndSettle();

        expect(position.pixels, position.maxScrollExtent);
        expect(header, findsNothing);
      });

      testWidgets('stays put while the content is pulled down', (tester) async {
        await tester.pumpWidget(
          app(
            ScrollConfiguration(
              behavior: const _Bouncing(),
              child: content(),
            ),
          ),
        );
        final gesture = await tester.startGesture(const Offset(400, 300));
        await gesture.moveBy(const Offset(0, 30));
        await gesture.moveBy(const Offset(0, 120));
        await tester.pump();

        expect(tester.getTopLeft(find.text('0')).dy, greaterThan(headerHeight));
        expect(top(tester), 0);
        await gesture.up();
        await tester.pumpAndSettle();
      });
    });

    group('in a nested scroll view', () {
      testWidgets('fits a screen too short for it and the pinned bar', (
        tester,
      ) async {
        tester.view.physicalSize =
            const Size(400, 130) * tester.view.devicePixelRatio;
        addTearDown(tester.view.resetPhysicalSize);
        await tester.pumpWidget(
          app(
            NestedScrollView(
              headerSliverBuilder: (_, _) => const [
                SliverPersistentHeader(pinned: true, delegate: _PinnedBar()),
              ],
              body: content(),
            ),
          ),
        );
        for (final by in [300.0, 300.0, -60.0]) {
          await tester.dragFrom(const Offset(200, 120), Offset(0, -by));
          await tester.pumpAndSettle();
        }

        expect(tester.takeException(), isNull);
        expect(top(tester), pinnedHeight);
      });

      testWidgets('comes back below the pinned bar, not behind it', (
        tester,
      ) async {
        await tester.pumpWidget(
          app(
            NestedScrollView(
              headerSliverBuilder: (_, _) => const [
                SliverToBoxAdapter(child: SizedBox(height: 300)),
                SliverPersistentHeader(pinned: true, delegate: _PinnedBar()),
              ],
              body: content(),
            ),
          ),
        );
        expect(top(tester), 300 + pinnedHeight);
        await scroll(tester, 1000);
        await tester.pumpAndSettle();
        expect(
          tester.getBottomLeft(header).dy,
          lessThanOrEqualTo(pinnedHeight),
        );

        await scroll(tester, -40);
        await tester.pumpAndSettle();

        expect(top(tester), pinnedHeight);

        // All the way up it is back in its own place, above the content.
        for (var i = 0; i < 4; i++) {
          await scroll(tester, -500);
          await tester.pumpAndSettle();
        }
        expect(top(tester), 300 + pinnedHeight);
        expect(
          tester.getTopLeft(find.text('0')).dy,
          top(tester) + headerHeight,
        );
      });
    });
  });
}

class _Bouncing extends ScrollBehavior {
  const _Bouncing();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

class _PinnedBar extends SliverPersistentHeaderDelegate {
  const _PinnedBar();

  @override
  double get minExtent => 100;

  @override
  double get maxExtent => 100;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      const SizedBox.expand();

  @override
  bool shouldRebuild(_PinnedBar oldDelegate) => false;
}

/// Calls [callback] whenever it is laid out.
class _DuringLayout extends LeafRenderObjectWidget {
  const _DuringLayout({required this.callback});

  final VoidCallback callback;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderDuringLayout(callback);
}

class _RenderDuringLayout extends RenderBox {
  _RenderDuringLayout(this.callback);

  final VoidCallback callback;

  @override
  void performLayout() {
    size = constraints.smallest;
    callback();
  }
}
