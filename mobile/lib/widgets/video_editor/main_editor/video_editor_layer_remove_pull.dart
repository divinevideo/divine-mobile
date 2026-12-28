// ABOUTME: Pulls the dragged text or sticker into the trash it is held over.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart' hide Layer;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show Layer;

/// Shrinks [layer] into the trash while it is held over it, and lets it out
/// to the finger again when it moves on.
///
/// Wraps every layer on the canvas and changes only how it is painted: the
/// layer itself stays under the finger, so nothing has to be put back.
class VideoEditorLayerRemovePull extends StatelessWidget {
  const VideoEditorLayerRemovePull({
    required this.layer,
    required this.child,
    super.key,
  });

  /// How long the layer takes into the trash, and the trash to turn red.
  static const duration = Duration(milliseconds: 220);

  final Layer layer;

  /// The layer, laid out with its center in its top-left corner.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scope = VideoEditorScope.of(context);
    final isOverTrash = context.select(
      (VideoEditorMainBloc bloc) => bloc.state.isLayerOverRemoveArea,
    );
    final isPulled = isOverTrash && scope.editor?.selectedLayer?.id == layer.id;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isPulled ? 1 : 0),
      duration: duration.autoReduceMotion(context),
      curve: Curves.easeInOutCubic,
      child: child,
      builder: (context, pull, child) =>
          _Pull(pull: pull, trashKey: scope.removeAreaKey, child: child),
    );
  }
}

class _Pull extends SingleChildRenderObjectWidget {
  const _Pull({required this.pull, required this.trashKey, super.child});

  /// 0 where the finger holds the layer, 1 in the trash.
  final double pull;
  final GlobalKey trashKey;

  @override
  _RenderPull createRenderObject(BuildContext context) =>
      _RenderPull(pull, trashKey);

  @override
  void updateRenderObject(BuildContext context, _RenderPull renderObject) {
    renderObject.update(pull, trashKey);
  }
}

/// Finds the trash while painting, once this frame's layout is done, so the
/// layer keeps still in it however the finger moves.
class _RenderPull extends RenderProxyBox {
  _RenderPull(this._pull, this._trashKey);

  /// The longest side of a layer in the trash, against the trash's own.
  static const _restingShare = 0.25;

  double _pull;
  GlobalKey _trashKey;

  void update(double pull, GlobalKey trashKey) {
    final isResting = pull == 0 && _pull == 0;
    _pull = pull;
    _trashKey = trashKey;
    if (!isResting) markNeedsPaint();
  }

  Matrix4? get _transform {
    if (_pull == 0 || size.isEmpty) return null;
    final trash = _trashKey.currentContext?.findRenderObject();
    if (trash is! RenderBox || !trash.hasSize) return null;

    Offset toLocal(Offset inTrash) =>
        globalToLocal(trash.localToGlobal(inTrash));
    final center = toLocal(trash.size.center(Offset.zero));
    final width =
        (toLocal(trash.size.topRight(Offset.zero)) - toLocal(Offset.zero))
            .distance;
    final scale = lerpDouble(
      1,
      math.min(1, width * _restingShare / size.longestSide),
      _pull,
    )!;
    return Matrix4.translationValues(center.dx * _pull, center.dy * _pull, 0)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final pull = _transform;
    if (pull != null) transform.multiply(pull);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final transform = _transform;
    if (transform == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      transform,
      super.paint,
      oldLayer: layer as TransformLayer?,
    );
  }
}
