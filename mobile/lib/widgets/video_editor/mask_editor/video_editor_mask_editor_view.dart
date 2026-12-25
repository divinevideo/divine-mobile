// ABOUTME: The shape mask editor over the live canvas: the shape is moved,
// ABOUTME: resized and turned by touch, its look set in a panel below.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show precisionErrorTolerance;
import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:openvine/models/video_editor/editor_mask_points.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/video_editor/mask_editor/mask_points_canvas.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/keyframes/layer_keyframes_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:openvine/widgets/video_editor/video_editor_hint_pill.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show AnimationCurve, LayerMask, LayerMaskKeyframe, LayerMaskShape;

/// Where the masked item sits on screen: the box its mask is measured in, and
/// the transform from that box to the screen.
typedef MaskTargetGeometry = ({Size size, Matrix4 transform});

/// What the mask editor closes with, and reports on every change: the mask to
/// keep, `null` for none, and the color it covers what it hides with, `null`
/// for an item that has no background to pick.
typedef MaskEditorResult = ({LayerMask? mask, Color? backgroundColor});

/// How close, in screen pixels, a touch has to land to a resize handle to
/// grab it rather than move the whole shape.
const double _handleTouchRadius = 32;

/// The radius of a drawn resize handle.
const double _handleRadius = 7;

/// Where the hint starts below the top safe area: under the top bar's 12 dp
/// inset and 40 dp buttons.
const double _hintTopInset = 12 + 40 + 12;

/// How far, in screen pixels, a finger may slip on a point of a custom shape
/// before it moves the point, so picking a point does not nudge it.
const double _pointDragSlop = 4;

/// The space the mask editor's panel leaves above and below what it shows.
const EdgeInsets _panelPadding = EdgeInsets.only(top: 16, bottom: 12);

/// The space the panel leaves at its sides. The row of shapes scrolls through
/// it, out to the edges of the screen.
const double _panelSideInset = 16;

/// How far the panel's text grows with the system text size.
///
/// The panel sits below the canvas, so every line it grows by shrinks the
/// video being masked. Up to this the names fit beside the 32 dp sliders and
/// the 44 dp colors, so only the row of shapes grows.
const double _panelTextScaleLimit = chipLabelTextScaleLimit;

/// The height of the panel's row of shapes: a 52 dp tile, a 6 dp gap and one
/// line of its name, 16 dp at the normal text size.
double _shapeRowHeight(TextScaler textScaler) =>
    52 +
    6 +
    // The name is 12 dp text on a 16 dp line.
    textScaler.clamp(maxScaleFactor: _panelTextScaleLimit).scale(12) * 16 / 12;

/// The height a slider adds to the panel: the slider, as tall as its thumb,
/// and the gap below it.
const double _sliderRowHeight = 32 + 8;

/// The height the background colors add to the panel: one row of color tiles
/// and the gap below it.
const double _backgroundRowHeight = VideoEditorColorRow.height + 8;

/// The space around a setting above the shapes.
const EdgeInsets _settingPadding = .fromLTRB(
  _panelSideInset,
  0,
  _panelSideInset,
  8,
);

/// How long the mask editor's panel takes to grow or shrink when a slider
/// comes or goes.
const Duration videoEditorMaskPanelResizeDuration = Duration(
  milliseconds: 240,
);

