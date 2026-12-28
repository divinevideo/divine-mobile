// ABOUTME: Bottom-sheet picker for a layer's enter/leave/loop animation
// ABOUTME: (fade, slide, scale, zoom, wiggle, bounce, spin, flip, text
// ABOUTME: reveals, draw on) —
// ABOUTME: twin of the clip-transition sheet, shared controls.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/layer_animation_apply.dart';
import 'package:openvine/extensions/layer_animation_limits.dart';
import 'package:openvine/extensions/layer_animation_storage.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/layer_slide_point.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/animation_picker_components.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/layer_slide_point_picker.dart';
import 'package:pro_image_editor/core/models/layers/layer.dart'
    show Layer, PaintLayer, TextLayer;
import 'package:pro_video_editor/pro_video_editor.dart'
    show
        AnimationCurve,
        AnimationPhase,
        FlipAxis,
        LayerAnimation,
        LayerAnimationType,
        SlideDirection;

/// Inclusive bounds (and snap step) for the duration slider, in milliseconds.
const _minDurationMs = 10;

/// Shortest cycle a loop can be set to: anything quicker reads as a flicker
/// rather than a wiggle, hop, pulse or spin.
const _minLoopDurationMs = 200;
const int _maxDurationMs = layerAnimationMaxDurationMs;
const int _durationStepMs = layerAnimationDurationStepMs;

/// Default duration applied when a type is first picked for a phase.
const _defaultDuration = Duration(milliseconds: 400);

/// Preview loop length; the animation occupies the middle slice (see
/// [_holdProgress]).
const _loopMs = 2400;

const _previewWidth = 56.0;
const _previewHeight = 72.0;

/// Directions offered for a slide animation, mapped onto [SlideDirection].
const _slideDirections = <SlideDirection>[
  SlideDirection.left,
  SlideDirection.right,
  SlideDirection.top,
  SlideDirection.bottom,
];

/// The effects the picker offers, in the order a phase emits them, so a
/// composition is deterministic.
///
/// Each is one [LayerAnimationType], except [zoom]: the renderers play it as a
/// scale from past full size together with a fade.
enum _EffectType {
  fade([LayerAnimationType.fade]),
  slide([LayerAnimationType.slide]),
  scale([LayerAnimationType.scale]),
  zoom([LayerAnimationType.fade, LayerAnimationType.scale]),
  wiggle([LayerAnimationType.wiggle]),
  bounce([LayerAnimationType.bounce]),
  spin([LayerAnimationType.spin]),
  flip([LayerAnimationType.flip]),
  typewriter([LayerAnimationType.typewriter]),
  wordByWord([LayerAnimationType.wordByWord]),
  drawOn([LayerAnimationType.drawOn]);

  const _EffectType(this.animationTypes);

  /// The animations this effect is made of.
  final List<LayerAnimationType> animationTypes;

  /// The effects this one cannot play together with: a text types itself out
  /// letter by letter or word by word, and a zoom already scales and fades.
  Set<_EffectType> get excluded => switch (this) {
    typewriter => const {wordByWord},
    wordByWord => const {typewriter},
    zoom => const {fade, scale},
    fade || scale => const {zoom},
    _ => const {},
  };
}

/// Opens the enter/leave animation picker for [layer] and applies the choice to
/// that layer through the editor history.
///
/// A layer carries an enter and a leave phase, each composing any of the
/// [_EffectType]s. Both are editable in the sheet and stored on
/// [Layer.animations], which pro_image_editor uses to drive the in-editor
/// timeline preview and which the export maps to pro_video_editor.
///
/// [totalDuration] is the true total video duration — independent of the
/// layer's own [Layer.endTime]. It both anchors the leave animation and lets
/// [resolveLayerEndTime] tell a genuine trim from a stale full-length anchor.
/// It must NOT be the layer's clamped timeline end (which equals its
/// [Layer.endTime]), or every trim reads as full-length and gets dropped.
Future<void> editLayerAnimation(
  BuildContext context,
  Layer layer, {
  required Duration totalDuration,
}) async {
  final scope = VideoEditorScope.of(context);
  final editor = scope.editor;
  if (editor == null) return;

  // Points travel as canvas fractions, never pixels: placing one gives the
  // canvas the whole screen, so the surface the point was picked on is not the
  // surface it is applied against.
  final stored = LayerSlidePoints.of(layer);
  final canvasSize = scope.canvasRenderSize;
  final anchor =
      LayerSlidePoints.fractionOf(layer.offset, canvasSize) ?? Offset.zero;
  final aspectRatio = canvasSize.isEmpty ? 1.0 : canvasSize.aspectRatio;

  var draft = (
    enter: layer.divineEnterAnimations,
    leave: layer.divineLeaveAnimations,
    loop: layer.divineLoopAnimations,
    enterPoint: stored.enter,
    leavePoint: stored.leave,
    phase: AnimationPhase.animateIn,
    pickPoint: false,
  );

  // The point is placed on the canvas, which the sheet is sitting on top of —
  // so the sheet closes, the picker takes over, and the sheet re-opens on the
  // phase it left, carrying the edits made so far.
  while (true) {
    if (!context.mounted) return;
    final result = await VineBottomSheet.show<_LayerAnimationResult>(
      context: context,
      expanded: false,
      scrollable: false,
      isScrollControlled: true,
      title: Text(
        context.l10n.videoEditorLayerAnimationLabel,
        style: VineTheme.titleMediumFont(color: context.vineColors.primaryText),
      ),
      body: LayerAnimationPickerView(
        initialEnter: draft.enter,
        initialLeave: draft.leave,
        initialLoop: draft.loop,
        allowTextReveal: layer is TextLayer,
        allowDrawOn: layer is PaintLayer && !layer.isCensor,
        drawOnMaxDurationMs: drawOnMaxDurationMs(layer, totalDuration),
        initialEnterPoint: draft.enterPoint,
        initialLeavePoint: draft.leavePoint,
        initialPhase: draft.phase,
        layerAnchor: anchor,
        canvasAspectRatio: aspectRatio,
        canPickPoint: scope.canvasBodyRect != null,
      ),
    );

    if (result == null || !context.mounted) return;
    draft = result;
    if (!result.pickPoint) break;

    final picked = await pickLayerSlidePoint(
      context,
      layer: layer,
      phase: result.phase,
      initialFraction: result.phase == AnimationPhase.animateOut
          ? result.leavePoint
          : result.enterPoint,
    );
    // A cancelled pick leaves the phase's current point alone — including the
    // absence of one, which is what deselects the custom option again.
    if (picked == null) continue;
    draft = (
      enter: result.enter,
      leave: result.leave,
      loop: result.loop,
      enterPoint: result.phase == AnimationPhase.animateOut
          ? result.enterPoint
          : picked,
      leavePoint: result.phase == AnimationPhase.animateOut
          ? picked
          : result.leavePoint,
      phase: result.phase,
      pickPoint: false,
    );
  }

  final result = draft;

  final layers = List<Layer>.from(editor.activeLayers);
  final index = layers.indexWhere((l) => l.id == layer.id);
  if (index < 0) return;

  layers[index] = layer.withDivineAnimations(
    enter: result.enter,
    leave: result.leave,
    loop: result.loop,
    points: LayerSlidePoints(
      enter: result.enterPoint,
      leave: result.leavePoint,
    ),
    canvasSize: canvasSize,
    totalDuration: totalDuration,
  );

  editor.addHistory(layers: layers);
}

