// ABOUTME: The recorder's clip button as the place the editor grows out of:
// ABOUTME: where its picture is on screen.

import 'package:flutter/widgets.dart';
import 'package:openvine/widgets/video_tile_transition/laid_out_transform_path.dart';

/// Marks the picture on the recorder's clip button, so the editor can open
/// out of it; see [RecorderClipOrigin.find].
class RecorderClipPictureBoundary extends StatelessWidget {
  const RecorderClipPictureBoundary({
    required this.borderRadius,
    required this.child,
    super.key,
  });

  /// The corners [child] is clipped to.
  final BorderRadius borderRadius;

  final Widget child;

  @override
  Widget build(BuildContext context) => child;
}

/// The clip button the editor was opened over.
///
/// Holds the button's render object rather than its rect, so the picture
/// starts wherever the button is in the frame the editor opens in.
class RecorderClipOrigin {
  RecorderClipOrigin._({
    required this.borderRadius,
    required RenderBox box,
    required ModalRoute<Object?> recorder,
  }) : _box = box,
       _recorder = recorder;

  /// The clip button on the page of [recorderContext], or `null` when it is
  /// not laid out or the user asked for less motion: the editor then only
  /// fades in.
  static RecorderClipOrigin? find(BuildContext recorderContext) {
    if (MediaQuery.maybeDisableAnimationsOf(recorderContext) ?? false) {
      return null;
    }
    final recorder = ModalRoute.of(recorderContext);
    final page = recorder?.subtreeContext;
    if (recorder == null || page == null) return null;

    Element? found;
    void visit(Element element) {
      if (found != null) return;
      if (element.widget is RecorderClipPictureBoundary) {
        found = element;
        return;
      }
      element.visitChildElements(visit);
    }

    page.visitChildElements(visit);
    final boundary = found?.widget;
    final box = found?.renderObject;
    if (boundary is! RecorderClipPictureBoundary ||
        box is! RenderBox ||
        !hasLaidOutTransformPath(box)) {
      return null;
    }
    return RecorderClipOrigin._(
      borderRadius: boundary.borderRadius,
      box: box,
      recorder: recorder,
    );
  }

  final BorderRadius borderRadius;
  final RenderBox _box;
  final ModalRoute<Object?> _recorder;

  /// Whether the recorder is what the user sees once [editor], which is
  /// closing, is gone, and the picture has the button to come back to.
  bool isUncoveredBy(ModalRoute<Object?> editor) =>
      rect != null &&
      // A popped editor still counts as the current page while it is told so.
      (_recorder.isCurrent || (editor.isCurrent && _recorder.isActive));

  /// Where the picture is now, in global coordinates, or `null` once the
  /// button is no longer laid out.
  Rect? get rect => hasLaidOutTransformPath(_box)
      ? _box.localToGlobal(Offset.zero) & _box.size
      : null;
}
