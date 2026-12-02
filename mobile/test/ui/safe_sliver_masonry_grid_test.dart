import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/ui/adaptive_grid.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/safe_sliver_masonry_grid.dart';

Widget _testApp(Widget body) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: body),
);

void main() {
  group('SafeSliverMasonryGrid', () {
    testWidgets(
      'upstream SliverMasonryGrid throws RangeError on stale live-child '
      'crossAxisIndex (control test)',
      (tester) async {
        final crossAxisCount = ValueNotifier<int>(4);
        addTearDown(crossAxisCount.dispose);

        await tester.pumpWidget(
          _testApp(
            ValueListenableBuilder<int>(
              valueListenable: crossAxisCount,
              builder: (context, columns, _) => SizedBox(
                width: 400,
                height: 600,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(4),
                      sliver: SliverMasonryGrid.count(
                        crossAxisCount: columns,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                        childCount: 20,
                        itemBuilder: (context, index) => SizedBox(
                          height: index.isEven ? 120 : 180,
                          child: Text('$index'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final render = tester.renderObject<RenderSliverMasonryGrid>(
          find.byType(SliverMasonryGrid),
        );
        final secondChild = render.childAfter(render.firstChild!)!;
        (secondChild.parentData! as SliverMasonryGridParentData)
                .crossAxisIndex =
            3;

        crossAxisCount.value = 2;
        await tester.pump();

        final error = tester.takeException();
        expect(error, isA<RangeError>());
        expect(error.toString(), contains('0..1: 3'));
      },
    );

    testWidgets(
      'clamps stale crossAxisIndex on live children instead of throwing '
      'RangeError when column count shrinks to 2',
      (tester) async {
        final crossAxisCount = ValueNotifier<int>(4);
        addTearDown(crossAxisCount.dispose);

        await tester.pumpWidget(
          _testApp(
            ValueListenableBuilder<int>(
              valueListenable: crossAxisCount,
              builder: (context, columns, _) => SizedBox(
                width: 400,
                height: 600,
                child: CustomScrollView(
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(4),
                      sliver: SafeSliverMasonryGrid.count(
                        crossAxisCount: columns,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                        childCount: 20,
                        itemBuilder: (context, index) => SizedBox(
                          height: index.isEven ? 120 : 180,
                          child: Text('$index'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final render = tester.renderObject<RenderSliverMasonryGrid>(
          find.bySubtype<SliverMasonryGrid>(),
        );
        final secondChild = render.childAfter(render.firstChild!)!;
        (secondChild.parentData! as SliverMasonryGridParentData)
                .crossAxisIndex =
            3;

        crossAxisCount.value = 2;
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('0'), findsOneWidget);
        expect(find.text('1'), findsOneWidget);

        var child = render.firstChild;
        while (child != null) {
          final pd = child.parentData! as SliverMasonryGridParentData;
          expect(pd.crossAxisIndex, inInclusiveRange(0, 1));
          expect(pd.layoutOffset, isNotNull);
          child = render.childAfter(child);
        }

        await tester.tap(find.text('0'));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'upstream SliverMasonryGrid throws RangeError and paint TypeError when '
      'insertAndLayoutLeadingChild pops a stale crossAxisIndex (control test)',
      (tester) async {
        final controller = ScrollController();
        addTearDown(controller.dispose);

        int? injectedStaleIndex = 3;

        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 400,
              height: 500,
              child: CustomScrollView(
                controller: controller,
                scrollCacheExtent: const ScrollCacheExtent.pixels(0),
                slivers: [
                  _StaleHistoryStockSliverMasonryGrid(
                    staleIndexToInject: () => injectedStaleIndex,
                    crossAxisCount: 2,
                    childCount: 40,
                    itemBuilder: (context, index) => SizedBox(
                      height: 120,
                      child: Text('stock-$index'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        // Scrolling down calls collectGarbage during performLayout, pushing
        // an out-of-range column index (3) into _previousCrossAxisIndexes.
        controller.jumpTo(500);
        await tester.pump();

        injectedStaleIndex = null;

        // Scrolling back up pops 3 from _previousCrossAxisIndexes in
        // insertAndLayoutLeadingChild while crossAxisCount is 2, throwing a
        // RangeError in performLayout and leaving firstChild with a null
        // layoutOffset that triggers follow-on TypeError failures during paint.
        final capturedErrors = <FlutterErrorDetails>[];
        final previousOnError = FlutterError.onError;
        FlutterError.onError = capturedErrors.add;
        try {
          controller.jumpTo(0);
          await tester.pump();
        } finally {
          FlutterError.onError = previousOnError;
        }

        expect(
          capturedErrors.map((e) => e.exception),
          contains(
            isA<RangeError>().having(
              (e) => e.toString(),
              'message',
              contains('0..1: 3'),
            ),
          ),
        );
        expect(
          capturedErrors,
          contains(
            isA<FlutterErrorDetails>()
                .having((e) => e.exception, 'exception', isA<TypeError>())
                .having(
                  (e) => e.context?.toDescription(),
                  'context',
                  contains('during paint()'),
                ),
          ),
        );
      },
    );

    testWidgets(
      'clamps stale positive and negative crossAxisIndex popped during '
      'insertAndLayoutLeadingChild and keeps layoutOffset non-null',
      (tester) async {
        for (final staleIndex in [3, -1]) {
          final controller = ScrollController();
          addTearDown(controller.dispose);

          int? injectedStaleIndex = staleIndex;

          await tester.pumpWidget(
            _testApp(
              SizedBox(
                width: 400,
                height: 500,
                child: CustomScrollView(
                  key: ValueKey('leading-clamp-$staleIndex'),
                  controller: controller,
                  scrollCacheExtent: const ScrollCacheExtent.pixels(0),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(4),
                      sliver: _StaleHistorySafeSliverMasonryGrid(
                        staleIndexToInject: () => injectedStaleIndex,
                        crossAxisCount: 2,
                        childCount: 40,
                        itemBuilder: (context, index) => SizedBox(
                          height: 120,
                          child: Text('tile-$staleIndex-$index'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );

          // Scrolling down calls collectGarbage at the end of performLayout
          // (after pre-layout clamping), pushing an out-of-range column index
          // into _previousCrossAxisIndexes so only insertAndLayoutLeadingChild
          // can clamp it when scrolling back up.
          controller.jumpTo(500);
          await tester.pump();

          injectedStaleIndex = null;

          controller.jumpTo(0);
          await tester.pump();
          expect(tester.takeException(), isNull);

          final render = tester.renderObject<SafeRenderSliverMasonryGrid>(
            find.bySubtype<SliverMasonryGrid>(),
          );
          var child = render.firstChild;
          while (child != null) {
            final pd = child.parentData! as SliverMasonryGridParentData;
            expect(pd.crossAxisIndex, inInclusiveRange(0, 1));
            expect(pd.layoutOffset, isNotNull);
            child = render.childAfter(child);
          }

          await tester.tap(find.text('tile-$staleIndex-0'));
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
      },
    );

    testWidgets(
      'clamps negative crossAxisIndex on live children into valid column '
      'bounds',
      (tester) async {
        await tester.pumpWidget(
          _testApp(
            SizedBox(
              width: 400,
              height: 600,
              child: CustomScrollView(
                slivers: [
                  SafeSliverMasonryGrid.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childCount: 10,
                    itemBuilder: (context, index) => SizedBox(
                      height: 120,
                      child: Text('neg-$index'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final render = tester.renderObject<RenderSliverMasonryGrid>(
          find.bySubtype<SliverMasonryGrid>(),
        );
        final secondChild = render.childAfter(render.firstChild!)!;
        (secondChild.parentData! as SliverMasonryGridParentData)
                .crossAxisIndex =
            -1;
        render.markNeedsLayout();
        await tester.pump();

        expect(tester.takeException(), isNull);
        final pd = secondChild.parentData! as SliverMasonryGridParentData;
        expect(pd.crossAxisIndex, inInclusiveRange(0, 1));
      },
    );

    testWidgets(
      'SafeSliverMasonryGrid with AdaptiveMasonryColumns clamps stale '
      'crossAxisIndex when viewport width shrinks to 2 columns',
      (tester) async {
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.binding.setSurfaceSize(const Size(1280, 600));

        await tester.pumpWidget(
          _testApp(
            Builder(
              builder: (context) => CustomScrollView(
                slivers: [
                  SafeSliverMasonryGrid(
                    gridDelegate: AdaptiveMasonryColumns(
                      layout: AdaptiveLayout(
                        enabled: true,
                        size: MediaQuery.sizeOf(context),
                      ),
                      compactColumns: 2,
                      largeColumnsWithoutFlag: 3,
                    ),
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => SizedBox(
                        height: index.isEven ? 110 : 170,
                        child: Text('adaptive-$index'),
                      ),
                      childCount: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        final render = tester.renderObject<SafeRenderSliverMasonryGrid>(
          find.bySubtype<SliverMasonryGrid>(),
        );
        final secondChild = render.childAfter(render.firstChild!)!;
        (secondChild.parentData! as SliverMasonryGridParentData)
                .crossAxisIndex =
            3;

        // Shrink viewport from expanded (4 columns) to compact (2 columns).
        await tester.binding.setSurfaceSize(const Size(390, 600));
        await tester.pump();
        expect(tester.takeException(), isNull);

        var child = render.firstChild;
        while (child != null) {
          final pd = child.parentData! as SliverMasonryGridParentData;
          expect(pd.crossAxisIndex, inInclusiveRange(0, 1));
          expect(pd.layoutOffset, isNotNull);
          child = render.childAfter(child);
        }

        expect(find.text('adaptive-0'), findsOneWidget);
      },
    );

    testWidgets(
      'SafeMasonryGridView.count mounts SafeRenderSliverMasonryGrid and '
      'survives stale column indices across column shrink',
      (tester) async {
        final columns = ValueNotifier<int>(4);
        addTearDown(columns.dispose);

        await tester.pumpWidget(
          _testApp(
            ValueListenableBuilder<int>(
              valueListenable: columns,
              builder: (context, cols, _) => SafeMasonryGridView.count(
                padding: const EdgeInsets.all(4),
                crossAxisCount: cols,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                itemCount: 20,
                itemBuilder: (context, index) => SizedBox(
                  height: index.isEven ? 100 : 150,
                  child: Text('clip-$index'),
                ),
              ),
            ),
          ),
        );

        expect(find.bySubtype<MasonryGridView>(), findsOneWidget);
        final render = tester.renderObject<RenderSliverMasonryGrid>(
          find.bySubtype<SliverMasonryGrid>(),
        );
        expect(render, isA<SafeRenderSliverMasonryGrid>());

        final secondChild = render.childAfter(render.firstChild!)!;
        (secondChild.parentData! as SliverMasonryGridParentData)
                .crossAxisIndex =
            3;

        columns.value = 2;
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(find.text('clip-0'), findsOneWidget);
      },
    );
  });
}

class _StaleHistoryStockSliverMasonryGrid extends SliverMasonryGrid {
  _StaleHistoryStockSliverMasonryGrid({
    required this.staleIndexToInject,
    required super.crossAxisCount,
    required super.itemBuilder,
    super.childCount,
  }) : super.count(mainAxisSpacing: 4, crossAxisSpacing: 4);

  final ValueGetter<int?> staleIndexToInject;

  @override
  RenderSliverMasonryGrid createRenderObject(BuildContext context) {
    final element = context as SliverMultiBoxAdaptorElement;
    return _StaleHistoryStockRenderSliverMasonryGrid(
      staleIndexToInject: staleIndexToInject,
      childManager: element,
      gridDelegate: gridDelegate,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
    );
  }
}

class _StaleHistoryStockRenderSliverMasonryGrid
    extends RenderSliverMasonryGrid {
  _StaleHistoryStockRenderSliverMasonryGrid({
    required this.staleIndexToInject,
    required super.childManager,
    required super.gridDelegate,
    required super.mainAxisSpacing,
    required super.crossAxisSpacing,
  });

  final ValueGetter<int?> staleIndexToInject;

  @override
  void collectGarbage(int leadingGarbage, int trailingGarbage) {
    final staleIndex = staleIndexToInject();
    if (leadingGarbage > 0 && staleIndex != null && firstChild != null) {
      (firstChild!.parentData! as SliverMasonryGridParentData).crossAxisIndex =
          staleIndex;
    }
    super.collectGarbage(leadingGarbage, trailingGarbage);
  }
}

class _StaleHistorySafeSliverMasonryGrid extends SafeSliverMasonryGrid {
  _StaleHistorySafeSliverMasonryGrid({
    required this.staleIndexToInject,
    required super.crossAxisCount,
    required super.itemBuilder,
    super.childCount,
  }) : super.count(mainAxisSpacing: 4, crossAxisSpacing: 4);

  final ValueGetter<int?> staleIndexToInject;

  @override
  SafeRenderSliverMasonryGrid createRenderObject(BuildContext context) {
    final element = context as SliverMultiBoxAdaptorElement;
    return _StaleHistorySafeRenderSliverMasonryGrid(
      staleIndexToInject: staleIndexToInject,
      childManager: element,
      gridDelegate: gridDelegate,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
    );
  }
}

class _StaleHistorySafeRenderSliverMasonryGrid
    extends SafeRenderSliverMasonryGrid {
  _StaleHistorySafeRenderSliverMasonryGrid({
    required this.staleIndexToInject,
    required super.childManager,
    required super.gridDelegate,
    required super.mainAxisSpacing,
    required super.crossAxisSpacing,
  });

  final ValueGetter<int?> staleIndexToInject;

  @override
  void collectGarbage(int leadingGarbage, int trailingGarbage) {
    final staleIndex = staleIndexToInject();
    if (leadingGarbage > 0 && staleIndex != null && firstChild != null) {
      (firstChild!.parentData! as SliverMasonryGridParentData).crossAxisIndex =
          staleIndex;
    }
    super.collectGarbage(leadingGarbage, trailingGarbage);
  }
}