/// The picker's result: the chosen enter, leave and loop animations, the custom
/// slide point each phase travels from (a canvas fraction, `null` for a plain
/// edge slide), the phase on screen when the sheet closed, and whether it
/// closed to hand over to the point picker. A phase can carry several composed
/// effects (e.g. fade + slide); an empty list means no animation for that
/// phase.
typedef _LayerAnimationResult = ({
  List<LayerAnimation> enter,
  List<LayerAnimation> leave,
  List<LayerAnimation> loop,
  Offset? enterPoint,
  Offset? leavePoint,
  AnimationPhase phase,
  bool pickPoint,
});

/// Stateful picker body. Edits the enter, loop and leave animations
/// independently via an Enter|Loop|Leave toggle; pops a [_LayerAnimationResult]
/// on confirm.
@visibleForTesting
class LayerAnimationPickerView extends StatefulWidget {
  const LayerAnimationPickerView({
    required this.initialEnter,
    required this.initialLeave,
    this.initialLoop = const [],
    this.allowTextReveal = false,
    this.allowDrawOn = false,
    this.initialEnterPoint,
    this.initialLeavePoint,
    this.initialPhase = AnimationPhase.animateIn,
    this.layerAnchor = Offset.zero,
    this.canvasAspectRatio = 1,
    this.canPickPoint = false,
    this.maxDurationMs = _maxDurationMs,
    this.drawOnMaxDurationMs = _maxDurationMs,
    super.key,
  });

  final List<LayerAnimation> initialEnter;
  final List<LayerAnimation> initialLeave;

  /// Animations that repeat while the layer is visible.
  final List<LayerAnimation> initialLoop;

  /// Whether the typewriter and word-by-word reveals are offered, which only
  /// a text layer can play.
  final bool allowTextReveal;

  /// Whether the draw-on is offered, which only a drawing can play: its
  /// strokes draw themselves in the order they were drawn.
  final bool allowDrawOn;

  /// Where the enter slide starts, as a canvas fraction. `null` slides in from
  /// a canvas edge.
  final Offset? initialEnterPoint;

  /// Where the leave slide ends, as a canvas fraction. `null` slides out to a
  /// canvas edge.
  final Offset? initialLeavePoint;

  /// Phase to open on, so re-opening after a point pick lands where it left.
  final AnimationPhase initialPhase;

  /// The layer's resting position, as a canvas fraction. The preview tile shows
  /// a custom slide travelling from its point towards this.
  final Offset layerAnchor;

  /// Width over height of the canvas, which turns the difference between two
  /// canvas fractions back into the direction the layer actually travels —
  /// fractions are scaled per axis, so on a 9:16 frame a raw difference leans
  /// horizontal.
  final double canvasAspectRatio;

  /// Whether a point can be placed at all. False when there is no canvas to
  /// place it on, which hides the option rather than offering a dead end.
  final bool canPickPoint;

  /// The longest a phase may take, in milliseconds.
  final int maxDurationMs;

  /// The longest a phase with the draw-on may take, in milliseconds: how long
  /// the layer shows, so a drawing can draw itself across all of it. Never
  /// shorter than [maxDurationMs].
  final int drawOnMaxDurationMs;

  @override
  State<LayerAnimationPickerView> createState() =>
      _LayerAnimationPickerViewState();
}