/// The height of the mask editor's panel for [mask], above the bottom safe
/// area: the shapes along the bottom and, above them, a slider for each
/// setting [mask] has and, [withBackground], the colors it covers the item
/// with.
///
/// The editor keeps this much free below the canvas while the mask editor is
/// open, so the video sits above the panel instead of under it. The names of
/// the shapes follow [textScaler] up to the panel's cap. A custom shape has no
/// settings until enough of its points are placed.
double videoEditorMaskPanelHeight(
  LayerMask? mask, {
  bool withBackground = false,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final shapeRowHeight = _shapeRowHeight(textScaler);
  if (mask == null || isUnfinishedEditorMask(mask)) {
    return _panelPadding.vertical + shapeRowHeight;
  }
  // Every shape has a softness, and some have corners to round as well.
  final sliders = _showsCorners(mask) ? 2 : 1;
  return _panelPadding.vertical +
      shapeRowHeight +
      sliders * _sliderRowHeight +
      (withBackground ? _backgroundRowHeight : 0);
}

/// The height of the mask editor's panel with every setting it can show, its
/// names following [textScaler] up to the panel's cap.
double videoEditorMaskPanelMaxHeight(TextScaler textScaler) =>
    videoEditorMaskPanelHeight(
      const LayerMask(shape: LayerMaskShape.rectangle),
      withBackground: true,
      textScaler: textScaler,
    );

/// Whether the panel offers how round the corners of [mask] are.
bool _showsCorners(LayerMask? mask) => switch (mask?.shape) {
  LayerMaskShape.rectangle || LayerMaskShape.custom => true,
  _ => false,
};

/// The mask editor itself.
///
/// The editor shows through: the mask is drawn on the item as it changes,
/// through [onChanged], and its outline over it. One finger moves the shape,
/// two resize and turn it, and the handles on its sides stretch it. The
/// panel picks the shape, how soft its edge is, how round the corners of a
/// rectangle or a custom shape are, whether it is inverted and, for an item
/// with a background, the color it covers the rest with. The top bar cancels
/// or confirms; confirming pops a [MaskEditorResult].
///
/// A custom shape is drawn first: each touch places a point, and a tap on the
/// first one closes the shape. Its points can then be dragged, removed from
/// the top bar and added in the middle of an edge. Switching to another shape
/// and back brings it back; removing the mask is what lets a new one be drawn.
///
/// The shape it edits is the mask at [keyframeTime]. Once the mask has
/// keyframes, moving, resizing, turning or softening the shape changes the
/// keyframe there, adding one when there is none, as moving a keyframed
/// layer on the canvas does; the shape, its corners and the inversion stay
/// the same throughout. The keyframe button in the top bar opens the
/// keyframe sheet, which adds or removes the keyframe there and eases the
/// change to the next one.
@visibleForTesting
class VideoEditorMaskEditorView extends StatefulWidget {
  /// Creates a [VideoEditorMaskEditorView].
  const VideoEditorMaskEditorView({
    required this.initialMask,
    required this.resolveGeometry,
    required this.canvasChanges,
    required this.onChanged,
    this.keyframeTime = Duration.zero,
    this.initialBackgroundColor,
    this.drawingMask,
    super.key,
  });

  /// The mask the item has when the editor opens, or `null` for none.
  final LayerMask? initialMask;

  /// The playhead, measured like the mask's keyframes from the start of the
  /// item: where the mask is shown, and edited when it has keyframes.
  final Duration keyframeTime;

  /// The color the mask covers what it hides with when the editor opens, or
  /// `null` when the item has none to pick: an overlay shows what lies
  /// beneath it.
  final Color? initialBackgroundColor;

  /// The mask the item has while a custom shape is being drawn on it: `null`
  /// to show all of it, so the shape can be traced.
  final LayerMask? drawingMask;

  /// Reads where the item sits on screen right now, or `null` while it
  /// cannot be measured.
  final MaskTargetGeometry? Function() resolveGeometry;

  /// Fires whenever the canvas moves, resizes or zooms.
  final Listenable canvasChanges;

  /// Called with every change, so the item shows it.
  final ValueChanged<MaskEditorResult> onChanged;

  @override
  State<VideoEditorMaskEditorView> createState() =>
      _VideoEditorMaskEditorViewState();
}

enum _Drag { move, width, height, point }

class _VideoEditorMaskEditorViewState extends State<VideoEditorMaskEditorView> {
  /// The whole mask, with its keyframes.
  late LayerMask? _mask = widget.initialMask;
  late Color? _backgroundColor = widget.initialBackgroundColor;
  bool _refreshScheduled = false;

  /// The points placed so far while a custom shape is being drawn, in
  /// fractions of the item's box; `null` while none is.
  List<Offset>? _drawing;

  /// The custom shape drawn or found in this editor, which picking another
  /// shape keeps and removing the mask forgets.
  late LayerMask? _customMask = _asCustom(widget.initialMask);

  /// Whether the mask is another shape that was only picked in place of
  /// [_customMask], not moved, resized or turned since. The custom shape then
  /// takes every other change along ([_change]) and comes back as it is.
  bool _standsInForCustom = false;

  /// The mask that stood in for [_customMask] until it was moved, resized or
  /// turned. What changed since tells what to do to the custom shape.
  LayerMask? _lastStandIn;

  /// The point of the custom shape touched last, which the top bar can remove.
  int? _selectedPoint;

  /// Whether the shape was just drawn, so what its points can do is shown.
  bool _showsPointsHint = false;

  static LayerMask? _asCustom(LayerMask? mask) =>
      mask?.shape == LayerMaskShape.custom ? mask : null;

  /// The mask as it shows at the playhead, which is what is edited.
  LayerMask? get _shown => _mask?.at(widget.keyframeTime);

  /// Whether the playhead sits on one of the mask's keyframes.
  bool get _isOnKeyframe =>
      (_mask?.keyframeIndexAt(
            widget.keyframeTime,
            tolerance: VideoEditorConstants.keyframeTolerance,
          ) ??
          -1) >=
      0;

  /// Index of the keyframe of [mask] whose curve eases it at the playhead: the
  /// one there or else the last one before it, held between the first and the
  /// second to last. `null` while it has fewer than two keyframes.
  int? _segmentIndexOf(LayerMask mask) {
    if (mask.keyframes.length < 2) return null;
    // The next one can be as close as the tolerance too.
    final there = mask.keyframeIndexAt(
      widget.keyframeTime,
      tolerance: VideoEditorConstants.keyframeTolerance,
    );
    final index = there >= 0
        ? there
        : mask.keyframes.lastIndexWhere((k) => k.time <= widget.keyframeTime);
    return index.clamp(0, mask.keyframes.length - 2);
  }

  _Drag? _drag;
  LayerMask? _dragStartMask;
  Offset _dragStartLocal = Offset.zero;
  int _dragPointers = 0;
  double _scaleBase = 1;
  double _rotationBase = 0;

  /// The points when the drag of one of them began, in fractions of the item's
  /// box, which can be resized meanwhile, and which one is dragged from where
  /// on screen.
  List<Offset> _dragStartPoints = const [];
  int _dragPoint = 0;
  Offset _dragStartTouch = Offset.zero;

  /// Whether the drag has moved the point yet, and how far the finger has been
  /// from where it landed.
  bool _hasMovedPoint = false;
  double _pointTravel = 0;

  /// Whether the drag changed the outline, by moving its point or by adding it
  /// on an edge, which bends round corners beside it.
  bool _hasReshaped = false;

  /// Puts back what touching a point changed, for a second finger that turns
  /// the touch into a pinch.
  VoidCallback? _undoPointTouch;

  /// The fingers on the canvas, and whether there was more than one since the
  /// first landed.
  int _pointers = 0;
  bool _isMultiTouch = false;

  @override
  void initState() {
    super.initState();
    widget.canvasChanges.addListener(_scheduleRefresh);
    // The canvas is mid-resize when the editor opens: the timeline is still
    // collapsing, so the first measurable frame comes after this one.
    addPostFrameCallbackIfMounted(() => setState(() {}));
  }

  @override
  void dispose() {
    widget.canvasChanges.removeListener(_scheduleRefresh);
    super.dispose();
  }

  /// Redraws after the frame the canvas changed in, as the slide point
  /// picker does: the notification arrives while the canvas lays itself out.
  void _scheduleRefresh() {
    if (_refreshScheduled) return;
    _refreshScheduled = true;
    addPostFrameCallbackIfMounted(() {
      _refreshScheduled = false;
      setState(() {});
    });
  }

  MaskEditorResult get _result => (
    mask: _drawing == null ? _mask : widget.drawingMask,
    backgroundColor: _backgroundColor,
  );

  /// Shows [mask], which ends drawing a custom shape.
  void _setMask(LayerMask? mask) {
    if (mask == _mask && _drawing == null) return;
    setState(() {
      _mask = mask;
      _drawing = null;
      _customMask = _asCustom(mask) ?? _customMask;
      if (mask?.shape != LayerMaskShape.custom) _selectedPoint = null;
      if (_customMask == mask) _standsInForCustom = false;
    });
    widget.onChanged(_result);
  }

  void _setBackgroundColor(Color color) {
    if (color == _backgroundColor) return;
    setState(() => _backgroundColor = color);
    widget.onChanged(_result);
  }

  /// How close to the playhead a keyframe of [mask] has to be to be changed
  /// instead of adding one.
  Duration _toleranceFor(LayerMask mask) =>
      // Exactly there where the mask is nothing: changing a keyframe next to it
      // could leave it so.
      isCollapsedEditorMask(mask.at(widget.keyframeTime))
      ? Duration.zero
      : VideoEditorConstants.keyframeTolerance;

  /// Moves, resizes or turns the shape to [shown] at the playhead: as the mask
  /// itself, or as its keyframe there when it has keyframes.
  void _moveTo(LayerMask shown) {
    final mask = _mask;
    if (shown != _shown && _standsInForCustom) {
      _standsInForCustom = false;
      _lastStandIn = mask;
    }
    if (mask == null || !mask.hasKeyframes) return _setMask(shown);
    _setMask(
      mask.withKeyframeAt(
        widget.keyframeTime,
        geometry: shown,
        tolerance: _toleranceFor(mask),
      ),
    );
  }

  /// Makes a [change] to the mask that leaves the shape where it is, and to the
  /// custom shape it only stands in for.
  void _change(LayerMask Function(LayerMask mask) change) {
    final (mask, custom) = (_mask, _customMask);
    if (mask == null) return;
    if (_standsInForCustom && custom != null) _customMask = change(custom);
    _setMask(change(mask));
  }

  /// [mask] with its edge as soft as [feather] at the playhead.
  LayerMask _withFeather(LayerMask mask, double feather) {
    if (!mask.hasKeyframes) return mask.copyWith(feather: feather);
    final time = widget.keyframeTime;
    final tolerance = _toleranceFor(mask);
    final index = mask.keyframeIndexAt(time, tolerance: tolerance);
    // A keyframe close by keeps its place; what shows here lies beside it.
    final geometry = index < 0
        ? mask.at(time)
        : mask.at(mask.keyframes[index].time);
    return mask.withKeyframeAt(
      time,
      geometry: geometry.copyWith(feather: feather),
      tolerance: tolerance,
    );
  }

  // The settings of a shape are still on screen for a moment once another one
  // is being drawn, which they must not end.

  void _setFeather(double feather) {
    if (_drawing != null) return;
    _endTouch();
    _change((mask) => _withFeather(mask, feather));
  }

  // The corners and the inversion stay the same throughout, so they change the
  // whole mask rather than a keyframe.

  void _setCornerRadius(double corners) {
    if (_drawing != null) return;
    _endTouch();
    final mask = _mask?.copyWith(cornerRadius: corners);
    final geometry = widget.resolveGeometry();
    // Round corners pull the outline in, which can take the last of a custom
    // shape off the item.
    _setMask(
      mask != null && geometry != null && mask.shape == LayerMaskShape.custom
          ? _fitPoints(mask, geometry.size)
          : mask,
    );
  }

  void _toggleInvert() {
    if (_drawing != null) return;
    _endTouch();
    _change((mask) => mask.copyWith(invert: !mask.invert));
  }

  /// Lets go of what a finger is dragging, for a button another finger taps:
  /// the drag would go on from the mask as it was before.
  void _endTouch() {
    _endDrag();
    _undoPointTouch = null;
  }

  /// Ends the drag, bringing the shape back onto the item if the point that
  /// was dragged or added took it off.
  void _endDrag() {
    final reshaped = _drag == _Drag.point && _hasReshaped && _drawing == null;
    _drag = null;
    _dragStartMask = null;
    if (reshaped) _keepOnItem();
  }

  /// Shows [next], another shape picked for the mask.
  void _switchTo(LayerMask next) {
    final standsIn = _standsInForCustom || _asCustom(_mask) != null;
    _setMask(next);
    _standsInForCustom = standsIn;
  }

  void _selectShape(LayerMaskShape? shape) {
    _endTouch();
    final mask = _mask;
    if (shape == null) {
      _customMask = null;
      return _setMask(null);
    }
    if (shape == LayerMaskShape.custom) return _selectCustomShape();
    // The mask the item had before a custom shape was started on it.
    if (shape == mask?.shape) return _setMask(mask);
    final geometry = widget.resolveGeometry();
    final switched = editorMaskForShape(
      shape,
      boxSize: geometry?.size ?? Size.zero,
      previous: _shown,
    );
    // Keyframes keep where the shape is and how big it is at each of them;
    // only the shape and its corners change.
    if (mask != null && mask.hasKeyframes) {
      final reshaped = mask.copyWith(
        shape: shape,
        cornerRadius: switched.cornerRadius,
        points: switched.points,
      );
      // A custom shape and a linear one may hang off the item, which no other
      // shape can.
      final canHangOff = switch (mask.shape) {
        LayerMaskShape.custom || LayerMaskShape.linear => true,
        _ => false,
      };
      return _switchTo(
        geometry != null && canHangOff
            ? fitEditorMaskKeyframes(reshaped, geometry.size)
            : reshaped,
      );
    }
    _switchTo(switched);
  }

  /// Brings back the custom shape drawn before, or starts drawing one.
  void _selectCustomShape() {
    final mask = _mask;
    if (_drawing != null || mask?.shape == LayerMaskShape.custom) return;
    final custom = _customMask;
    if (mask == null || custom == null) {
      setState(() => _drawing = const []);
      return widget.onChanged(_result);
    }
    if (_standsInForCustom) return _setMask(custom);
    if (!mask.hasKeyframes && !custom.hasKeyframes) {
      return _setMask(
        custom.copyWith(feather: mask.feather, invert: mask.invert),
      );
    }
    _setMask(
      _fitPoints(
        _movedLike(custom, mask, from: _lastStandIn ?? mask),
        widget.resolveGeometry()?.size ?? Size.zero,
      ),
    );
  }

  /// [custom] moved, resized and turned as [other] was since it was [from],
  /// at each keyframe of [other]. One that was left alone keeps the custom
  /// shape as it was then.
  static LayerMask _movedLike(
    LayerMask custom,
    LayerMask other, {
    required LayerMask from,
  }) {
    if (!other.hasKeyframes) {
      return custom
          .withKeyframes(const [])
          .copyWith(
            feather: other.feather,
            invert: other.invert,
          );
    }
    double scaled(double length, double from, double to) =>
        from == 0 ? length : length * to / from;
    LayerMaskKeyframe moved(LayerMaskKeyframe keyframe) {
      final shape = custom.at(keyframe.time);
      final before = from.at(keyframe.time);
      final (now, then) = (keyframe.size, before.size);
      return keyframe.copyWith(
        center: shape.center + (keyframe.center - before.center),
        size: now == then
            ? shape.size
            : clampEditorMaskSize(
                Size(
                  scaled(shape.size.width, then.width, now.width),
                  scaled(shape.size.height, then.height, now.height),
                ),
              ),
        rotation: shape.rotation + (keyframe.rotation - before.rotation),
      );
    }

    return custom.copyWith(invert: other.invert).withKeyframes([
      for (final keyframe in other.keyframes) moved(keyframe),
    ]);
  }

  /// Whether the points placed so far make a shape.
  bool get _canFinishDrawing => (_drawing?.length ?? 0) >= editorMaskMinPoints;

  /// Closes the shape being drawn and shows the item through it.
  void _finishDrawing() {
    final geometry = widget.resolveGeometry();
    if (geometry == null || geometry.size.isEmpty || !_canFinishDrawing) return;
    _showsPointsHint = true;
    _setMask(
      _fitPoints(
        withEditorMaskPoints(
          editorMaskToDraw(_mask),
          _drawingOn(geometry.size),
          boxSize: geometry.size,
          time: widget.keyframeTime,
        ),
        geometry.size,
      ),
    );
  }

  /// The points placed so far, in pixels of an item's box of [boxSize].
  List<Offset> _drawingOn(Size boxSize) =>
      _pointsOn(boxSize, _drawing ?? const []);

  void _setDrawing(List<Offset> points, Size boxSize) =>
      setState(() => _drawing = _fractionsOf(points, boxSize));

  static List<Offset> _pointsOn(Size boxSize, List<Offset> fractions) => [
    for (final point in fractions)
      Offset(point.dx * boxSize.width, point.dy * boxSize.height),
  ];

  static List<Offset> _fractionsOf(List<Offset> points, Size boxSize) => [
    for (final point in points)
      Offset(point.dx / boxSize.width, point.dy / boxSize.height),
  ];

  void _removeLastDrawnPoint() {
    final points = _drawing;
    if (points == null || points.isEmpty) return;
    _endTouch();
    setState(() => _drawing = points.sublist(0, points.length - 1));
  }

  /// Whether the point touched last can go and still leave a shape.
  bool get _canDeletePoint =>
      _drawing == null &&
      _selectedPoint != null &&
      (_mask?.points.length ?? 0) > editorMaskMinPoints;

  void _deleteSelectedPoint() {
    _endTouch();
    final index = _selectedPoint;
    final mask = _mask;
    final geometry = widget.resolveGeometry();
    if (index == null || mask == null || geometry == null) return;
    if (!_canDeletePoint) return;
    _selectedPoint = null;
    if (mask.hasKeyframes) {
      // The other points stay as they are at every keyframe.
      _setMask(mask.copyWith(points: [...mask.points]..removeAt(index)));
    } else {
      _setPoints(
        editorMaskPointsOn(mask, geometry.size)..removeAt(index),
        geometry.size,
      );
    }
    _keepOnItem();
  }

  /// Gives the custom shape [points], in pixels of an item's box of
  /// [boxSize], as it shows at the playhead.
  void _setPoints(List<Offset> points, Size boxSize) {
    final mask = _mask;
    if (mask == null) return;
    _setMask(
      withEditorMaskPoints(
        mask,
        points,
        boxSize: boxSize,
        time: widget.keyframeTime,
      ),
    );
  }

  /// Whether the editor was left, which lets go of a point still held: the
  /// item has its mask of before back by then.
  bool get _isLeft => !(ModalRoute.of(context)?.isActive ?? true);

  /// Brings the shape back onto the item once its points left it: nothing of
  /// the item would show.
  void _keepOnItem() {
    if (_isLeft) return;
    final mask = _mask;
    final geometry = widget.resolveGeometry();
    if (mask == null || geometry == null) return;
    _setMask(_fitPoints(mask, geometry.size));
  }

  /// [mask] on the item of [boxSize] at each of its keyframes, with its points
  /// where they were put at the playhead.
  ///
  /// Moving the keyframes around the playhead would move the shape there too,
  /// so it gets a keyframe of its own then.
  LayerMask _fitPoints(LayerMask mask, Size boxSize) {
    final fitted = fitEditorMaskKeyframes(mask, boxSize);
    if (!mask.hasKeyframes || boxSize.isEmpty) return fitted;
    final time = widget.keyframeTime;
    final shown = fitEditorMask(mask.at(time), boxSize);
    final moved = fitted.at(time).center - shown.center;
    if (moved.distance < precisionErrorTolerance) return fitted;
    return fitted.withKeyframeAt(
      time,
      geometry: shown,
      tolerance: Duration.zero,
    );
  }

  /// Adds a keyframe at the playhead that holds the mask as it shows there,
  /// or removes the one there, leaving the mask as it showed.
  void _toggleKeyframe() {
    const tolerance = VideoEditorConstants.keyframeTolerance;
    final time = widget.keyframeTime;
    final isOnKeyframe = _isOnKeyframe;
    _change(
      (mask) => isOnKeyframe
          ? mask.withoutKeyframeAt(time, tolerance: tolerance)
          : mask.withKeyframeAt(
              time,
              geometry: mask.at(time),
              tolerance: tolerance,
            ),
    );
  }

  /// Eases the change from the keyframe at or before the playhead to the
  /// next one along [curve].
  void _selectCurve(AnimationCurve curve) => _change((mask) {
    final index = _segmentIndexOf(mask);
    if (index == null) return mask;
    final keyframes = [...mask.keyframes];
    keyframes[index] = keyframes[index].copyWith(curve: curve);
    return mask.withKeyframes(keyframes);
  });

  /// Opens the keyframe sheet of the mask: a line on how mask keyframes work,
  /// the button that adds the keyframe at the playhead or removes the one
  /// there, and the curve of the change the playhead is in.
  ///
  /// The button closes the sheet, so the shape can be changed right away.
  Future<void> _editKeyframes() async {
    final mask = _mask;
    if (mask == null) return;
    final l10n = context.l10n;
    final segment = _segmentIndexOf(mask);
    BuildContext? sheetContext;
    await VineBottomSheet.show<void>(
      context: context,
      expanded: false,
      scrollable: false,
      isScrollControlled: true,
      // Clear, so the change is judged on the item itself.
      barrierColor: VineTheme.transparent,
      title: Text(
        l10n.videoEditorKeyframesLabel,
        style: VineTheme.titleMediumFont(
          color: context.vineColors.primaryText,
        ),
      ),
      body: Builder(
        builder: (context) {
          sheetContext = context;
          return LayerKeyframesSheet(
            hint: l10n.videoEditorShapeMaskKeyframesHint,
            isOnKeyframe: _isOnKeyframe,
            opacity: null,
            segment: segment == null
                ? null
                : (
                    from: segment + 1,
                    curve: mask.keyframes[segment].curve,
                    effect: null,
                  ),
            allowsEffects: false,
            onToggleKeyframe: () {
              _toggleKeyframe();
              final routeContext = sheetContext;
              if (routeContext != null) Navigator.of(routeContext).pop();
            },
            // A mask has no opacity and plays no effect.
            onOpacityChanged: (_) {},
            onEffectChanged: (_) {},
            onCurveSelected: _selectCurve,
          );
        },
      ),
    );
  }

  void _onPointerDown(PointerDownEvent event) {
    _pointers++;
    _isMultiTouch = _pointers > 1;
    if (_showsPointsHint) setState(() => _showsPointsHint = false);
    // The first finger of a pinch is not meant to place, pick or move a point,
    // but slips a little before the second one lands.
    if (_isMultiTouch && _pointTravel < kTouchSlop) _undoPointTouch?.call();
    _undoPointTouch = null;
  }

  void _onPointerUp(PointerEvent event) =>
      _pointers = math.max(0, _pointers - 1);

  /// Places a point of the shape being drawn where [touch] lands, or picks up
  /// the one already there.
  void _startDrawingTouch(MaskTargetGeometry geometry, Offset touch) {
    if (_isMultiTouch || geometry.size.isEmpty) return;
    final points = _drawingOn(geometry.size);
    final onScreen = [
      for (final point in points) maskScreenPoint(geometry, point),
    ];
    final before = _drawing;
    final hit = hitMaskPoint(onScreen, touch, includeEdges: false);
    if (hit != null) {
      _startPointDrag(points, geometry.size, hit.index, touch);
      _undoPointTouch = () => setState(() => _drawing = before);
      return;
    }
    final local = maskLocalPoint(geometry, touch);
    if (local == null) return;
    // A point may lie beside the item: around a small one like a text, the
    // shape is drawn from the outside.
    points.add(local);
    _setDrawing(points, geometry.size);
    _startPointDrag(points, geometry.size, points.length - 1, touch);
    _undoPointTouch = () => setState(() => _drawing = before);
  }

  /// Picks up the point of the custom [mask] at [touch], adding one where it
  /// lands on the handle of an edge. Returns whether there was either; not
  /// where the shape has shrunk to nothing, with its points on one spot.
  bool _startPointTouch(
    LayerMask mask,
    MaskTargetGeometry geometry,
    Offset touch,
  ) {
    if (isCollapsedEditorMask(mask)) return false;
    final points = editorMaskPointsOn(mask, geometry.size);
    final hit = hitMaskPoint([
      for (final point in points) maskScreenPoint(geometry, point),
    ], touch);
    if (hit == null) return false;
    final (mask: before, selected: selectedBefore) = (
      mask: _mask,
      selected: _selectedPoint,
    );
    var index = hit.index;
    if (hit.isOnEdge) {
      final middle = editorMaskEdgeMiddles(points)[index];
      points.insert(++index, middle);
      _setPoints(points, geometry.size);
    }
    _startPointDrag(points, geometry.size, index, touch);
    _hasReshaped = hit.isOnEdge;
    setState(() => _selectedPoint = index);
    _undoPointTouch = () {
      _hasReshaped = false;
      _setMask(before);
      setState(() => _selectedPoint = selectedBefore);
    };
    return true;
  }

  void _startPointDrag(
    List<Offset> points,
    Size boxSize,
    int index,
    Offset touch,
  ) {
    _drag = _Drag.point;
    _dragStartPoints = _fractionsOf(points, boxSize);
    _dragPoint = index;
    _dragStartTouch = touch;
    _hasMovedPoint = false;
    _hasReshaped = false;
    _pointTravel = 0;
  }

  /// Whether letting go of the point being touched closes the shape: a tap on
  /// the first one, once there are enough.
  bool get _closesDrawing =>
      _drag == _Drag.point &&
      _dragPoint == 0 &&
      !_hasMovedPoint &&
      _canFinishDrawing;

  /// Moves the point being dragged as far as the finger has moved to [touch].
  void _dragPointTo(MaskTargetGeometry geometry, Offset touch) {
    if (_isMultiTouch || geometry.size.isEmpty) return;
    final distance = (touch - _dragStartTouch).distance;
    _pointTravel = math.max(_pointTravel, distance);
    // A tap that closes the shape may slip as far as any other tap.
    final slop = _closesDrawing ? kTouchSlop : _pointDragSlop;
    if (!_hasMovedPoint && distance < slop) return;
    final from = maskLocalPoint(geometry, _dragStartTouch);
    final to = maskLocalPoint(geometry, touch);
    if (from == null || to == null) return;
    _hasMovedPoint = true;
    _hasReshaped = true;
    final points = _pointsOn(geometry.size, _dragStartPoints);
    points[_dragPoint] += to - from;
    if (_drawing == null) {
      _setPoints(points, geometry.size);
    } else {
      _setDrawing(points, geometry.size);
    }
  }

  void _onScaleStart(ScaleStartDetails details) {
    // A pinch or scroll on a trackpad puts no pointer down.
    if (details.pointerCount > 1) _isMultiTouch = true;
    final geometry = widget.resolveGeometry();
    if (geometry == null) return;
    if (_drawing != null) {
      return _startDrawingTouch(geometry, details.focalPoint);
    }
    final mask = _shown;
    if (mask == null) return;
    final local = maskLocalPoint(geometry, details.focalPoint);
    if (local == null) return;

    if (mask.shape == LayerMaskShape.custom) {
      if (!_isMultiTouch &&
          _startPointTouch(mask, geometry, details.focalPoint)) {
        return;
      }
      if (_selectedPoint != null) setState(() => _selectedPoint = null);
    }
    var drag = _Drag.move;
    if (details.pointerCount == 1 && _hasSideHandles(mask)) {
      final handles = maskHandles(mask, geometry.size);
      final touch = details.focalPoint;
      final toWidth =
          (maskScreenPoint(geometry, handles.width) - touch).distance;
      final toHeight =
          (maskScreenPoint(geometry, handles.height) - touch).distance;
      if (math.min(toWidth, toHeight) <= _handleTouchRadius) {
        drag = toWidth <= toHeight ? _Drag.width : _Drag.height;
      }
    }
    _drag = drag;
    _rebase(mask, local, details.pointerCount, scale: 1, rotation: 0);
  }

  /// Starts measuring the gesture again from [mask] at [local]: when it
  /// begins, and whenever a finger lands or lifts, which jumps the focal
  /// point and restarts the recognizer's scale and turn.
  void _rebase(
    LayerMask mask,
    Offset local,
    int pointers, {
    required double scale,
    required double rotation,
  }) {
    _dragStartMask = mask;
    _dragStartLocal = local;
    _dragPointers = pointers;
    _scaleBase = scale;
    _rotationBase = rotation;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final geometry = widget.resolveGeometry();
    if (geometry == null) return;
    if (_drag == _Drag.point) return _dragPointTo(geometry, details.focalPoint);
    final start = _dragStartMask;
    final mask = _shown;
    if (_drawing != null || start == null || mask == null) return;
    final local = maskLocalPoint(geometry, details.focalPoint);
    if (local == null) return;
    final box = geometry.size;
    if (box.isEmpty) return;

    if (details.pointerCount != _dragPointers) {
      _rebase(
        mask,
        local,
        details.pointerCount,
        scale: details.scale,
        rotation: details.rotation,
      );
      return;
    }

    switch (_drag) {
      case _Drag.width || _Drag.height:
        _moveTo(
          maskResizedTowards(
            start,
            box,
            local,
            horizontal: _drag == _Drag.width,
          ),
        );
      case _Drag.move:
        var next = start;
        if (details.pointerCount >= 2) {
          if (next.shape != LayerMaskShape.linear && _scaleBase > 0) {
            next = scaleEditorMask(next, details.scale / _scaleBase);
          }
          next = next.copyWith(
            rotation: start.rotation + details.rotation - _rotationBase,
          );
        }
        // Kept on the item at the size and turn it now has.
        final moved = local - _dragStartLocal;
        _moveTo(
          fitEditorMask(
            next.copyWith(
              center:
                  start.center +
                  Offset(moved.dx / box.width, moved.dy / box.height),
            ),
            box,
          ),
        );
      case _Drag.point || null:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final closesDrawing = _closesDrawing && !_isMultiTouch;
    _endDrag();
    if (closesDrawing && !_isLeft) _finishDrawing();
  }

  void _confirm() {
    _endTouch();
    if (_drawing != null) _finishDrawing();
    // The item could not be measured, so there is no shape to keep yet.
    if (_drawing != null) return;
    Navigator.of(context).pop<MaskEditorResult>(_result);
  }

  /// What to do on the canvas, while a custom shape is new; `null` once it is
  /// known.
  String? _hint(AppLocalizations l10n) {
    if (_drawing != null) {
      return _canFinishDrawing
          ? l10n.videoEditorShapeMaskCloseHint
          : l10n.videoEditorShapeMaskDrawHint;
    }
    return _showsPointsHint && _mask?.shape == LayerMaskShape.custom
        ? l10n.videoEditorShapeMaskPointsHint
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final geometry = widget.resolveGeometry();
    final isDrawing = _drawing != null;
    // While a shape is being drawn there is none to set anything of.
    final mask = isDrawing ? null : _shown;
    final hint = _hint(l10n);
    final colors = (
      line: VineTheme.whiteText,
      shadow: VineTheme.scrim50,
      handle: context.vineColors.accentBrand,
    );

    return Scaffold(
      backgroundColor: VineTheme.transparent,
      body: Stack(
        fit: .expand,
        children: [
          Semantics(
            label: switch (mask?.shape) {
              _ when hint != null => hint,
              LayerMaskShape.custom => l10n.videoEditorShapeMaskPointsHint,
              _ => l10n.videoEditorShapeMaskHint,
            },
            child: Listener(
              onPointerDown: _onPointerDown,
              onPointerUp: _onPointerUp,
              onPointerCancel: _onPointerUp,
              child: GestureDetector(
                behavior: .opaque,
                // Measured from where the finger lands, so the shape follows
                // it from the first pixel instead of jumping after the slop.
                dragStartBehavior: .down,
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onScaleEnd: _onScaleEnd,
              ),
            ),
          ),
          // Under the points, which it would otherwise hide where they lie at
          // the top. The canvas announces it itself.
          if (hint != null)
            ExcludeSemantics(
              child: IgnorePointer(
                child: SafeArea(
                  child: Align(
                    alignment: .topCenter,
                    child: Padding(
                      padding: const .fromLTRB(24, _hintTopInset, 24, 0),
                      child: VideoEditorHintPill(text: hint),
                    ),
                  ),
                ),
              ),
            ),
          if (geometry != null && (mask != null || isDrawing))
            IgnorePointer(
              child: CustomPaint(
                painter: mask == null
                    ? MaskDrawingPainter(
                        points: [
                          for (final point in _drawingOn(geometry.size))
                            maskScreenPoint(geometry, point),
                        ],
                        colors: colors,
                      )
                    : MaskOutlinePainter(
                        mask: mask,
                        geometry: geometry,
                        colors: colors,
                        selectedPoint: _selectedPoint,
                      ),
                child: const SizedBox.expand(),
              ),
            ),
          Align(
            alignment: .topCenter,
            child: _MaskEditorToolbar(
              onCancel: () => Navigator.of(context).pop(),
              onDone: isDrawing && !_canFinishDrawing ? null : _confirm,
              onUndo: isDrawing ? _removeLastDrawnPoint : null,
              canUndo: _drawing?.isNotEmpty ?? false,
              onDeletePoint: _canDeletePoint ? _deleteSelectedPoint : null,
              onKeyframes: mask == null ? null : _editKeyframes,
              hasKeyframes: _mask?.hasKeyframes ?? false,
              isOnKeyframe: _isOnKeyframe,
            ),
          ),
          Align(
            alignment: .bottomCenter,
            child: _MaskEditorPanel(
              mask: mask,
              selectedShape: isDrawing ? LayerMaskShape.custom : mask?.shape,
              backgroundColor: _backgroundColor,
              onShapeSelected: _selectShape,
              onBackgroundColorChanged: _setBackgroundColor,
              onFeatherChanged: _setFeather,
              onCornerRadiusChanged: _setCornerRadius,
              onInvertToggled: _toggleInvert,
            ),
          ),
        ],
      ),
    );
  }
}

/// Whether [mask] has handles that stretch it: a linear mask has no sides, and
/// a custom shape is stretched by its points.
bool _hasSideHandles(LayerMask mask) => switch (mask.shape) {
  LayerMaskShape.linear || LayerMaskShape.custom => false,
  _ => true,
};

/// [global], a point on screen, in the coordinates of the masked item's box,
/// or `null` when the item is turned edge-on and the point has none.
@visibleForTesting
Offset? maskLocalPoint(MaskTargetGeometry geometry, Offset global) {
  final inverse = Matrix4.tryInvert(geometry.transform);
  if (inverse == null) return null;
  return MatrixUtils.transformPoint(inverse, global);
}

/// [local], a point in the masked item's box, on screen.
@visibleForTesting
Offset maskScreenPoint(MaskTargetGeometry geometry, Offset local) =>
    MatrixUtils.transformPoint(geometry.transform, local);

/// Where the handles that stretch [mask] sit in a box of [boxSize]: on the
/// middle of its right side and of its bottom side, turned with it.
@visibleForTesting
({Offset width, Offset height}) maskHandles(LayerMask mask, Size boxSize) {
  final pivot = Offset(
    mask.center.dx * boxSize.width,
    mask.center.dy * boxSize.height,
  );
  return (
    width:
        pivot +
        _turned(Offset(mask.size.width * boxSize.width / 2, 0), mask.rotation),
    height:
        pivot +
        _turned(
          Offset(0, mask.size.height * boxSize.height / 2),
          mask.rotation,
        ),
  );
}

/// [mask] with one side stretched so its handle reaches [local], a point in a
/// box of [boxSize]: its width when [horizontal], its height otherwise. The
/// shape stays centred, so it grows on both sides at once, and stops growing
/// where it touches an edge of the box.
@visibleForTesting
LayerMask maskResizedTowards(
  LayerMask mask,
  Size boxSize,
  Offset local, {
  required bool horizontal,
}) {
  final pivot = Offset(
    mask.center.dx * boxSize.width,
    mask.center.dy * boxSize.height,
  );
  final along = _turned(local - pivot, -mask.rotation);
  final size = horizontal
      ? Size(along.dx.abs() * 2 / boxSize.width, mask.size.height)
      : Size(mask.size.width, along.dy.abs() * 2 / boxSize.height);
  return resizeEditorMask(mask, size, boxSize: boxSize);
}

Offset _turned(Offset offset, double angle) {
  final cos = math.cos(angle);
  final sin = math.sin(angle);
  return Offset(
    offset.dx * cos - offset.dy * sin,
    offset.dx * sin + offset.dy * cos,
  );
}

/// Draws [mask]'s outline over the item [geometry] places on screen, with the
/// handles that stretch it or, for a custom shape, those of its points.
@visibleForTesting
class MaskOutlinePainter extends CustomPainter {
  /// Creates a [MaskOutlinePainter].
  const MaskOutlinePainter({
    required this.mask,
    required this.geometry,
    required this.colors,
    this.selectedPoint,
  });

  /// The mask being edited.
  final LayerMask mask;

  /// Where the masked item sits on screen.
  final MaskTargetGeometry geometry;

  /// The outline's color, that of a wider line under it, so it reads on light
  /// footage too, and the fill of the handles.
  final MaskPointColors colors;

  /// The point of a custom shape touched last.
  final int? selectedPoint;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = mask
        .outline(geometry.size)
        .transform(geometry.transform.storage);
    canvas
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = colors.shadow,
      )
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = colors.line,
      );

    if (mask.shape == LayerMaskShape.custom) {
      return paintMaskPoints(
        canvas,
        [
          for (final point in editorMaskPointsOn(mask, geometry.size))
            maskScreenPoint(geometry, point),
        ],
        colors: colors,
        selected: selectedPoint,
        isRounded: mask.cornerRadius > 0,
      );
    }

    final center = maskScreenPoint(
      geometry,
      Offset(
        mask.center.dx * geometry.size.width,
        mask.center.dy * geometry.size.height,
      ),
    );
    canvas.drawCircle(center, 4, Paint()..color = colors.line);

    if (!_hasSideHandles(mask)) return;
    final handles = maskHandles(mask, geometry.size);
    for (final handle in [handles.width, handles.height]) {
      final point = maskScreenPoint(geometry, handle);
      canvas
        ..drawCircle(point, _handleRadius + 2, Paint()..color = colors.line)
        ..drawCircle(point, _handleRadius, Paint()..color = colors.handle);
    }
  }

  @override
  bool shouldRepaint(MaskOutlinePainter oldDelegate) =>
      oldDelegate.mask != mask ||
      oldDelegate.geometry.size != geometry.size ||
      oldDelegate.geometry.transform != geometry.transform ||
      oldDelegate.colors != colors ||
      oldDelegate.selectedPoint != selectedPoint;
}

