// ABOUTME: The shape mask editor over the live canvas: the shape is moved,
// ABOUTME: resized and turned by touch, its look set in a panel below.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_mask.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/keyframes/layer_keyframes_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_picker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_color_row.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show AnimationCurve, LayerMask, LayerMaskShape;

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
/// the shapes follow [textScaler] up to the panel's cap.
double videoEditorMaskPanelHeight(
  LayerMask? mask, {
  bool withBackground = false,
  TextScaler textScaler = TextScaler.noScaling,
}) {
  final shapeRowHeight = _shapeRowHeight(textScaler);
  if (mask == null) return _panelPadding.vertical + shapeRowHeight;
  // Every shape has a softness, and a rectangle its corners as well.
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
bool _showsCorners(LayerMask? mask) => mask?.shape == LayerMaskShape.rectangle;

/// The mask editor itself.
///
/// The editor shows through: the mask is drawn on the item as it changes,
/// through [onChanged], and its outline over it. One finger moves the shape,
/// two resize and turn it, and the handles on its sides stretch it. The
/// panel picks the shape, how soft its edge is, how round a rectangle's
/// corners are, whether it is inverted and, for an item with a background,
/// the color it covers the rest with. The top bar cancels or confirms;
/// confirming pops a [MaskEditorResult].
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

enum _Drag { move, width, height }

class _VideoEditorMaskEditorViewState extends State<VideoEditorMaskEditorView> {
  /// The whole mask, with its keyframes.
  late LayerMask? _mask = widget.initialMask;
  late Color? _backgroundColor = widget.initialBackgroundColor;
  bool _refreshScheduled = false;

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

  /// Index of the keyframe whose curve eases the mask at the playhead: the
  /// last one at or before it, held between the first and the second to last.
  /// `null` while the mask has fewer than two keyframes.
  int? get _segmentIndex {
    final keyframes = _mask?.keyframes ?? const [];
    if (keyframes.length < 2) return null;
    final atOrBefore = keyframes.lastIndexWhere(
      (k) =>
          k.time <=
          widget.keyframeTime + VideoEditorConstants.keyframeTolerance,
    );
    return atOrBefore.clamp(0, keyframes.length - 2);
  }

  _Drag? _drag;
  LayerMask? _dragStartMask;
  Offset _dragStartLocal = Offset.zero;
  int _dragPointers = 0;
  double _scaleBase = 1;
  double _rotationBase = 0;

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

  MaskEditorResult get _result =>
      (mask: _mask, backgroundColor: _backgroundColor);

  void _setMask(LayerMask? mask) {
    if (mask == _mask) return;
    setState(() => _mask = mask);
    widget.onChanged(_result);
  }

  void _setBackgroundColor(Color color) {
    if (color == _backgroundColor) return;
    setState(() => _backgroundColor = color);
    widget.onChanged(_result);
  }

  /// Shows [shown] at the playhead: as the mask itself, or as its keyframe
  /// there when it has keyframes.
  void _setShown(LayerMask? shown) {
    final mask = _mask;
    if (shown == null || mask == null || !mask.hasKeyframes) {
      return _setMask(shown);
    }
    _setMask(
      mask.withKeyframeAt(
        widget.keyframeTime,
        geometry: shown,
        tolerance: VideoEditorConstants.keyframeTolerance,
      ),
    );
  }

  void _selectShape(LayerMaskShape? shape) {
    final mask = _mask;
    if (shape == null) return _setMask(null);
    if (shape == mask?.shape) return;
    final geometry = widget.resolveGeometry();
    final switched = editorMaskForShape(
      shape,
      boxSize: geometry?.size ?? Size.zero,
      previous: _shown,
    );
    // Keyframes keep where the shape is and how big it is at each of them;
    // only the shape and its corners change.
    if (mask != null && mask.hasKeyframes) {
      return _setMask(
        mask.copyWith(shape: shape, cornerRadius: switched.cornerRadius),
      );
    }
    _setMask(switched);
  }

  /// Adds a keyframe at the playhead that holds the mask as it shows there,
  /// or removes the one there, leaving the mask as it showed.
  void _toggleKeyframe() {
    final mask = _mask;
    if (mask == null) return;
    const tolerance = VideoEditorConstants.keyframeTolerance;
    _setMask(
      _isOnKeyframe
          ? mask.withoutKeyframeAt(widget.keyframeTime, tolerance: tolerance)
          : mask.withKeyframeAt(
              widget.keyframeTime,
              geometry: _shown,
              tolerance: tolerance,
            ),
    );
  }

  /// Eases the change from the keyframe at or before the playhead to the
  /// next one along [curve].
  void _selectCurve(AnimationCurve curve) {
    final mask = _mask;
    final index = _segmentIndex;
    if (mask == null || index == null) return;
    final keyframes = [...mask.keyframes];
    keyframes[index] = keyframes[index].copyWith(curve: curve);
    _setMask(mask.withKeyframes(keyframes));
  }

  /// Opens the keyframe sheet of the mask: a line on how mask keyframes work,
  /// the button that adds the keyframe at the playhead or removes the one
  /// there, and the curve of the change the playhead is in.
  ///
  /// The button closes the sheet, so the shape can be changed right away.
  Future<void> _editKeyframes() async {
    final mask = _mask;
    if (mask == null) return;
    final l10n = context.l10n;
    final segment = _segmentIndex;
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

  void _onScaleStart(ScaleStartDetails details) {
    final mask = _shown;
    final geometry = widget.resolveGeometry();
    if (mask == null || geometry == null) return;
    final local = maskLocalPoint(geometry, details.focalPoint);
    if (local == null) return;

    var drag = _Drag.move;
    if (details.pointerCount == 1 && mask.shape != LayerMaskShape.linear) {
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
    final start = _dragStartMask;
    final mask = _shown;
    final geometry = widget.resolveGeometry();
    if (start == null || mask == null || geometry == null) return;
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
        _setShown(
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
        _setShown(
          fitEditorMask(
            next.copyWith(
              center:
                  start.center +
                  Offset(moved.dx / box.width, moved.dy / box.height),
            ),
            box,
          ),
        );
      case null:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    _drag = null;
    _dragStartMask = null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final geometry = widget.resolveGeometry();
    final mask = _shown;

    return Scaffold(
      backgroundColor: VineTheme.transparent,
      body: Stack(
        fit: .expand,
        children: [
          Semantics(
            label: l10n.videoEditorShapeMaskHint,
            child: GestureDetector(
              behavior: .opaque,
              // Measured from where the finger lands, so the shape follows it
              // from the first pixel instead of jumping after the slop.
              dragStartBehavior: .down,
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: _onScaleEnd,
            ),
          ),
          if (geometry != null && mask != null)
            IgnorePointer(
              child: CustomPaint(
                painter: MaskOutlinePainter(
                  mask: mask,
                  geometry: geometry,
                  lineColor: VineTheme.whiteText,
                  shadowColor: VineTheme.scrim50,
                  handleColor: context.vineColors.accentBrand,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          Align(
            alignment: .topCenter,
            child: _MaskEditorToolbar(
              onCancel: () => Navigator.of(context).pop(),
              onDone: () =>
                  Navigator.of(context).pop<MaskEditorResult>(_result),
              onKeyframes: mask == null ? null : _editKeyframes,
              hasKeyframes: _mask?.hasKeyframes ?? false,
              isOnKeyframe: _isOnKeyframe,
            ),
          ),
          Align(
            alignment: .bottomCenter,
            child: _MaskEditorPanel(
              mask: mask,
              backgroundColor: _backgroundColor,
              onShapeSelected: _selectShape,
              onBackgroundColorChanged: _setBackgroundColor,
              onFeatherChanged: (feather) =>
                  _setShown(mask?.copyWith(feather: feather)),
              // The corners and the inversion stay the same throughout, so
              // they change the whole mask rather than a keyframe.
              onCornerRadiusChanged: (corners) =>
                  _setMask(_mask?.copyWith(cornerRadius: corners)),
              onInvertToggled: () =>
                  _setMask(_mask?.copyWith(invert: !(_mask?.invert ?? false))),
            ),
          ),
        ],
      ),
    );
  }
}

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
/// handles that stretch it.
@visibleForTesting
class MaskOutlinePainter extends CustomPainter {
  /// Creates a [MaskOutlinePainter].
  const MaskOutlinePainter({
    required this.mask,
    required this.geometry,
    required this.lineColor,
    required this.shadowColor,
    required this.handleColor,
  });

  /// The mask being edited.
  final LayerMask mask;

  /// Where the masked item sits on screen.
  final MaskTargetGeometry geometry;

  /// The outline's color.
  final Color lineColor;

  /// A wider line under the outline, so it reads on light footage too.
  final Color shadowColor;

  /// The fill of the resize handles.
  final Color handleColor;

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
          ..color = shadowColor,
      )
      ..drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = lineColor,
      );

    final center = maskScreenPoint(
      geometry,
      Offset(
        mask.center.dx * geometry.size.width,
        mask.center.dy * geometry.size.height,
      ),
    );
    canvas.drawCircle(center, 4, Paint()..color = lineColor);

    // A linear mask has no sides to stretch.
    if (mask.shape == LayerMaskShape.linear) return;
    final handles = maskHandles(mask, geometry.size);
    for (final handle in [handles.width, handles.height]) {
      final point = maskScreenPoint(geometry, handle);
      canvas
        ..drawCircle(point, _handleRadius + 2, Paint()..color = lineColor)
        ..drawCircle(point, _handleRadius, Paint()..color = handleColor);
    }
  }

  @override
  bool shouldRepaint(MaskOutlinePainter oldDelegate) =>
      oldDelegate.mask != mask ||
      oldDelegate.geometry.size != geometry.size ||
      oldDelegate.geometry.transform != geometry.transform ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.shadowColor != shadowColor ||
      oldDelegate.handleColor != handleColor;
}

/// Cancel on the left, the keyframes and confirm on the right.
///
/// Only the buttons catch touches: everything else of the bar's width
/// belongs to the canvas, where the shape may be dragged under it.
class _MaskEditorToolbar extends StatelessWidget {
  const _MaskEditorToolbar({
    required this.onCancel,
    required this.onDone,
    required this.onKeyframes,
    required this.hasKeyframes,
    required this.isOnKeyframe,
  });

  final VoidCallback onCancel;
  final VoidCallback onDone;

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
    required this.backgroundColor,
    required this.onShapeSelected,
    required this.onBackgroundColorChanged,
    required this.onFeatherChanged,
    required this.onCornerRadiusChanged,
    required this.onInvertToggled,
  });

  final LayerMask? mask;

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
                          selected: mask == null,
                          onTap: () => onShapeSelected(null),
                          child: DivineIcon(
                            icon: .prohibit,
                            color: colors.primaryText,
                          ),
                        ),
                        for (final shape in editorMaskShapes)
                          _MaskOptionTile(
                            label: switch (shape) {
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
                              // Not in editorMaskShapes: it needs points.
                              .custom => throw UnsupportedError(
                                'No tile for ${shape.name}',
                              ),
                            },
                            selected: mask?.shape == shape,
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
    mask.paint(canvas, size);
    canvas
      ..drawRect(
        bounds,
        Paint()
          ..color = color
          ..blendMode = BlendMode.srcIn,
      )
      ..restore();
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
