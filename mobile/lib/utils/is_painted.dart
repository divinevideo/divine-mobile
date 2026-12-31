// ABOUTME: Tells whether a repaint boundary can be read as a picture now.

import 'package:flutter/rendering.dart';

/// Whether [boundary] has no changes left to paint.
///
/// Reading one that does as a picture asserts in debug builds, the only ones
/// that can tell. Release reads its last frame, so this is always `true` there.
bool isPainted(RenderRepaintBoundary boundary) {
  var painted = true;
  assert(() {
    painted = !boundary.debugNeedsPaint;
    return true;
  }(), 'debugNeedsPaint is only readable in debug builds');
  return painted;
}
