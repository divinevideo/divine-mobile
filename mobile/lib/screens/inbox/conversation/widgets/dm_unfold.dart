// ABOUTME: Shows the top part of a row's height, for rows that open up into
// ABOUTME: the thread or fold away from it.

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Shows the top [extent] of [child]'s height, its top first, so a row
/// opening at the bottom of the thread rises into the room it makes, and a
/// row folding away gives its room back. Fully open, it lays [child] out
/// exactly as without it.
class DmUnfold extends SingleChildRenderObjectWidget {
  /// Creates a [DmUnfold] showing [extent], from 0 to 1, of [child].
  const DmUnfold({required this.extent, super.child, super.key});

  /// How much of [child]'s height shows, from 0 to 1.
  final double extent;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderUnfold(extent);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderUnfold).extent = extent;
  }
}

class _RenderUnfold extends RenderProxyBox {
  _RenderUnfold(this._extent);

  double _extent;
  double get extent => _extent;
  set extent(double value) {
    if (value == _extent) return;
    _extent = value;
    markNeedsLayout();
  }

  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(constraints, parentUsesSize: true);
    size = constraints.constrain(
      Size(child.size.width, child.size.height * _extent.clamp(0.0, 1.0)),
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final full = child.getDryLayout(constraints);
    return constraints.constrain(
      Size(full.width, full.height * _extent.clamp(0.0, 1.0)),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      (Offset.zero & size).contains(position) &&
      super.hitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    if (_extent >= 1) {
      _clip.layer = null;
      super.paint(context, offset);
      return;
    }
    _clip.layer = context.pushClipRect(
      needsCompositing,
      offset,
      Offset.zero & size,
      super.paint,
      oldLayer: _clip.layer,
    );
  }

  @override
  void dispose() {
    _clip.layer = null;
    super.dispose();
  }
}
