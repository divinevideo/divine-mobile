// ABOUTME: The icon swap shared by the recorder's and the editor's aspect
// ABOUTME: ratio buttons: the crop frame stretches between square and portrait.

import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';

/// Height of the frame in the square and portrait crop glyphs, on their
/// 32-unit grid; both are as wide as each other.
const double _squareFrameHeight = 19;
const double _portraitFrameHeight = 28;

/// Stretches the crop frame between [DivineIconName.cropSquare] and
/// [DivineIconName.cropPortrait]: the outgoing frame grows or shrinks to the
/// incoming one's height while the two cross-fade. [toSquare] says which way
/// the swap goes.
DivineIconSwapTransitionBuilder aspectRatioIconStretch({
  required bool toSquare,
}) {
  final heightRatio = toSquare
      ? _portraitFrameHeight / _squareFrameHeight
      : _squareFrameHeight / _portraitFrameHeight;
  return (child, progress, {required incoming}) {
    // At rest the frame is drawn as is, with no layer.
    if (progress >= 1) return child;
    final eased = Curves.easeOutCubic.transform(progress);
    // The incoming frame starts at the outgoing one's height and the
    // outgoing frame ends at the incoming one's.
    final scaleY = incoming
        ? lerpDouble(heightRatio, 1, eased)!
        : lerpDouble(1, 1 / heightRatio, eased)!;
    return Opacity(
      opacity: incoming ? eased : 1 - eased,
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.diagonal3Values(1, scaleY, 1),
        child: child,
      ),
    );
  };
}
