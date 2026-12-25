// ABOUTME: The split-screen layout as it will look: the border colour behind
// ABOUTME: every cell, each cell showing its clip framed, pan and pinch to reframe

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/utils/video_editor_utils.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_cell_actions.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_cell_shape_widgets.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_keyboard_target.dart';

/// The frame the layout splits, with every cell where the export will put it.
///
/// Panning or pinching the marked cell moves or zooms the footage inside it, so
/// the render shows what is on screen. Every other touch passes through to the
/// carousel around it. The frame is a video canvas and stays dark in both
/// appearances.
class SplitScreenLayoutPreview extends StatefulWidget {
  const SplitScreenLayoutPreview({
    required this.preset,
    required this.isCurrent,
    required this.marksCell,
    required this.onCellTap,
    required this.onReplaceClip,
    super.key,
  });

  /// Corner radius of the frame on screen. The video itself is square-cornered;
  /// the rounding only sets the preview off from the screen around it.
  static const double frameRadius = 28;

  /// The layout shown, which next to the picked one is another than that.
  final SplitScreenLayoutPreset preset;

  /// Whether [preset] is the picked layout, the only one to point out a cell.
  final bool isCurrent;

  /// Whether the selected cell, once filled, is marked: ringed, with its
  /// clip's length and the buttons for it. Without that the layout looks as it
  /// will render.
  final bool marksCell;

  /// Called with the index of a tapped cell.
  final ValueChanged<int> onCellTap;

  /// Picks another clip for the selected cell.
  final VoidCallback onReplaceClip;

  @override
  State<SplitScreenLayoutPreview> createState() =>
      _SplitScreenLayoutPreviewState();
}

class _SplitScreenLayoutPreviewState extends State<SplitScreenLayoutPreview> {
  /// Whether fingers are moving footage, which the buttons would cover.
  bool _isReframing = false;