/// Cancel on the left, confirm on the right and beside it what the mask can do
/// right now: undo the last point of a shape being drawn, or delete a point
/// and edit the keyframes of a finished one.
///
/// Only the buttons catch touches: everything else of the bar's width
/// belongs to the canvas, where the shape may be dragged under it.
class _MaskEditorToolbar extends StatelessWidget {
  const _MaskEditorToolbar({
    required this.onCancel,
    required this.onDone,
    required this.onUndo,
    required this.canUndo,
    required this.onDeletePoint,
    required this.onKeyframes,
    required this.hasKeyframes,
    required this.isOnKeyframe,
  });

  final VoidCallback onCancel;

  /// `null` disables the button, while a shape has too few points.
  final VoidCallback? onDone;

  /// Takes back the last point placed; `null` hides the button while no shape
  /// is being drawn.
  final VoidCallback? onUndo;

  /// Whether there is a point to take back, without which the button is
  /// disabled.
  final bool canUndo;

  /// Removes the selected point; `null` hides the button while there is none
  /// that can go.
  final VoidCallback? onDeletePoint;

  /// Opens the keyframe sheet; `null` hides the button while there is no
  /// mask to keyframe.
  final VoidCallback? onKeyframes;

  /// Whether the mask has keyframes, which the button shows.
  final bool hasKeyframes;

