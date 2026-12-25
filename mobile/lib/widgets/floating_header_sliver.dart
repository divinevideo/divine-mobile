// ABOUTME: A sliver header that scrolls away with the content and comes back
// ABOUTME: whole on the way up, also below a nested scroll view's pinned bar.

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show clampDouble;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// A header that scrolls away with the content under it, and slides back over
/// it as soon as the viewer scrolls up.
///
/// Flutter's own floating headers do not work in the body of a
/// [NestedScrollView]. They come back at the top of the body, which is behind
/// the pinned bar once the outer header is gone, and they lose track of the
/// direction when a flick starts to coast.
class FloatingHeaderSliver extends StatefulWidget {
  /// Creates a header that slides in or out in [duration] when a scroll leaves
  /// it halfway.
  const FloatingHeaderSliver({
    required this.duration,
    required this.child,
    super.key,
  });

  /// How long the header takes to finish sliding. Zero does it at once.
  final Duration duration;

  /// The header, as tall as it wants to be.
  final Widget child;

  /// Brings back the whole [FloatingHeaderSliver] that [context] is inside,
  /// without moving the content. Does nothing outside one.
  static void reveal(BuildContext context) =>
      context.findAncestorStateOfType<_FloatingHeaderSliverState>()?.reveal();

  @override
  State<FloatingHeaderSliver> createState() => _FloatingHeaderSliverState();
}

/// Slides a [FloatingHeaderSliver] in and out.
class _FloatingHeaderSliverState extends State<FloatingHeaderSliver>
    with SingleTickerProviderStateMixin {
  final GlobalKey _sliverKey = GlobalKey();
  late final AnimationController _slide;
  Animation<double> _hidden = const AlwaysStoppedAnimation(0);
  ScrollPosition? _position;
  double _lastPixels = 0;

  _RenderFloatingHeader? get _header =>
      _sliverKey.currentContext?.findRenderObject() as _RenderFloatingHeader?;

  @override
  void initState() {
    super.initState();
    _slide = AnimationController(vsync: this)
      ..addListener(() => _header?.hidden = _hidden.value);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.of(context).position;
    if (position == _position) return;
    _stopListening();
    _position = position;
    _lastPixels = position.hasPixels ? position.pixels : 0;
    position.addListener(_onMoved);
    position.isScrollingNotifier.addListener(_onScrollingChanged);
  }

  @override
  void dispose() {
    _stopListening();
    _slide.dispose();
    super.dispose();
  }

  void _stopListening() {
    _position?.removeListener(_onMoved);
    _position?.isScrollingNotifier.removeListener(_onScrollingChanged);
  }

  void _onMoved() {
    final pixels = _position!.pixels;
    if (pixels == _lastPixels) return;
    _header?.isReturning = pixels < _lastPixels && !_isAtEnd();
    _lastPixels = pixels;
  }

  /// Whether the last of the content is on screen. A move that ends here is the
  /// content springing back or getting shorter, never the viewer scrolling up.
  bool _isAtEnd() {
    final position = _position!;
    return position.hasContentDimensions &&
        position.pixels >= position.maxScrollExtent;
  }

  void _onScrollingChanged() {
    if (_position!.isScrollingNotifier.value) {
      _slide.stop();
    } else if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      // A resize can end a scroll in the middle of layout, when nothing may
      // move.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_position!.isScrollingNotifier.value) _finishSliding();
      });
    } else {
      _finishSliding();
    }
  }

  void _finishSliding() {
    final header = _header;
    if (header == null) return;
    _slideTo(header.isReturning ? 0 : header.maxHidden);
  }

  /// Brings the whole header back without moving the content.
  void reveal() => _slideTo(0);

  void _slideTo(double hidden) {
    final header = _header;
    if (header == null || header.hidden == hidden) return;
    _hidden = _slide.drive(
      Tween<double>(
        begin: header.hidden,
        end: hidden,
      ).chain(CurveTween(curve: Curves.easeInOut)),
    );
    _slide
      ..duration = widget.duration
      ..forward(from: 0);
  }

  @override
  Widget build(BuildContext context) =>
      _FloatingHeader(key: _sliverKey, isAtEnd: _isAtEnd, child: widget.child);
}

class _FloatingHeader extends SingleChildRenderObjectWidget {
  const _FloatingHeader({
    required this.isAtEnd,
    required super.child,
    super.key,
  });

  final ValueGetter<bool> isAtEnd;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFloatingHeader(isAtEnd);
}

class _RenderFloatingHeader extends RenderSliverSingleBoxAdapter {
  _RenderFloatingHeader(this._isAtEnd);

  final ValueGetter<bool> _isAtEnd;

  /// Whether the last move was back up towards the header.
  bool isReturning = false;

  /// How much of the header is above the top edge that the viewer sees.
  double get hidden => _hidden;
  double _hidden = 0;
  set hidden(double value) {
    if (value == _hidden) return;
    _hidden = value;
    markNeedsLayout();
  }

  /// The most that can be hidden: near the top the header is in its own place.
  double get maxHidden => math.min(_height, _scrolled ?? 0);

  double _height = 0;

  /// How far the header's own place has gone past the top edge, as of the last
  /// layout.
  double? _scrolled;
  double _lastScrollOffset = 0;

  /// How much of this scroll view is behind what is pinned above it.
  double get _covered {
    for (var node = parent; node != null; node = node.parent) {
      if (node is RenderSliver && node.constraints.axis == constraints.axis) {
        return math.max(0, node.constraints.overlap);
      }
    }
    return 0;
  }

  @override
  void performLayout() {
    final constraints = this.constraints;
    assert(
      constraints.axisDirection == AxisDirection.down,
      'The header only goes above content that scrolls down',
    );
    child!.layout(constraints.asBoxConstraints(), parentUsesSize: true);
    final height = _height = child!.size.height;

    final covered = _covered;
    final scrolled = constraints.scrollOffset + covered;
    var moved = scrolled - (_scrolled ?? 0);
    if (_isAtEnd()) {
      moved -= math.min(0, constraints.scrollOffset - _lastScrollOffset);
    }
    _lastScrollOffset = constraints.scrollOffset;
    if (_scrolled != null && moved != 0) isReturning = moved < 0;
    _scrolled = scrolled;
    _hidden = math.min(clampDouble(_hidden + moved, 0, height), scrolled);

    final top = covered - _hidden;
    final cutOff = math.min<double>(0, top);
    final paintOrigin = math.min<double>(
      math.max(0, top),
      constraints.remainingPaintExtent,
    );
    final paintExtent = clampDouble(
      height + cutOff,
      0,
      constraints.remainingPaintExtent - paintOrigin,
    );
    geometry = SliverGeometry(
      scrollExtent: height,
      // Stays at the top edge when the content is pulled down past it.
      paintOrigin: paintOrigin + math.min(0, constraints.overlap),
      paintExtent: paintExtent,
      layoutExtent: clampDouble(
        height - constraints.scrollOffset,
        0,
        paintExtent,
      ),
      maxPaintExtent: height,
      hasVisualOverflow: true,
    );
    (child!.parentData! as SliverPhysicalParentData).paintOffset = Offset(
      0,
      cutOff,
    );
  }

  @override
  double childMainAxisPosition(RenderBox child) =>
      (child.parentData! as SliverPhysicalParentData).paintOffset.dy;
}