  @override
  void didUpdateWidget(SplitScreenLayoutPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!widget.isCurrent || !widget.marksCell) && _isReframing) {
      _isReframing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // The inputs of the cell rects rather than the rects themselves: those
    // are a new list each time, which would rebuild every cell on every pan.
    final (:frameAspectRatio, :borderColor, :gap) = context.select(
      (SplitScreenLayoutCubit cubit) => (
        frameAspectRatio: cubit.state.frameAspectRatio,
        borderColor: cubit.state.borderColor,
        gap: cubit.state.gap,
      ),
    );
    final cells = widget.preset.cells(aspectRatio: frameAspectRatio, gap: gap);
    final marksCell = widget.isCurrent && widget.marksCell;

    return BlocListener<SplitScreenLayoutCubit, SplitScreenLayoutState>(
      // Dropping a marked cell's scale recognizer mid-gesture disposes it
      // without calling onScaleEnd, so clear the flag when the mark moves.
      listenWhen: (previous, current) =>
          _isReframing &&
          (previous.selectedCellIndex != current.selectedCellIndex ||
              previous.preset != current.preset ||
              current.selectedCell == null),
      listener: (_, _) => setState(() => _isReframing = false),
      child: Center(
        child: AspectRatio(
          aspectRatio: frameAspectRatio,
          child: ClipRRect(
            borderRadius: .circular(SplitScreenLayoutPreview.frameRadius),
            child: ColoredBox(
              color: borderColor,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = constraints.biggest;
                  return Stack(
                    children: [
                      if (widget.isCurrent)
                        Positioned.fill(
                          child: _TapsBesideCells(
                            cells: [
                              for (final cell in cells)
                                _inFrame(cell.rect, size),
                            ],
                            onCellTap: widget.onCellTap,
                          ),
                        ),
                      for (final (index, cell) in cells.indexed)
                        _PositionedCell(
                          index: index,
                          cell: cell,
                          frame: size,
                          // A window over a cell, such as a
                          // picture-in-picture one, would hide its badge.
                          coveredBy: cells.skip(index + 1).toList(),
                          isWindow: _isWindow(
                            cell.rect,
                            cells.map((cell) => cell.rect),
                          ),
                          isCurrent: widget.isCurrent,
                          marksCell: marksCell,
                          onTap: () => widget.onCellTap(index),
                          onReframingChanged: (isReframing) =>
                              setState(() => _isReframing = isReframing),
                        ),
                      if (widget.isCurrent)
                        _SelectedCellActions(
                          frame: size,
                          isHidden: !marksCell || _isReframing,
                          onReplace: widget.onReplaceClip,
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Where [rect], in fractions, lies in a [frame] on screen.
Rect _inFrame(Rect rect, Size frame) => Rect.fromLTWH(
  rect.left * frame.width,
  rect.top * frame.height,
  rect.width * frame.width,
  rect.height * frame.height,
);

/// Whether [cell] is a small one lying on top of another of the [cells].
bool _isWindow(Rect cell, Iterable<Rect> cells) => cells.any(
  (other) => other != cell && other.expandToInclude(cell) == other,
);

/// Gives a tap right beside a tiny cell to that cell, which with a wide gap is
/// too small to hit. Lies under the cells, so it only gets what they leave.
class _TapsBesideCells extends StatelessWidget {
  const _TapsBesideCells({required this.cells, required this.onCellTap});

  /// How far from its middle a cell can be tapped, however small it is.
  static const double _reach = 24;

  final List<Rect> cells;
  final ValueChanged<int> onCellTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: .opaque,
      // Each cell is its own button to a screen reader.
      excludeFromSemantics: true,
      onTapUp: (details) {
        int? nearest;
        var distance = _reach;
        for (final (index, cell) in cells.indexed) {
          final toCell = (cell.center - details.localPosition).distance;
          if (toCell > distance) continue;
          nearest = index;
          distance = toCell;
        }
        if (nearest != null) onCellTap(nearest);
      },
    );
  }
}

/// The buttons over the selected cell, while there is a clip in it.
class _SelectedCellActions extends StatelessWidget {
  const _SelectedCellActions({
    required this.frame,
    required this.isHidden,
    required this.onReplace,
  });

  final Size frame;
  final bool isHidden;
  final VoidCallback onReplace;

  @override
  Widget build(BuildContext context) {
    final (:preset, :index, :cell, :isWindow, :isFilled) = context.select((
      SplitScreenLayoutCubit cubit,
    ) {
      final cells = cubit.state.cellRects;
      final cell = cells[cubit.state.selectedCellIndex];
      return (
        preset: cubit.state.preset,
        index: cubit.state.selectedCellIndex,
        cell: cell,
        isWindow: _isWindow(cell, cells),
        isFilled: cubit.state.selectedCell != null,
      );
    });
    if (!isFilled) return const SizedBox.shrink();
    final cubit = context.read<SplitScreenLayoutCubit>();
    // Another cell can be tapped just before a button is let go, in the frame
    // that still shows it.
    void onThisCell(VoidCallback action) {
      if (cubit.state.preset != preset) return;
      if (cubit.state.selectedCellIndex == index) action();
    }

    return SplitScreenCellActions(
      // A finger held on a button lets go of it when another cell is tapped,
      // rather than changing that cell.
      key: ValueKey((preset, index)),
      cell: _inFrame(cell, frame),
      frame: frame,
      isWindow: isWindow,
      isHidden: isHidden,
      onReplace: () => onThisCell(onReplace),
      onRemove: () => onThisCell(cubit.selectedCellCleared),
    );
  }
}

/// A cell placed in a [frame] of the preview, from its rect in fractions.
///
/// Where the cell reaches a rounded corner of the frame it is rounded to
/// match, so its selection border follows the corner instead of being cut off
/// by it.
class _PositionedCell extends StatelessWidget {
  const _PositionedCell({
    required this.index,
    required this.cell,
    required this.frame,
    required this.coveredBy,
    required this.isWindow,
    required this.isCurrent,
    required this.marksCell,
    required this.onTap,
    required this.onReframingChanged,
  });

  final int index;
  final SplitScreenCellGeometry cell;
  final Size frame;

  /// The cells stacked on top of this one.
  final List<SplitScreenCellGeometry> coveredBy;

  /// Whether the cell is a small one lying on top of another.
  final bool isWindow;

  final bool isCurrent;
  final bool marksCell;
  final VoidCallback onTap;
  final ValueChanged<bool> onReframingChanged;

  @override
  Widget build(BuildContext context) {
    final cell = _inFrame(this.cell.rect, frame);
    final covered = [
      for (final above in coveredBy)
        if (_inFrame(above.rect, frame) case final rect
            when rect.overlaps(cell))
          above.shape.pathIn(rect.shift(-cell.topLeft)),
    ];

    // A cell inset from a corner by the gap needs that much less rounding to
    // stay inside it — the same rule as concentric rounded rects.
    Radius corner(double fromSide, double fromEnd) {
      final radius =
          SplitScreenLayoutPreview.frameRadius - math.max(fromSide, fromEnd);
      return radius > 0 ? Radius.circular(radius) : Radius.zero;
    }

    return Positioned.fromRect(
      rect: cell,
      child: _LayoutCell(
        index: index,
        shape: this.cell.shape,
        covered: covered,
        isWindow: isWindow,
        isCurrent: isCurrent,
        marksCell: marksCell,
        onTap: onTap,
        onReframingChanged: onReframingChanged,
        borderRadius: BorderRadius.only(
          topLeft: corner(cell.left, cell.top),
          topRight: corner(frame.width - cell.right, cell.top),
          bottomLeft: corner(cell.left, frame.height - cell.bottom),
          bottomRight: corner(
            frame.width - cell.right,
            frame.height - cell.bottom,
          ),
        ),
      ),
    );
  }
}

class _LayoutCell extends StatefulWidget {
  const _LayoutCell({
    required this.index,
    required this.shape,
    required this.borderRadius,
    required this.covered,
    required this.isWindow,
    required this.isCurrent,
    required this.marksCell,
    required this.onTap,
    required this.onReframingChanged,
  });

  final int index;
  final SplitScreenCellShape shape;
  final BorderRadius borderRadius;

  /// The outlines of the cells on top of this one, in its own coordinates:
  /// the duration badge keeps clear of them.
  final List<Path> covered;

  /// Whether the cell is a small one lying on top of another.
  final bool isWindow;

  final bool isCurrent;
  final bool marksCell;
  final VoidCallback onTap;

  /// Called with `true` when fingers start to move the footage, and with
  /// `false` once they let go.
  final ValueChanged<bool> onReframingChanged;

  @override
  State<_LayoutCell> createState() => _LayoutCellState();
}

class _LayoutCellState extends State<_LayoutCell> {
  /// The cell's zoom when the fingers came down. A pinch reports its scale
  /// against the start of the gesture, not against the previous update.
  double _gestureStartZoom = 1;

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final (:cell, :isSelected) = context.select(
      (SplitScreenLayoutCubit cubit) => (
        cell: cubit.state.cells[index],
        isSelected: widget.isCurrent && cubit.state.selectedCellIndex == index,
      ),
    );
    final cubit = context.read<SplitScreenLayoutCubit>();
    final number = '${index + 1}';
    final isMarked = cell != null && isSelected && widget.marksCell;

    return LayoutBuilder(
      builder: (context, constraints) {
        final badge = isMarked ? _badgePlacement(constraints.biggest) : null;
        // Cut outside the gesture detector, which would otherwise take every
        // touch in the cell's rect: a tap off a round or slanted cell's shape
        // belongs to the cell underneath.
        return SplitScreenCellClip(
          shape: widget.shape,
          borderRadius: widget.borderRadius,
          child: Semantics(
            button: true,
            // As shown: a filled cell is ringed only while it is marked.
            selected: cell == null ? isSelected : isMarked,
            label: cell == null
                ? context.l10n.videoEditorLayoutCellEmptySemanticLabel(number)
                : context.l10n.videoEditorLayoutCellSemanticLabel(number),
            // The badge says it on screen; a screen reader hears it here.
            value: cell == null
                ? null
                : context.l10n.libraryClipDuration(
                    cell.playbackDuration.toFormattedSeconds(),
                  ),
            child: SplitScreenKeyboardTarget(
              onActivate: widget.isCurrent ? widget.onTap : null,
              builder: (context, {required isFocused}) => _CellGestures(
                onTap: widget.onTap,
                onScaleStart: isMarked
                    ? (_) {
                        _gestureStartZoom = cell.zoom;
                        widget.onReframingChanged(true);
                      }
                    : null,
                onScaleEnd: isMarked
                    ? (_) => widget.onReframingChanged(false)
                    : null,
                onScaleUpdate: isMarked
                    ? (details) => cubit.cellReframed(
                        index,
                        focalPoint:
                            details.localFocalPoint - details.focalPointDelta,
                        delta: details.focalPointDelta,
                        zoom: _gestureStartZoom * details.scale,
                        cellSize: constraints.biggest,
                      )
                    : null,
                child: Stack(
                  fit: .expand,
                  children: [
                    if (cell == null)
                      _EmptyCell(
                        shape: widget.shape,
                        borderRadius: widget.borderRadius,
                        isHighlighted: isSelected,
                      )
                    else
                      _CellFootage(
                        thumbnailPath: cell.clip.thumbnailPath,
                        sourceAspectRatio: cell.clip.videoAspectRatio,
                        alignment: cell.alignment,
                        zoom: cell.zoom,
                      ),
                    if (cell != null && badge != null)
                      Positioned(
                        left: badge.left,
                        right: badge.right,
                        top: badge.top,
                        bottom: badge.bottom,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth:
                                constraints.maxWidth -
                                2 * _DurationBadge.margin,
                          ),
                          // Some languages write the length out longer.
                          child: FittedBox(
                            fit: .scaleDown,
                            child: _DurationBadge(
                              duration: cell.playbackDuration,
                            ),
                          ),
                        ),
                      ),
                    _SelectionRing(
                      shape: widget.shape,
                      borderRadius: widget.borderRadius,
                      isShown: isMarked || isFocused,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Where the duration badge goes in a cell of [size]: its bottom-left
  /// corner, or the bottom-right one when that needs less moving — another
  /// cell covers the left, or the cell's shape cuts it away. `null` where the
  /// cell has no room for it clear of its buttons.
  ({double? left, double? right, double? top, double? bottom})? _badgePlacement(
    Size size,
  ) {
    if (!_DurationBadge.fitsIn(size, isWindow: widget.isWindow)) return null;
    ({Offset offset, double moved}) at(Alignment corner) =>
        splitScreenBadgeOffset(
          shape: widget.shape,
          cell: size,
          badge: _DurationBadge.typicalSize,
          corner: corner,
          covered: widget.covered,
        );
    final left = at(Alignment.bottomLeft);
    if (left.moved == 0) {
      return (
        left: _DurationBadge.margin,
        right: null,
        top: null,
        bottom: _DurationBadge.margin,
      );
    }
    final right = at(Alignment.bottomRight);
    if (right.moved == 0) {
      return (
        left: null,
        right: _DurationBadge.margin,
        top: null,
        bottom: _DurationBadge.margin,
      );
    }
    final best = right.moved < left.moved ? right : left;
    if (!SplitScreenCellActions.isNextTo(size, isWindow: widget.isWindow) &&
        Rect.fromCenter(
          center: size.center(Offset.zero),
          width: SplitScreenCellActions.sizeOver(size).width,
          height: SplitScreenCellActions.sizeOver(size).height,
        ).overlaps(best.offset & _DurationBadge.typicalSize)) {
      return null;
    }
    return (
      left: best.offset.dx,
      right: null,
      top: best.offset.dy,
      bottom: null,
    );
  }
}

/// Takes the touches on a cell, a pan or pinch ahead of the carousel's swipe.
///
/// A pan starts at the same distance as the swipe and counts it in any
/// direction, and a second finger starts a pinch at once, so the footage under
/// the fingers always wins over the layout around it. Without scale callbacks
/// the swipe has the touch to itself.
class _CellGestures extends StatelessWidget {
  const _CellGestures({
    required this.onTap,
    required this.onScaleStart,
    required this.onScaleUpdate,
    required this.onScaleEnd,
    required this.child,
  });

  final VoidCallback onTap;
  final GestureScaleStartCallback? onScaleStart;
  final GestureScaleUpdateCallback? onScaleUpdate;
  final GestureScaleEndCallback? onScaleEnd;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final touchSlop =
        MediaQuery.maybeGestureSettingsOf(context)?.touchSlop ?? kTouchSlop;
    return RawGestureDetector(
      behavior: .opaque,
      gestures: {
        if (onScaleStart != null)
          _FootageGestureRecognizer:
              GestureRecognizerFactoryWithHandlers<_FootageGestureRecognizer>(
                () => _FootageGestureRecognizer(debugOwner: this),
                (recognizer) => recognizer
                  ..onStart = onScaleStart
                  ..onUpdate = onScaleUpdate
                  ..onEnd = onScaleEnd
                  // A pan starts at twice this, the carousel's swipe at the
                  // device's own.
                  ..gestureSettings = DeviceGestureSettings(
                    touchSlop: touchSlop / 2,
                  ),
              ),
      },
      child: GestureDetector(behavior: .opaque, onTap: onTap, child: child),
    );
  }
}

/// Takes a pinch as soon as the second finger is down.
///
/// The swipe adds up how far all fingers move sideways. With one finger still,
/// the middle and the distance between the two change by less, so the swipe
/// would win.
class _FootageGestureRecognizer extends ScaleGestureRecognizer {
  _FootageGestureRecognizer({super.debugOwner});

  @override
  void handleEvent(PointerEvent event) {
    super.handleEvent(event);
    if (event is PointerDownEvent && pointerCount > 1) {
      resolve(GestureDisposition.accepted);
    }
  }
}

/// The line around the marked cell, or the one a keyboard is on: white, or the brand green where a light
/// border next to it would swallow a white one.
class _SelectionRing extends StatelessWidget {
  const _SelectionRing({
    required this.shape,
    required this.borderRadius,
    required this.isShown,
  });

  final SplitScreenCellShape shape;
  final BorderRadius borderRadius;
  final bool isShown;

  @override
  Widget build(BuildContext context) {
    final isBesideLightBorder = context.select(
      (SplitScreenLayoutCubit cubit) =>
          cubit.state.gap > 0 &&
          ThemeData.estimateBrightnessForColor(cubit.state.borderColor) ==
              Brightness.light,
    );
    return AnimatedOpacity(
      opacity: isShown ? 1 : 0,
      duration: const Duration(milliseconds: 150).autoReduceMotion(context),
      child: SplitScreenCellOutline(
        shape: shape,
        borderRadius: borderRadius,
        width: 3,
        color: isBesideLightBorder ? VineTheme.primary : VineTheme.whiteText,
      ),
    );
  }
}

/// A plus on a disc, which is white in the next cell to fill.
class _EmptyCell extends StatelessWidget {
  const _EmptyCell({
    required this.shape,
    required this.borderRadius,
    required this.isHighlighted,
  });

  /// The disc at its largest; a small window shows a smaller one.
  static const double _discSize = 56;

  final SplitScreenCellShape shape;
  final BorderRadius borderRadius;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VineTheme.neutral10,
      child: Stack(
        alignment: .center,
        children: [
          // Tells empty cells apart where no gap lies between them.
          SplitScreenCellOutline(
            shape: shape,
            borderRadius: borderRadius,
            width: 0.5,
            color: VineTheme.borderWhite25,
          ),
          FractionallySizedBox(
            widthFactor: 0.6,
            heightFactor: 0.6,
            child: Center(
              child: FittedBox(
                fit: .scaleDown,
                child: AnimatedContainer(
                  duration: const Duration(
                    milliseconds: 150,
                  ).autoReduceMotion(context),
                  width: _discSize,
                  height: _discSize,
                  alignment: .center,
                  decoration: BoxDecoration(
                    shape: .circle,
                    color: isHighlighted
                        ? VineTheme.whiteText
                        : VineTheme.whiteText.withValues(alpha: 0.14),
                  ),
                  child: DivineIcon(
                    icon: .plus,
                    size: 28,
                    color: isHighlighted
                        ? VineTheme.onPrimary
                        : VineTheme.whiteText,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The clip's poster frame laid out where the render will draw the clip's
/// frame — see [splitScreenFootageRect] — so the cell shows what it will hold.
///
/// The poster stands in for the whole frame: it is laid out at the shape of
/// the clip's video, not its own, because that is what the cell is cut from.
class _CellFootage extends StatelessWidget {
  const _CellFootage({
    required this.thumbnailPath,
    required this.sourceAspectRatio,
    required this.alignment,
    required this.zoom,
  });

  final String? thumbnailPath;
  final double sourceAspectRatio;
  final Alignment alignment;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final thumbnail = thumbnailPath;
    const missing = ColoredBox(color: VineTheme.neutral10);
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final footage = splitScreenFootageRect(
            cellSize: constraints.biggest,
            sourceAspectRatio: sourceAspectRatio,
            alignment: alignment,
            zoom: zoom,
          );
          // A Stack clips to its own bounds, which cuts the overhang away.
          return Stack(
            children: [
              Positioned.fromRect(
                rect: footage,
                child: thumbnail == null
                    ? missing
                    : ClipThumbnailImage(
                        path: thumbnail,
                        fit: .cover,
                        placeholder: missing,
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// How long the cell's clip plays.
class _DurationBadge extends StatelessWidget {
  const _DurationBadge({required this.duration});

  /// About how much room the badge takes, for finding a place it fits.
  static const typicalSize = Size(44, 20);

  /// Space between the badge and the edges of its cell.
  static const double margin = 6;

  /// How much height the badge needs under the buttons over a cell's middle.
  static const double _room = 28;

  /// How small a cell with its buttons next to it can be to have room for the
  /// badge, also a round one.
  static const double _minSide = 64;

  /// How narrow a cell can be to have room for the badge in its corner.
  static final double _minWidth = typicalSize.width + 2 * margin;

  /// Whether a cell of [size] has room for the badge clear of its buttons,
  /// which a small one has next to it.
  static bool fitsIn(
    Size size, {
    required bool isWindow,
  }) => SplitScreenCellActions.isNextTo(size, isWindow: isWindow)
      ? size.shortestSide >= _minSide
      : size.width >= _minWidth &&
            size.height >=
                SplitScreenCellActions.sizeOver(size).height + 2 * _room;

  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: VineTheme.scrim65,
            borderRadius: .circular(8),
          ),
          child: Padding(
            padding: const .symmetric(horizontal: 6, vertical: 2),
            child: Text(
              context.l10n.libraryClipDuration(duration.toFormattedSeconds()),
              style: VineTheme.labelSmallFont(color: VineTheme.whiteText),
            ),
          ),
        ),
      ),
    );
  }
}