class _LayerAnimationPickerViewState extends State<LayerAnimationPickerView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late AnimationPhase _phase;

  late _PhaseConfig _enter;
  late _PhaseConfig _leave;
  late _PhaseConfig _loop;

  /// Tiles shown in the type row for the active phase. `null` is the "None"
  /// tile (clears the phase).
  ///
  /// A loop offers only what reads well over and over: a wiggle, a hop, a
  /// pulse and a spin. Fade (a blink) and slide (back and forth across the
  /// frame) are left out, and so are the text reveals and the draw-on, which
  /// only a text or a drawing plays, once on the way in or out.
  ///
  /// For a drawing the draw-on comes first, right after None: it is the one
  /// effect made for a drawing, and the row scrolls past the screen edge.
  List<_EffectType?> get _typeOptions => [
    null,
    if (_phase == AnimationPhase.loop) ...const [
      _EffectType.wiggle,
      _EffectType.bounce,
      _EffectType.scale,
      _EffectType.spin,
    ] else ...[
      if (widget.allowDrawOn) _EffectType.drawOn,
      _EffectType.fade,
      _EffectType.slide,
      _EffectType.scale,
      _EffectType.zoom,
      _EffectType.bounce,
      _EffectType.wiggle,
      _EffectType.spin,
      _EffectType.flip,
      if (widget.allowTextReveal) ...const [
        _EffectType.typewriter,
        _EffectType.wordByWord,
      ],
    ],
  ];

  @override
  void initState() {
    super.initState();
    _phase = widget.initialPhase;
    _enter = _PhaseConfig.fromAnimations(
      widget.initialEnter,
      slideFrom: widget.initialEnterPoint,
    );
    _leave = _PhaseConfig.fromAnimations(
      widget.initialLeave,
      slideFrom: widget.initialLeavePoint,
    );
    _loop = _PhaseConfig.fromAnimations(
      widget.initialLoop,
      phase: AnimationPhase.loop,
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _loopMs),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  void _syncAnimation() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
      _controller.value = 0.5;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  _PhaseConfig get _active => switch (_phase) {
    AnimationPhase.animateIn || AnimationPhase.animateInOut => _enter,
    AnimationPhase.animateOut => _leave,
    AnimationPhase.loop => _loop,
  };

  void _updateActive(_PhaseConfig Function(_PhaseConfig) update) {
    setState(() {
      switch (_phase) {
        case AnimationPhase.animateIn:
        case AnimationPhase.animateInOut:
          _enter = _withinMax(update(_enter));
        case AnimationPhase.animateOut:
          _leave = _withinMax(update(_leave));
        case AnimationPhase.loop:
          _loop = _withinMax(update(_loop));
      }
    });
  }

  int get _maxMs => _maxMsOf(_active);

  /// A draw-on may take as long as the layer shows; every other effect stops
  /// at [LayerAnimationPickerView.maxDurationMs].
  int _maxMsOf(_PhaseConfig config) => config.types.contains(_EffectType.drawOn)
      ? math.max(widget.maxDurationMs, widget.drawOnMaxDurationMs)
      : widget.maxDurationMs;

  /// [config] with its duration cut back to what it may take, so dropping the
  /// draw-on does not leave a fade or a slide as long as the drawing took.
  _PhaseConfig _withinMax(_PhaseConfig config) {
    final maxMs = _maxMsOf(config);
    if (config.duration.inMilliseconds <= maxMs) return config;
    return config.copyWith(duration: Duration(milliseconds: maxMs));
  }

  int get _minMs =>
      _phase == AnimationPhase.loop ? _minLoopDurationMs : _minDurationMs;

  List<LayerAnimation> _build(_PhaseConfig config, AnimationPhase phase) {
    // A custom point overrides the direction wherever it is attached, but a
    // direction is still carried: the slide is built here without
    // `slideFrom` (the point lives in LayerSlidePoints and is attached
    // later), and pro_video_editor only accepts that with a direction. The
    // closest edge to the point keeps anything that falls back to the
    // direction travelling roughly the way the export will.
    final travel = _travelOf(config);
    final direction = travel == null
        ? config.direction
        : _nearestSlideDirection(travel, fallback: config.direction);

    return [
      for (final effect in _EffectType.values)
        if (config.types.contains(effect))
          for (final type in effect.animationTypes)
            LayerAnimation(
              type: type,
              phase: phase,
              duration: config.duration,
              curve: config.curve,
              slideDirection: type == LayerAnimationType.slide
                  ? direction
                  : null,
              scaleFrom: type == LayerAnimationType.scale
                  ? (effect == _EffectType.zoom
                        ? config.zoomFrom
                        : config.scaleFrom)
                  : null,
              wiggleAngle: type == LayerAnimationType.wiggle
                  ? config.wiggleAngle
                  : null,
              bounceHeight: type == LayerAnimationType.bounce
                  ? config.bounceHeight
                  : null,
              turns: switch (type) {
                LayerAnimationType.spin => config.spinTurns,
                LayerAnimationType.flip => config.flipTurns,
                _ => null,
              },
              flipAxis: type == LayerAnimationType.flip
                  ? config.flipAxis
                  : null,
            ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final active = _active;
    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          // Controls scroll so the pinned Done button below stays reachable
          // when slide + scale are both selected on a short viewport.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: .min,
                crossAxisAlignment: .stretch,
                children: [
                  const SizedBox(height: 8),
                  Padding(
                    padding: const .symmetric(horizontal: 16),
                    child: _PhaseToggle(
                      phase: _phase,
                      onChanged: (phase) => setState(() => _phase = phase),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: _previewHeight + 40,
                    child: ListView.separated(
                      scrollDirection: .horizontal,
                      padding: const .fromSTEB(16, 4, 16, 4),
                      itemCount: _typeOptions.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final type = _typeOptions[index];
                        return _LayerTypeTile(
                          type: type,
                          label: _typeLabel(l10n, type, _phase),
                          selected: type == null
                              ? active.types.isEmpty
                              : active.types.contains(type),
                          controller: _controller,
                          phase: _phase,
                          direction: active.direction,
                          slideVector: _travelOf(active),
                          scaleFrom: active.scaleFrom,
                          zoomFrom: active.zoomFrom,
                          wiggleAngle: active.wiggleAngle,
                          bounceHeight: active.bounceHeight,
                          spinTurns: active.spinTurns,
                          flipTurns: active.flipTurns,
                          flipAxis: active.flipAxis,
                          curve: active.curve,
                          durationMs: active.duration.inMilliseconds,
                          onTap: () => _updateActive(
                            (c) => c.toggled(type, phase: _phase),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const .symmetric(horizontal: 16),
                    child: AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      alignment: .topCenter,
                      // Duration + curve are shared by all effects in the phase and stay
                      // visible even for None so the values persist while toggling
                      // types; direction/scale-from are type-specific and appear only
                      // when slide/scale is selected.
                      child: Column(
                        crossAxisAlignment: .stretch,
                        children: [
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: .spaceBetween,
                            children: [
                              SectionLabel(l10n.videoEditorTransitionDuration),
                              Text(
                                _durationLabel(active.duration),
                                style: VineTheme.labelSmallFont(
                                  color: context.vineColors.mutedText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          DivineSlider(
                            value: active.duration.inMilliseconds
                                .clamp(_minMs, _maxMs)
                                .toDouble(),
                            min: _minMs.toDouble(),
                            max: _maxMs.toDouble(),
                            divisions: ((_maxMs - _minMs) ~/ _durationStepMs)
                                .clamp(1, 1 << 20),
                            onChanged: (value) => _updateActive(
                              (c) => c.copyWith(
                                duration: Duration(milliseconds: value.round()),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          SectionLabel(l10n.videoEditorTransitionCurve),
                          const SizedBox(height: 8),
                          CurvePickerRow(
                            selected: active.curve,
                            onChanged: (curve) =>
                                _updateActive((c) => c.copyWith(curve: curve)),
                          ),
                          if (active.types.contains(
                            _EffectType.slide,
                          )) ...[
                            const SizedBox(height: 16),
                            SectionLabel(l10n.videoEditorTransitionDirection),
                            const SizedBox(height: 8),
                            Row(
                              spacing: 8,
                              children: [
                                for (final direction in _slideDirections)
                                  _DirectionChip(
                                    selected:
                                        active.slideFrom == null &&
                                        direction == active.direction,
                                    label: _directionLabel(l10n, direction),
                                    icon: _directionIcon(direction),
                                    onTap: () => _updateActive(
                                      (c) => c.withDirection(direction),
                                    ),
                                  ),
                                if (widget.canPickPoint)
                                  _DirectionChip(
                                    selected: active.slideFrom != null,
                                    label: l10n
                                        .videoEditorLayerAnimationCustomPoint,
                                    icon: .handPointing,
                                    onTap: () => Navigator.of(
                                      context,
                                    ).pop(_result(pickPoint: true)),
                                  ),
                              ],
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.scale,
                          )) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                SectionLabel(
                                  _phase == AnimationPhase.loop
                                      ? l10n.videoEditorLayerAnimationPulseTo
                                      : l10n.videoEditorLayerAnimationScaleFrom,
                                ),
                                Text(
                                  '${(active.scaleFrom * 100).round()}%',
                                  style: VineTheme.labelSmallFont(
                                    color: context.vineColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DivineSlider(
                              value: (active.scaleFrom * 100).clamp(0, 100),
                              max: 100,
                              divisions: 20,
                              onChanged: (value) => _updateActive(
                                (c) => c.copyWith(scaleFrom: value / 100),
                              ),
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.zoom,
                          )) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                SectionLabel(l10n.videoEditorDropsSizeLabel),
                                Text(
                                  '${(active.zoomFrom * 100).round()}%',
                                  style: VineTheme.labelSmallFont(
                                    color: context.vineColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DivineSlider(
                              value: (active.zoomFrom * 100).clamp(
                                VideoEditorConstants.minZoomPercent.toDouble(),
                                VideoEditorConstants.maxZoomPercent.toDouble(),
                              ),
                              min: VideoEditorConstants.minZoomPercent
                                  .toDouble(),
                              max: VideoEditorConstants.maxZoomPercent
                                  .toDouble(),
                              divisions:
                                  (VideoEditorConstants.maxZoomPercent -
                                      VideoEditorConstants.minZoomPercent) ~/
                                  VideoEditorConstants.zoomStepPercent,
                              onChanged: (value) => _updateActive(
                                (c) => c.copyWith(zoomFrom: value / 100),
                              ),
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.wiggle,
                          )) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                SectionLabel(
                                  l10n.videoEditorLayerAnimationWiggleAngle,
                                ),
                                Text(
                                  '${_wiggleDegrees(active.wiggleAngle)}°',
                                  style: VineTheme.labelSmallFont(
                                    color: context.vineColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DivineSlider(
                              value: _wiggleDegrees(active.wiggleAngle)
                                  .clamp(
                                    VideoEditorConstants.minWiggleDegrees,
                                    VideoEditorConstants.maxWiggleDegrees,
                                  )
                                  .toDouble(),
                              min: VideoEditorConstants.minWiggleDegrees
                                  .toDouble(),
                              max: VideoEditorConstants.maxWiggleDegrees
                                  .toDouble(),
                              divisions:
                                  VideoEditorConstants.maxWiggleDegrees -
                                  VideoEditorConstants.minWiggleDegrees,
                              onChanged: (value) => _updateActive(
                                (c) => c.copyWith(
                                  wiggleAngle: value * math.pi / 180,
                                ),
                              ),
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.bounce,
                          )) ...[
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: .spaceBetween,
                              children: [
                                SectionLabel(
                                  l10n.videoEditorLayerAnimationBounceHeight,
                                ),
                                Text(
                                  '${(active.bounceHeight * 100).round()}%',
                                  style: VineTheme.labelSmallFont(
                                    color: context.vineColors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            DivineSlider(
                              value: (active.bounceHeight * 100).clamp(
                                VideoEditorConstants.minBouncePercent
                                    .toDouble(),
                                VideoEditorConstants.maxBouncePercent
                                    .toDouble(),
                              ),
                              min: VideoEditorConstants.minBouncePercent
                                  .toDouble(),
                              max: VideoEditorConstants.maxBouncePercent
                                  .toDouble(),
                              divisions:
                                  (VideoEditorConstants.maxBouncePercent -
                                      VideoEditorConstants.minBouncePercent) ~/
                                  VideoEditorConstants.bounceStepPercent,
                              onChanged: (value) => _updateActive(
                                (c) => c.copyWith(bounceHeight: value / 100),
                              ),
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.spin,
                          )) ...[
                            const SizedBox(height: 16),
                            _TurnSlider(
                              label: l10n.videoEditorTransitionSpin,
                              turns: active.spinTurns,
                              onChanged: (turns) => _updateActive(
                                (c) => c.copyWith(spinTurns: turns),
                              ),
                            ),
                          ],
                          if (active.types.contains(
                            _EffectType.flip,
                          )) ...[
                            const SizedBox(height: 16),
                            SectionLabel(l10n.videoEditorTransitionDirection),
                            const SizedBox(height: 8),
                            Row(
                              spacing: 8,
                              children: [
                                for (final axis in FlipAxis.values)
                                  _AxisChip(
                                    axis: axis,
                                    selected: axis == active.flipAxis,
                                    label: switch (axis) {
                                      FlipAxis.vertical =>
                                        l10n.videoEditorLayerAnimationFlipSideways,
                                      FlipAxis.horizontal =>
                                        l10n.videoEditorLayerAnimationFlipOver,
                                    },
                                    onTap: () => _updateActive(
                                      (c) => c.copyWith(flipAxis: axis),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _TurnSlider(
                              label: l10n.videoEditorTransitionFlip,
                              turns: active.flipTurns,
                              onChanged: (turns) => _updateActive(
                                (c) => c.copyWith(flipTurns: turns),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          Padding(
            padding: const .symmetric(horizontal: 16),
            child: DivineButton(
              label: l10n.videoEditorDoneLabel,
              onPressed: () => Navigator.of(context).pop(_result()),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  /// Where a phase's custom point sits relative to the layer's resting place,
  /// in canvas proportions — the direction and distance the slide covers.
  /// `null` when the phase travels from an edge instead.
  Offset? _travelOf(_PhaseConfig config) {
    final from = config.slideFrom;
    if (from == null) return null;
    final delta = from - widget.layerAnchor;
    return Offset(delta.dx * widget.canvasAspectRatio, delta.dy);
  }

  /// The picker's current state, as the sheet hands it back.
  ///
  /// [pickPoint] closes the sheet to place a point on the canvas rather than to
  /// apply the edit; everything else is carried back in either case.
  _LayerAnimationResult _result({bool pickPoint = false}) => (
    enter: _build(_enter, AnimationPhase.animateIn),
    leave: _build(_leave, AnimationPhase.animateOut),
    loop: _build(_loop, AnimationPhase.loop),
    enterPoint: _enter.slideFrom,
    leavePoint: _leave.slideFrom,
    phase: _phase,
    pickPoint: pickPoint,
  );

  String _typeLabel(
    AppLocalizations l10n,
    _EffectType? type,
    AnimationPhase phase,
  ) => switch (type) {
    null => l10n.videoEditorTransitionNone,
    _EffectType.fade => l10n.videoEditorLayerAnimationFade,
    _EffectType.slide => l10n.videoEditorTransitionSlide,
    _EffectType.scale when phase == AnimationPhase.loop =>
      l10n.videoEditorLayerAnimationPulse,
    _EffectType.scale => l10n.videoEditorLayerAnimationScale,
    _EffectType.zoom => l10n.videoEditorLayerAnimationZoom,
    _EffectType.wiggle => l10n.videoEditorLayerAnimationWiggle,
    _EffectType.bounce => l10n.videoEditorLayerAnimationBounce,
    _EffectType.spin => l10n.videoEditorTransitionSpin,
    _EffectType.flip => l10n.videoEditorTransitionFlip,
    _EffectType.typewriter => l10n.videoEditorLayerAnimationTypewriter,
    _EffectType.wordByWord => l10n.videoEditorLayerAnimationWordByWord,
    _EffectType.drawOn => l10n.videoEditorLayerAnimationDrawOn,
  };
}

/// [angle] in whole degrees, as the tilt slider shows it.
int _wiggleDegrees(double angle) => (angle * 180 / math.pi).round();

/// Per-phase editable animation config.
///
/// [types] is the set of effects active for the phase — a phase can combine
/// several (e.g. fade + slide). [duration] and [curve] are shared by every
/// effect; [direction], [slideFrom], [scaleFrom], [zoomFrom], [wiggleAngle],
/// [bounceHeight], [spinTurns], [flipTurns] and [flipAxis] apply only when
/// slide / scale / zoom / wiggle / bounce / spin / flip is in [types].
class _PhaseConfig {
  const _PhaseConfig({
    required this.types,
    required this.duration,
    required this.curve,
    required this.direction,
    required this.scaleFrom,
    this.zoomFrom = VideoEditorConstants.defaultZoomFrom,
    this.wiggleAngle = LayerAnimation.defaultWiggleAngle,
    this.bounceHeight = LayerAnimation.defaultBounceHeight,
    this.spinTurns = LayerAnimation.defaultTurns,
    this.flipTurns = VideoEditorConstants.defaultFlipTurns,
    this.flipAxis = FlipAxis.vertical,
    this.slideFrom,
  });

  /// Rebuilds the config from a phase's existing animations. [duration] and
  /// [curve] come from the first animation; [direction] / [scaleFrom] /
  /// [zoomFrom] / [wiggleAngle] / [bounceHeight] / [spinTurns] / [flipTurns] /
  /// [flipAxis] from the first animation of their type.
  /// (The picker edits these as shared values, so per-effect differences set
  /// externally collapse on edit.)
  ///
  /// [slideFrom] comes from the layer instead of the animations: the custom
  /// point is stored beside them, because the animations' own pixel copy is
  /// not the source of truth (see [LayerSlidePoints]).
  ///
  /// A scale from past full size is a zoom, and the fade beside it is part of
  /// that zoom rather than an effect of its own.
  ///
  /// A [phase] without animations starts from that phase's defaults: a loop
  /// pulses down to 80 % rather than to nothing.
  factory _PhaseConfig.fromAnimations(
    List<LayerAnimation> animations, {
    Offset? slideFrom,
    AnimationPhase phase = AnimationPhase.animateIn,
  }) {
    final types = <_EffectType>{};
    Duration? duration;
    AnimationCurve? curve;
    SlideDirection? direction;
    double? scaleFrom;
    double? zoomFrom;
    double? wiggleAngle;
    double? bounceHeight;
    double? spinTurns;
    double? flipTurns;
    FlipAxis? flipAxis;
    final loop = phase == AnimationPhase.loop;
    final zooms =
        !loop &&
        animations.any(
          (a) => a.type == LayerAnimationType.scale && (a.scaleFrom ?? 0) > 1,
        );
    for (final animation in animations) {
      duration ??= animation.duration;
      curve ??= animation.curve;
      switch (animation.type) {
        case LayerAnimationType.fade:
          if (!zooms) types.add(_EffectType.fade);
        case LayerAnimationType.slide:
          types.add(_EffectType.slide);
          direction ??= animation.slideDirection;
        case LayerAnimationType.scale when zooms:
          types.add(_EffectType.zoom);
          zoomFrom ??= animation.scaleFrom;
        case LayerAnimationType.scale:
          types.add(_EffectType.scale);
          scaleFrom ??= animation.scaleFrom;
        case LayerAnimationType.wiggle:
          types.add(_EffectType.wiggle);
          wiggleAngle ??= animation.wiggleAngle;
        case LayerAnimationType.bounce:
          types.add(_EffectType.bounce);
          bounceHeight ??= animation.bounceHeight;
        case LayerAnimationType.spin:
          types.add(_EffectType.spin);
          spinTurns ??= animation.turns;
        case LayerAnimationType.flip:
          types.add(_EffectType.flip);
          flipTurns ??= animation.turns;
          flipAxis ??= animation.flipAxis;
        case LayerAnimationType.typewriter:
          types.add(_EffectType.typewriter);
        case LayerAnimationType.wordByWord:
          types.add(_EffectType.wordByWord);
        case LayerAnimationType.drawOn:
          types.add(_EffectType.drawOn);
      }
    }
    return _PhaseConfig(
      types: types,
      duration: duration ?? _defaultDuration,
      curve: curve ?? AnimationCurve.easeOut,
      direction: direction ?? SlideDirection.left,
      scaleFrom:
          scaleFrom ?? (loop ? VideoEditorConstants.loopPulseScaleFrom : 0.0),
      zoomFrom: zoomFrom ?? VideoEditorConstants.defaultZoomFrom,
      wiggleAngle: wiggleAngle ?? LayerAnimation.defaultWiggleAngle,
      bounceHeight: bounceHeight ?? LayerAnimation.defaultBounceHeight,
      spinTurns: spinTurns ?? LayerAnimation.defaultTurns,
      flipTurns: flipTurns ?? VideoEditorConstants.defaultFlipTurns,
      flipAxis: flipAxis ?? FlipAxis.vertical,
      slideFrom: slideFrom,
    );
  }

  final Set<_EffectType> types;
  final Duration duration;
  final AnimationCurve curve;
  final SlideDirection direction;
  final double scaleFrom;

  /// How large a zoom has the layer where it is fully faded, as a multiple of
  /// its size: where it comes from (enter) or goes to (leave).
  final double zoomFrom;

  /// How far a wiggle tilts, in radians.
  final double wiggleAngle;

  /// How high a bounce lifts the layer, as a multiple of its height.
  final double bounceHeight;

  /// How far a spin turns the layer, in full turns.
  final double spinTurns;

  /// How far a flip turns the layer, in full turns.
  final double flipTurns;

  /// The axis a flip turns the layer around.
  final FlipAxis flipAxis;

  /// Where the slide starts (enter) or ends (leave), as a canvas fraction.
  /// `null` travels to or from the canvas edge [direction] names.
  final Offset? slideFrom;

  /// Adds or removes [type] from [types]; a `null` [type] clears the set
  /// (None).
  ///
  /// Adding one drops those it cannot play together with (see
  /// [_EffectType.excluded]). The first effect added to an empty [phase] brings
  /// the timing it looks right with — a bounce lands with a bounce curve, a
  /// typewriter types and a drawing draws at an even pace, a loop wiggles like
  /// a pendulum — since the shared curve and duration have nothing to keep yet.
  _PhaseConfig toggled(
    _EffectType? type, {
    required AnimationPhase phase,
  }) {
    if (type == null) return copyWith(types: const {});
    final next = Set<_EffectType>.from(types);
    if (next.remove(type)) return copyWith(types: next);

    next
      ..removeAll(type.excluded)
      ..add(type);
    if (types.isNotEmpty) return copyWith(types: next);

    final timing = _defaultTiming(type, phase);
    return copyWith(
      types: next,
      duration: timing.duration,
      curve: timing.curve,
    );
  }

  /// The duration and curve a phase starts with when [type] is its first
  /// effect.
  static ({Duration duration, AnimationCurve curve}) _defaultTiming(
    _EffectType type,
    AnimationPhase phase,
  ) {
    if (phase == AnimationPhase.loop) {
      return switch (type) {
        // Fastest at rest and slowest at the turning point: a pendulum, a hop.
        _EffectType.wiggle => (
          duration: VideoEditorConstants.loopWiggleCycle,
          curve: AnimationCurve.easeIn,
        ),
        _EffectType.bounce => (
          duration: VideoEditorConstants.loopBounceCycle,
          curve: AnimationCurve.easeIn,
        ),
        // An even pace, so it turns on without stopping between cycles.
        _EffectType.spin => (
          duration: VideoEditorConstants.loopSpinCycle,
          curve: AnimationCurve.linear,
        ),
        _ => (
          duration: VideoEditorConstants.loopPulseCycle,
          curve: AnimationCurve.easeInOut,
        ),
      };
    }
    return switch (type) {
      _EffectType.bounce => (
        duration: const Duration(milliseconds: 800),
        curve: AnimationCurve.bounceOut,
      ),
      _EffectType.wiggle => (
        duration: const Duration(milliseconds: 800),
        curve: AnimationCurve.elasticOut,
      ),
      _EffectType.spin => (
        duration: const Duration(milliseconds: 600),
        curve: AnimationCurve.easeOutCubic,
      ),
      _EffectType.typewriter ||
      _EffectType.wordByWord ||
      _EffectType.drawOn => (
        duration: const Duration(seconds: 1),
        curve: AnimationCurve.linear,
      ),
      _ => (duration: _defaultDuration, curve: AnimationCurve.easeOut),
    };
  }

  /// Switches the phase back to an edge slide in [direction], dropping any
  /// custom point — the two are alternatives, so picking an edge is how the
  /// custom option is deselected.
  _PhaseConfig withDirection(SlideDirection direction) => _PhaseConfig(
    types: types,
    duration: duration,
    curve: curve,
    direction: direction,
    scaleFrom: scaleFrom,
    zoomFrom: zoomFrom,
    wiggleAngle: wiggleAngle,
    bounceHeight: bounceHeight,
    spinTurns: spinTurns,
    flipTurns: flipTurns,
    flipAxis: flipAxis,
  );

  _PhaseConfig copyWith({
    Set<_EffectType>? types,
    Duration? duration,
    AnimationCurve? curve,
    SlideDirection? direction,
    double? scaleFrom,
    double? zoomFrom,
    double? wiggleAngle,
    double? bounceHeight,
    double? spinTurns,
    double? flipTurns,
    FlipAxis? flipAxis,
  }) => _PhaseConfig(
    types: types ?? this.types,
    duration: duration ?? this.duration,
    curve: curve ?? this.curve,
    direction: direction ?? this.direction,
    scaleFrom: scaleFrom ?? this.scaleFrom,
    zoomFrom: zoomFrom ?? this.zoomFrom,
    wiggleAngle: wiggleAngle ?? this.wiggleAngle,
    bounceHeight: bounceHeight ?? this.bounceHeight,
    spinTurns: spinTurns ?? this.spinTurns,
    flipTurns: flipTurns ?? this.flipTurns,
    flipAxis: flipAxis ?? this.flipAxis,
    slideFrom: slideFrom,
  );
}

/// Enter|Loop|Leave segmented toggle.
class _PhaseToggle extends StatelessWidget {
  const _PhaseToggle({required this.phase, required this.onChanged});

  final AnimationPhase phase;
  final ValueChanged<AnimationPhase> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.controlFill,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.controlOutline),
      ),
      child: Row(
        children: [
          _PhaseSegment(
            label: l10n.videoEditorLayerAnimationEnter,
            selected: phase == AnimationPhase.animateIn,
            onTap: () => onChanged(AnimationPhase.animateIn),
          ),
          _PhaseSegment(
            label: l10n.videoEditorLayerAnimationLoop,
            selected: phase == AnimationPhase.loop,
            onTap: () => onChanged(AnimationPhase.loop),
          ),
          _PhaseSegment(
            label: l10n.videoEditorLayerAnimationLeave,
            selected: phase == AnimationPhase.animateOut,
            onTap: () => onChanged(AnimationPhase.animateOut),
          ),
        ],
      ),
    );
  }
}

class _PhaseSegment extends StatelessWidget {
  const _PhaseSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            constraints: const BoxConstraints(
              minHeight: kMinInteractiveDimension,
            ),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? colors.controlSelectedFill : null,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? colors.accentBrand : VineTheme.transparent,
              ),
            ),
            child: Text(
              label,
              style: VineTheme.labelMediumFont(
                color: selected ? colors.accentBrand : colors.mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One option in the slide's direction row — an edge, or the custom point.
class _DirectionChip extends StatelessWidget {
  const _DirectionChip({
    required this.selected,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final DivineIconName icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return AnimationPickerChip(
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      child: DivineIcon(
        icon: icon,
        size: 18,
        color: selected ? colors.accentBrand : colors.secondaryText,
      ),
    );
  }
}

/// The slider of how far a spin or a flip turns the layer, in quarter turns
/// shown as degrees, under [label].
class _TurnSlider extends StatelessWidget {
  const _TurnSlider({
    required this.label,
    required this.turns,
    required this.onChanged,
  });

  final String label;

  /// How far the layer turns, in full turns.
  final double turns;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final degrees = (turns * 360).round().clamp(
      VideoEditorConstants.minTurnDegrees,
      VideoEditorConstants.maxTurnDegrees,
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            SectionLabel(label),
            Text(
              '$degrees°',
              style: VineTheme.labelSmallFont(
                color: context.vineColors.mutedText,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DivineSlider(
          value: degrees.toDouble(),
          min: VideoEditorConstants.minTurnDegrees.toDouble(),
          max: VideoEditorConstants.maxTurnDegrees.toDouble(),
          divisions:
              (VideoEditorConstants.maxTurnDegrees -
                  VideoEditorConstants.minTurnDegrees) ~/
              VideoEditorConstants.turnStepDegrees,
          onChanged: (value) => onChanged(value / 360),
        ),
      ],
    );
  }
}

/// One option in the flip's axis row: turning sideways around the vertical
/// axis, or top over bottom around the horizontal one.
class _AxisChip extends StatelessWidget {
  const _AxisChip({
    required this.axis,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final FlipAxis axis;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return AnimationPickerChip(
      selected: selected,
      onTap: onTap,
      semanticLabel: label,
      // The mirror icon shows a sideways flip; stood on end, one over the top.
      child: RotatedBox(
        quarterTurns: axis == FlipAxis.horizontal ? 1 : 0,
        child: DivineIcon(
          icon: .flipHorizontal,
          size: 18,
          color: selected ? colors.accentBrand : colors.secondaryText,
        ),
      ),
    );
  }
}

/// One layer-animation option: a looped preview of [type] on a placeholder
/// layer for the active [phase], with a label, highlighted when [selected].
class _LayerTypeTile extends StatelessWidget {
  const _LayerTypeTile({
    required this.type,
    required this.label,
    required this.selected,
    required this.controller,
    required this.phase,
    required this.direction,
    required this.slideVector,
    required this.scaleFrom,
    required this.zoomFrom,
    required this.wiggleAngle,
    required this.bounceHeight,
    required this.spinTurns,
    required this.flipTurns,
    required this.flipAxis,
    required this.curve,
    required this.durationMs,
    required this.onTap,
  });

  final _EffectType? type;
  final String label;
  final bool selected;
  final AnimationController controller;
  final AnimationPhase phase;
  final SlideDirection direction;

  /// Where the custom point sits relative to the layer's resting place, in
  /// canvas proportions. `null` previews the edge slide [direction] names.
  final Offset? slideVector;
  final double scaleFrom;
  final double zoomFrom;
  final double wiggleAngle;
  final double bounceHeight;
  final double spinTurns;
  final double flipTurns;
  final FlipAxis flipAxis;
  final AnimationCurve curve;
  final int durationMs;
  final VoidCallback onTap;

  /// How far a spin or a flip on this tile turns, in full turns.
  double get _turns => type == _EffectType.flip ? flipTurns : spinTurns;

  /// Where the preview stands at the controller's [value]: how present the
  /// placeholder is (1 = at rest, 0 = fully away), the side a wiggle tilts to
  /// and how far a spin or a flip has it turned, in full turns.
  ///
  /// Enter and leave play once over [durationMs] of the loop with a hold on
  /// each end; a spin turns into place and away the same way. A loop repeats
  /// every [durationMs] for the whole preview loop, running out and back like
  /// the export: a wiggle swings to one side in the first half of each cycle
  /// and to the other in the second, a spin turns on.
  ({double presence, double swing, double turn}) _state(double value) {
    final flutterCurve = flutterCurveFor(curve);
    if (phase != AnimationPhase.loop) {
      final progress = flutterCurve.transform(_holdProgress(value, durationMs));
      final entering = phase == AnimationPhase.animateIn;
      final presence = entering ? progress : 1 - progress;
      final away = (1 - presence) * _turns;
      return (presence: presence, swing: 1, turn: entering ? -away : away);
    }
    if (durationMs <= 0) return (presence: 1, swing: 1, turn: 0);
    final elapsed = value * _loopMs;
    final cycle = (elapsed % durationMs) / durationMs;
    if (type == _EffectType.spin || type == _EffectType.flip) {
      final done = elapsed ~/ durationMs * _turns;
      return (
        presence: 1,
        swing: 1,
        turn: done + _turns * flutterCurve.transform(cycle),
      );
    }
    final wiggle = type == _EffectType.wiggle;
    final half = wiggle ? (2 * cycle) % 1 : cycle;
    return (
      presence: flutterCurve.transform((1 - 2 * half).abs()),
      swing: wiggle && cycle >= 0.5 ? -1 : 1,
      turn: 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // Merge the explicit button node with the GestureDetector's tap action into
    // one node, and exclude the visible Text below from semantics so its label
    // isn't concatenated onto the explicit one — otherwise the screen reader
    // announces "label\nlabel".
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          onTap: onTap,
          behavior: .opaque,
          child: Column(
            spacing: 6,
            mainAxisSize: .min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    // Same unselected ring as the transition tiles and the
                    // chips in this sheet: muted in light, invisible in dark.
                    color: selected
                        ? colors.accentBrand
                        : colors.controlOutline,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: ExcludeSemantics(
                      child: AnimatedBuilder(
                        animation: controller,
                        builder: (context, _) {
                          final state = _state(controller.value);
                          return _LayerEffect(
                            type: type,
                            direction: direction,
                            slideVector: slideVector,
                            scaleFrom: scaleFrom,
                            zoomFrom: zoomFrom,
                            wiggleAngle: wiggleAngle,
                            bounceHeight: bounceHeight,
                            flipAxis: flipAxis,
                            presence: state.presence,
                            swing: state.swing,
                            turn: state.turn,
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
              ExcludeSemantics(
                child: Text(
                  label,
                  style: VineTheme.labelSmallFont(
                    color: selected ? colors.accentBrand : colors.mutedText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Renders a placeholder layer with [type] applied at [presence] (1 = at rest,
/// 0 = fully away). [swing] is the side a wiggle tilts to, [turn] how far a
/// spin or a flip has the layer turned, in full turns.
class _LayerEffect extends StatelessWidget {
  const _LayerEffect({
    required this.type,
    required this.direction,
    required this.slideVector,
    required this.scaleFrom,
    required this.zoomFrom,
    required this.wiggleAngle,
    required this.bounceHeight,
    required this.flipAxis,
    required this.presence,
    required this.swing,
    required this.turn,
  });

  final _EffectType? type;
  final SlideDirection direction;
  final Offset? slideVector;
  final double scaleFrom;
  final double zoomFrom;
  final double wiggleAngle;
  final double bounceHeight;
  final FlipAxis flipAxis;
  final double presence;
  final double swing;
  final double turn;

  @override
  Widget build(BuildContext context) {
    const layer = _PlaceholderLayer();
    final away = 1 - presence;
    return DecoratedBox(
      // Tinted backdrop (not a flat surface) so the placeholder layer reads
      // clearly against it during fade/slide/scale.
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            context.vineColors.primaryContainer,
            context.vineColors.surface,
          ],
        ),
      ),
      child: SizedBox(
        width: _previewWidth,
        height: _previewHeight,
        child: switch (type) {
          null => const Center(child: layer),
          _EffectType.fade => Center(
            child: Opacity(opacity: presence.clamp(0.0, 1.0), child: layer),
          ),
          _EffectType.scale => Center(
            child: Transform.scale(
              scale: lerpDouble(scaleFrom, 1, presence) ?? 1,
              child: layer,
            ),
          ),
          _EffectType.zoom => Center(
            child: Opacity(
              opacity: presence.clamp(0.0, 1.0),
              child: Transform.scale(
                scale: lerpDouble(zoomFrom, 1, presence) ?? 1,
                child: layer,
              ),
            ),
          ),
          _EffectType.slide => Center(
            child: Transform.translate(
              offset: _previewSlideOffset(away),
              child: layer,
            ),
          ),
          _EffectType.wiggle => Center(
            child: Transform.rotate(
              angle: swing * away * wiggleAngle,
              child: layer,
            ),
          ),
          _EffectType.bounce => Center(
            child: Transform.translate(
              // The placeholder is 30 tall; a bounce lifts by its height.
              offset: Offset(0, -away * bounceHeight * 30),
              child: layer,
            ),
          ),
          _EffectType.spin => Center(
            child: Transform.rotate(angle: 2 * math.pi * turn, child: layer),
          ),
          _EffectType.flip => Center(
            child: Transform.scale(
              scaleX: flipAxis == FlipAxis.vertical
                  ? math.cos(2 * math.pi * turn)
                  : 1,
              scaleY: flipAxis == FlipAxis.horizontal
                  ? math.cos(2 * math.pi * turn)
                  : 1,
              child: layer,
            ),
          ),
          _EffectType.typewriter || _EffectType.wordByWord => Center(
            child: _RevealPlaceholder(
              byWord: type == _EffectType.wordByWord,
              presence: presence,
            ),
          ),
          _EffectType.drawOn => Center(
            child: _DrawOnPlaceholder(presence: presence),
          ),
        },
      ),
    );
  }

  /// How far the placeholder sits from its resting place at [away] (1 = fully
  /// away, 0 = home).
  ///
  /// A custom point previews the direction it travels from rather than an edge;
  /// the distance stays the preview's own, since the tile is far too small to
  /// show the real one to scale.
  Offset _previewSlideOffset(double away) {
    final vector = slideVector;
    if (vector != null && vector.distance > 0) {
      return vector / vector.distance * (away * _previewWidth);
    }
    return switch (direction) {
      SlideDirection.left => Offset(-away * _previewWidth, 0),
      SlideDirection.right => Offset(away * _previewWidth, 0),
      SlideDirection.top => Offset(0, -away * _previewHeight),
      SlideDirection.bottom => Offset(0, away * _previewHeight),
    };
  }
}

/// Sample letters revealed one at a time, or a word at a time when [byWord],
/// as far as [presence] (1 = all) has come.
///
/// Decorative, like the other placeholders: the letters are not read out and
/// stand for no particular language.
class _RevealPlaceholder extends StatelessWidget {
  const _RevealPlaceholder({required this.byWord, required this.presence});

  final bool byWord;
  final double presence;

  /// The sample's steps: three letters, or two words of two.
  static const _letters = ['A', 'b', 'c'];
  static const _words = ['Ab', 'cd'];

  @override
  Widget build(BuildContext context) {
    final steps = byWord ? _words : _letters;
    final shown = (presence * steps.length - 1e-9).ceil().clamp(
      0,
      steps.length,
    );
    final style = VineTheme.labelLargeFont(
      color: context.vineColors.primaryText,
    );
    return Text.rich(
      TextSpan(
        children: [
          for (final (index, step) in steps.indexed)
            TextSpan(
              text: byWord && index > 0 ? ' $step' : step,
              style: index < shown
                  ? style
                  : style.copyWith(color: VineTheme.transparent),
            ),
        ],
      ),
    );
  }
}

/// A sample squiggle drawn from its start as far as [presence] (1 = all) has
/// come, the way a drawing draws itself.
///
/// Decorative, like the other placeholders.
class _DrawOnPlaceholder extends StatelessWidget {
  const _DrawOnPlaceholder({required this.presence});

  final double presence;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(36, 24),
      painter: _SquigglePainter(
        drawn: presence.clamp(0.0, 1.0),
        color: context.vineColors.primaryText,
      ),
    );
  }
}

class _SquigglePainter extends CustomPainter {
  const _SquigglePainter({required this.drawn, required this.color});

  /// How much of the squiggle shows, from 0 (nothing) to 1 (all).
  final double drawn;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (drawn <= 0) return;
    final squiggle = Path()
      ..moveTo(2, 18)
      ..cubicTo(8, 2, 14, 2, 18, 12)
      ..cubicTo(22, 22, 28, 22, 34, 6);
    final paint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = 3
      ..strokeCap = .round;
    for (final metric in squiggle.computeMetrics()) {
      canvas.drawPath(metric.extractPath(0, metric.length * drawn), paint);
    }
  }

  @override
  bool shouldRepaint(_SquigglePainter oldDelegate) =>
      oldDelegate.drawn != drawn || oldDelegate.color != color;
}

class _PlaceholderLayer extends StatelessWidget {
  const _PlaceholderLayer();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.primary.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
      ),
      child: SizedBox(
        width: 30,
        height: 30,
        child: Center(
          child: DivineIcon(
            icon: .sparkle,
            size: 16,
            color: context.vineColors.background,
          ),
        ),
      ),
    );
  }
}

/// Maps the controller's loop position (0..1) to a held 0..1 ramp so the
/// animation plays over [durationMs] of the loop with a hold on each end.
double _holdProgress(double value, int durationMs) {
  final ratio = durationMs.clamp(0, _loopMs) / _loopMs;
  final start = (1 - ratio) / 2;
  final end = start + ratio;
  if (ratio <= 0 || value <= start) return 0;
  if (value >= end) return 1;
  return (value - start) / (end - start);
}

/// The edge [travel] points at — the axis it leans on, and the side of it.
///
/// [travel] runs from the layer's resting place to the custom point, so its
/// sign already names the side an enter comes from and a leave heads for. A
/// zero-length travel names no edge and keeps [fallback].
SlideDirection _nearestSlideDirection(
  Offset travel, {
  required SlideDirection fallback,
}) {
  if (travel == Offset.zero) return fallback;
  if (travel.dx.abs() >= travel.dy.abs()) {
    return travel.dx < 0 ? SlideDirection.left : SlideDirection.right;
  }
  return travel.dy < 0 ? SlideDirection.top : SlideDirection.bottom;
}

String _directionLabel(AppLocalizations l10n, SlideDirection direction) =>
    switch (direction) {
      SlideDirection.left => l10n.videoEditorTransitionDirectionLeft,
      SlideDirection.right => l10n.videoEditorTransitionDirectionRight,
      SlideDirection.top => l10n.videoEditorTransitionDirectionUp,
      SlideDirection.bottom => l10n.videoEditorTransitionDirectionDown,
    };

DivineIconName _directionIcon(SlideDirection direction) => switch (direction) {
  SlideDirection.left => DivineIconName.arrowLeft,
  SlideDirection.right => DivineIconName.arrowRight,
  SlideDirection.top => DivineIconName.arrowUp,
  SlideDirection.bottom => DivineIconName.arrowDown,
};

String _durationLabel(Duration duration) =>
    '${(duration.inMilliseconds / 1000).toStringAsFixed(2)}s';