  /// Whether the playhead is on one of them, which fills the button in.
  final bool isOnKeyframe;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const .fromSTEB(16, 12, 16, 0),
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            DivineIconButton(
              icon: .x,
              semanticLabel: l10n.commonCancel,
              size: .small,
              type: .ghostSecondary,
              onPressed: onCancel,
            ),
            Row(
              spacing: 8,
              children: [
                if (onUndo case final onUndo?)
                  DivineIconButton(
                    icon: .arrowUUpLeft,
                    semanticLabel: l10n.videoEditorUndoSemanticLabel,
                    size: .small,
                    type: .ghostSecondary,
                    onPressed: canUndo ? onUndo : null,
                  ),
                if (onDeletePoint case final onDeletePoint?)
                  DivineIconButton(
                    icon: .trash,
                    semanticLabel: l10n.videoEditorShapeMaskDeletePoint,
                    size: .small,
                    type: .ghostSecondary,
                    onPressed: onDeletePoint,
                  ),
                if (onKeyframes case final onKeyframes?)
                  DivineIconButton(
                    icon: .diamond,
                    semanticLabel:
                        l10n.videoEditorShapeMaskKeyframesSemanticLabel,
                    size: .small,
                    type: isOnKeyframe
                        ? .primary
                        : hasKeyframes
                        ? .secondary
                        : .ghostSecondary,
                    onPressed: onKeyframes,
                  ),
                DivineIconButton(
                  icon: .check,
                  semanticLabel: l10n.videoEditorDoneLabel,
                  size: .small,
                  onPressed: onDone,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The shapes and the invert toggle along the bottom, and above them the
/// sliders for the edge and the corners and the colors of the background,
/// while each applies.
///
/// It fills the space the editor keeps free below the canvas while the mask
/// editor is open ([videoEditorMaskPanelHeight]), so the whole video stays
/// above it, where the shape can be seen and reached. That space follows
/// the settings, so none is left empty above the shapes.
class _MaskEditorPanel extends StatelessWidget {
  const _MaskEditorPanel({
    required this.mask,
    required this.selectedShape,
    required this.backgroundColor,
    required this.onShapeSelected,
    required this.onBackgroundColorChanged,
    required this.onFeatherChanged,
    required this.onCornerRadiusChanged,
    required this.onInvertToggled,
  });

  /// The mask to set up, `null` while there is none.
  final LayerMask? mask;

  /// The shape picked: [mask]'s, or a custom one while it is being drawn.
  final LayerMaskShape? selectedShape;

  /// `null` for an item with no background to pick.
  final Color? backgroundColor;
  final ValueChanged<LayerMaskShape?> onShapeSelected;
  final ValueChanged<Color> onBackgroundColorChanged;
  final ValueChanged<double> onFeatherChanged;
  final ValueChanged<double> onCornerRadiusChanged;
  final VoidCallback onInvertToggled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mask = this.mask;
    final backgroundColor = this.backgroundColor;
    final colors = context.vineColors;
    return ColoredBox(
      color: colors.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        // Grows and shrinks with the sliders it shows, as the space the
        // editor keeps for it does.
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : videoEditorMaskPanelResizeDuration,
          curve: Curves.easeInOut,
          height: videoEditorMaskPanelHeight(
            mask,
            withBackground: backgroundColor != null,
            textScaler: MediaQuery.textScalerOf(context),
          ),
          // Laid out from the bottom, so the shapes stay at the foot of the
          // panel and the sliders sit above them. The text is capped where it
          // still fits the height, so this only scrolls mid-animation.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: _panelTextScaleLimit,
            child: SingleChildScrollView(
              reverse: true,
              padding: _panelPadding,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  _MaskSettingReveal(
                    // The colors scroll out to the edge of the screen.
                    padding: const .only(left: _panelSideInset, bottom: 8),
                    child: mask == null || backgroundColor == null
                        ? null
                        : _MaskBackgroundRow(
                            color: backgroundColor,
                            onChanged: onBackgroundColorChanged,
                          ),
                  ),
                  _MaskSettingReveal(
                    child: _showsCorners(mask)
                        ? _MaskSlider(
                            label: l10n.videoEditorShapeMaskCornersLabel,
                            minLabel: l10n.videoEditorShapeMaskCornersSquare,
                            maxLabel: l10n.videoEditorShapeMaskCornersRound,
                            value: mask!.cornerRadius,
                            onChanged: onCornerRadiusChanged,
                          )
                        : null,
                  ),
                  _MaskSettingReveal(
                    child: mask == null
                        ? null
                        : _MaskSlider(
                            label: l10n.videoEditorShapeMaskSoftnessLabel,
                            minLabel: l10n.videoEditorShapeMaskSoftnessSharp,
                            maxLabel: l10n.videoEditorShapeMaskSoftnessSoft,
                            value: mask.feather.clamp(
                              0.0,
                              editorMaskMaxFeather,
                            ),
                            max: editorMaskMaxFeather,
                            onChanged: onFeatherChanged,
                          ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: .horizontal,
                    padding: const .symmetric(horizontal: _panelSideInset),
                    child: Row(
                      spacing: 8,
                      children: [
                        _MaskOptionTile(
                          label: l10n.videoEditorShapeMaskNone,
                          selected: selectedShape == null,
                          onTap: () => onShapeSelected(null),
                          child: DivineIcon(
                            icon: .prohibit,
                            color: colors.primaryText,
                          ),
                        ),
                        for (final shape in editorMaskShapes)
                          _MaskOptionTile(
                            label: switch (shape) {
                              .custom => l10n.videoEditorShapeMaskCustom,
                              .ellipse => l10n.videoEditorShapeMaskCircle,
                              .rectangle => l10n.videoEditorShapeMaskRectangle,
                              .heart => l10n.videoEditorShapeMaskHeart,
                              .star => l10n.videoEditorShapeMaskStar,
                              .triangle => l10n.videoEditorShapeMaskTriangle,
                              .diamond => l10n.videoEditorShapeMaskDiamond,
                              .hexagon => l10n.videoEditorShapeMaskHexagon,
                              .speechBubble =>
                                l10n.videoEditorShapeMaskSpeechBubble,
                              .linear => l10n.videoEditorShapeMaskLinear,
                            },
                            selected: selectedShape == shape,
                            onTap: () => onShapeSelected(shape),
                            child: _MaskShapeIcon(
                              mask: editorMaskForShape(
                                shape,
                                boxSize: const Size.square(1),
                              ),
                            ),
                          ),
                        _MaskOptionTile(
                          label: l10n.videoEditorShapeMaskInvert,
                          selected: mask?.invert ?? false,
                          onTap: mask == null ? null : onInvertToggled,
                          child: _MaskShapeIcon(
                            mask: editorMaskForShape(
                              mask?.shape ?? LayerMaskShape.ellipse,
                              boxSize: const Size.square(1),
                            ).copyWith(invert: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows [child] above the shapes, growing in from nothing as it appears and
/// shrinking away as it goes; `null` shows nothing.
class _MaskSettingReveal extends StatelessWidget {
  const _MaskSettingReveal({
    required this.child,
    this.padding = _settingPadding,
  });

  final Widget? child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    // Timed like the panel's own height, so the setting fills the room the
    // panel makes for it.
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : videoEditorMaskPanelResizeDuration,
      switchInCurve: Curves.easeInOut,
      switchOutCurve: Curves.easeInOut,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        alignment: Alignment.bottomCenter,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: child == null
          ? const SizedBox(width: double.infinity)
          : Padding(padding: padding, child: child),
    );
  }
}

/// A shape, or the invert toggle, to pick: a small picture and its name.
class _MaskOptionTile extends StatelessWidget {
  const _MaskOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;

  /// `null` disables the tile.
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final colors = context.vineColors;
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      enabled: enabled,
      onTap: onTap,
      child: GestureDetector(
        excludeFromSemantics: true,
        onTap: onTap,
        behavior: .opaque,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          // As wide as its name, so a long one is not cut; the row scrolls.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64),
            child: Column(
              spacing: 6,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainer,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? colors.accentPositive
                          : colors.outlineMuted,
                      width: 2,
                    ),
                  ),
                  child: SizedBox.square(
                    dimension: 52,
                    child: Center(
                      child: SizedBox.square(dimension: 26, child: child),
                    ),
                  ),
                ),
                // The tile announces the name itself.
                ExcludeSemantics(
                  child: Text(
                    label,
                    maxLines: 1,
                    style: VineTheme.bodySmallFont(
                      color: selected
                          ? colors.primaryText
                          : colors.onSurfaceMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A small picture of [mask]: the shape where it shows the item, on a faint
/// square that marks the item.
class _MaskShapeIcon extends StatelessWidget {
  const _MaskShapeIcon({required this.mask});

  final LayerMask mask;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        painter: _MaskShapePainter(mask, color: context.vineColors.primaryText),
      ),
    );
  }
}

class _MaskShapePainter extends CustomPainter {
  const _MaskShapePainter(this.mask, {required this.color});

  final LayerMask mask;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    // The faint square lets an inverted shape read as a frame with the shape
    // cut out of it.
    canvas
      ..drawRect(bounds, Paint()..color = color.withValues(alpha: 0.25))
      ..saveLayer(bounds, Paint());
    // The mask paints white; the colour goes over what it painted.
    if (mask.shape == LayerMaskShape.custom && !mask.invert) {
      _paintDrawnOutline(canvas, size);
    } else {
      mask.paint(canvas, size);
    }
    canvas
      ..drawRect(
        bounds,
        Paint()
          ..color = color
          ..blendMode = BlendMode.srcIn,
      )
      ..restore();
  }

  /// Pictures a custom shape by how it is made: points joined by lines.
  void _paintDrawnOutline(Canvas canvas, Size size) {
    canvas.drawPath(
      mask.outline(size),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final point in editorMaskPointsOn(mask, size)) {
      canvas.drawCircle(point, 3, Paint());
    }
  }

  @override
  bool shouldRepaint(_MaskShapePainter oldDelegate) =>
      oldDelegate.mask != mask || oldDelegate.color != color;
}

/// A setting of the mask on a slider, named beside it. What its two ends
/// mean is announced with it.
class _MaskSlider extends StatelessWidget {
  const _MaskSlider({
    required this.label,
    required this.minLabel,
    required this.maxLabel,
    required this.value,
    required this.onChanged,
    this.max = 1,
  });

  final String label;
  final String minLabel;
  final String maxLabel;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 12,
      children: [
        // The slider announces the name with its ends.
        _MaskSettingLabel(label),
        Expanded(
          child: DivineSlider(
            value: value,
            max: max,
            semanticLabel: '$label: $minLabel – $maxLabel',
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

/// The colors the mask can cover what it hides with, named beside them like a
/// slider.
class _MaskBackgroundRow extends StatelessWidget {
  const _MaskBackgroundRow({required this.color, required this.onChanged});

  final Color color;
  final ValueChanged<Color> onChanged;

  Future<void> _pickCustom(BuildContext context) async {
    final picked = await showFullColorPicker(context, initialColor: color);
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.videoEditorShapeMaskBackgroundLabel;
    return Row(
      spacing: 12,
      children: [
        // The row announces the name before its colors.
        _MaskSettingLabel(label),
        Expanded(
          child: VideoEditorColorRow(
            selected: color,
            semanticLabel: label,
            padding: const .only(right: _panelSideInset),
            onSelected: onChanged,
            onCustom: () => _pickCustom(context),
          ),
        ),
      ],
    );
  }
}

/// The name of a setting, shown beside it. The setting announces it itself.
class _MaskSettingLabel extends StatelessWidget {
  const _MaskSettingLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    // The box grows with the text, up to the panel's cap, so a name that fits
    // at the normal size fits at every size.
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return ExcludeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: 72 * scale,
          maxWidth: 112 * scale,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: .ellipsis,
          style: VineTheme.bodyMediumFont(
            color: context.vineColors.primaryText,
          ),
        ),
      ),
    );
  }
}
