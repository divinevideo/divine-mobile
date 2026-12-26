// ABOUTME: How much of the screen the captions editor's panel takes.
// ABOUTME: Shared by the panel and the editor, which keeps that space free.

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The share of the height between the system bars the panel takes.
const _heightShare = 0.55;

/// What stays visible of the panel above the keyboard: the playback bar and
/// the caption being typed in.
const _heightAboveKeyboard = 236.0;

/// The least height the video keeps above the panel and the keyboard.
const _minPreviewHeight = 160.0;

/// The height of the captions editor's panel, down to the bottom of the
/// screen.
///
/// The panel stays put while the keyboard slides over its lower part, and
/// moves up only once the keyboard would leave too little of it.
double captionsEditorPanelHeight(BuildContext context) {
  final viewPadding = MediaQuery.viewPaddingOf(context);
  final keyboard = MediaQuery.viewInsetsOf(context).bottom;
  final available = MediaQuery.sizeOf(context).height - viewPadding.top;
  final resting =
      (available - viewPadding.bottom) * _heightShare + viewPadding.bottom;
  if (keyboard <= 0) return resting;
  final aboveKeyboard = math.min(
    MediaQuery.textScalerOf(context).scale(_heightAboveKeyboard),
    math.max(0.0, available - keyboard - _minPreviewHeight),
  );
  return math.max(resting, keyboard + aboveKeyboard);
}

/// The shape the preview is sized for beside a side panel: a vertical video,
/// what the editor makes most. Other shapes fit inside it.
const double _sidePreviewAspectRatio = 9 / 16;

/// The largest share of the width the preview takes beside a side panel, so
/// the panel keeps room for its controls.
const _maxSidePreviewWidthShare = 0.5;

/// The width of what sits beside the preview in a wide landscape window that
/// leaves the editor [size]: the timeline, or the captions editor's panel in
/// its place.
double videoEditorSidePanelWidth(Size size) =>
    size.width -
    math.min(
      size.height * _sidePreviewAspectRatio,
      size.width * _maxSidePreviewWidthShare,
    );
