// ABOUTME: Defensive masonry grid wrappers that clamp stale column indices
// ABOUTME: before RenderSliverMasonryGrid indexes its per-column offset list

import 'package:flutter/widgets.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

/// A [RenderSliverMasonryGrid] that clamps out-of-range
/// [SliverMasonryGridParentData.crossAxisIndex] values before layout reads
/// them.
///
/// Upstream `RenderSliverMasonryGrid.performLayout` allocates a `scrollOffsets`
/// list of length `crossAxisCount` and indexes it directly with each child's
/// `crossAxisIndex` while scanning live children, after restoring recycled
/// leading children, and when updating column offsets for the earliest useful
/// child. If a child retains an out-of-range column index, indexing throws a
/// [RangeError] and can leave a newly inserted leading child without a
/// `layoutOffset`, causing follow-on paint and hit-test failures.
///
/// Clamping prevents the out-of-range crash and preserves a non-null
/// `layoutOffset`. It keeps indices in bounds but does not make arbitrary stale
/// history lay out correctly: a clamped child can share a column, and the
/// first child keeps its clamped column until upstream positions it again,
/// which can take more than one frame.
class SafeRenderSliverMasonryGrid extends RenderSliverMasonryGrid {
  /// Creates a guarded masonry sliver render object.
  SafeRenderSliverMasonryGrid({
    required super.childManager,
    required super.gridDelegate,
    required super.mainAxisSpacing,
    required super.crossAxisSpacing,
  });

  int _activeCrossAxisCount = 0;

  @override
  void performLayout() {
    final crossAxisCount = gridDelegate.getCrossAxisCount(
      constraints,
      crossAxisSpacing,
    );
    _activeCrossAxisCount = crossAxisCount;
    if (crossAxisCount > 0) {
      _clampLiveChildColumnIndices(crossAxisCount);
    }
    super.performLayout();
  }

  @override
  RenderBox? insertAndLayoutLeadingChild(
    BoxConstraints childConstraints, {
    bool parentUsesSize = false,
  }) {
    final child = super.insertAndLayoutLeadingChild(
      childConstraints,
      parentUsesSize: parentUsesSize,
    );
    if (child != null && _activeCrossAxisCount > 0) {
      _clampChildColumnIndex(child, _activeCrossAxisCount);
    }
    return child;
  }

  void _clampLiveChildColumnIndices(int crossAxisCount) {
    var child = firstChild;
    while (child != null) {
      _clampChildColumnIndex(child, crossAxisCount);
      child = childAfter(child);
    }
  }

  void _clampChildColumnIndex(RenderBox child, int crossAxisCount) {
    final parentData = child.parentData;
    if (parentData is! SliverMasonryGridParentData) return;
    final index = parentData.crossAxisIndex;
    if (index == null) return;
    final maxIndex = crossAxisCount - 1;
    if (index < 0 || index > maxIndex) {
      parentData.crossAxisIndex = index.clamp(0, maxIndex);
    }
  }
}

/// Guarded [SliverMasonryGrid] subclass (default and `.count` constructors)
/// backed by [SafeRenderSliverMasonryGrid].
class SafeSliverMasonryGrid extends SliverMasonryGrid {
  /// Creates a guarded masonry sliver with an explicit [gridDelegate] and
  /// [delegate].
  const SafeSliverMasonryGrid({
    required super.delegate,
    required super.gridDelegate,
    super.key,
    super.mainAxisSpacing,
    super.crossAxisSpacing,
  });

  /// Creates a guarded masonry sliver with a fixed [crossAxisCount].
  SafeSliverMasonryGrid.count({
    required super.crossAxisCount,
    required super.itemBuilder,
    super.key,
    super.childCount,
    super.mainAxisSpacing,
    super.crossAxisSpacing,
  }) : super.count();

  @override
  SafeRenderSliverMasonryGrid createRenderObject(BuildContext context) {
    final element = context as SliverMultiBoxAdaptorElement;
    return SafeRenderSliverMasonryGrid(
      childManager: element,
      gridDelegate: gridDelegate,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
    );
  }
}

/// Guarded [MasonryGridView] subclass (`.count` constructor) whose sliver
/// layout uses [SafeSliverMasonryGrid].
class SafeMasonryGridView extends MasonryGridView {
  /// Creates a scrollable masonry grid with a fixed [crossAxisCount] backed by
  /// [SafeSliverMasonryGrid].
  SafeMasonryGridView.count({
    required super.crossAxisCount,
    required super.itemBuilder,
    super.key,
    super.scrollDirection,
    super.reverse,
    super.controller,
    super.primary,
    super.physics,
    super.shrinkWrap,
    super.padding,
    super.mainAxisSpacing,
    super.crossAxisSpacing,
    super.itemCount,
    super.addAutomaticKeepAlives,
    super.addRepaintBoundaries,
    super.addSemanticIndexes,
    super.cacheExtent,
    super.semanticChildCount,
    super.dragStartBehavior,
    super.keyboardDismissBehavior,
    super.restorationId,
    super.clipBehavior,
  }) : super.count();

  @override
  Widget buildChildLayout(BuildContext context) {
    return SafeSliverMasonryGrid(
      delegate: childrenDelegate,
      gridDelegate: gridDelegate,
      mainAxisSpacing: mainAxisSpacing,
      crossAxisSpacing: crossAxisSpacing,
    );
  }
}
