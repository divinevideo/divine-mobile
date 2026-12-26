import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Strikes an icon through with a diagonal slash, for a toggle whose icon
/// shows when it is off.
///
/// When [slashed] changes, the slash draws in from the top-left corner or
/// pulls back into it, cutting a gap into the icon as it goes, and the icon
/// pops: it grows briefly as the slash leaves and shrinks briefly as it
/// arrives. The first build shows the current state without animating.
/// Honours [MediaQueryData.disableAnimations].
///
/// The slash is drawn in [color], so pass the same colour the [child] icon is
/// tinted with. The geometry is laid out in 24ths of the [child]'s box and
/// scales with it, so on the camera's 32-unit glyphs the slash is as heavy
/// as their 3-unit strokes:
///
/// ```dart
/// DivineIconSlash(
///   slashed: !isGhostFrameVisible,
///   color: VineTheme.whiteText,
///   child: const DivineIcon(icon: .ghost, color: VineTheme.whiteText),
/// )
/// ```
///
/// Purely decorative: the control that hosts the icon announces whether it
/// is on.
class DivineIconSlash extends StatefulWidget {
  /// Creates a slash over [child].
  const DivineIconSlash({
    required this.slashed,
    required this.color,
    required this.child,
    super.key,
  });

  /// Whether the slash is drawn across the icon.
  final bool slashed;

  /// Colour of the slash.
  final Color color;

  /// The icon to strike through.
  final Widget child;

  /// How long the slash and the pop take.
  static const Duration duration = Duration(milliseconds: 320);

  @override
  State<DivineIconSlash> createState() => _DivineIconSlashState();
}

class _DivineIconSlashState extends State<DivineIconSlash>
    with SingleTickerProviderStateMixin {
  /// How far the icon grows while the slash leaves it.
  static const double _unslashPopScale = 1.18;

  /// How far the icon shrinks while the slash arrives.
  static const double _slashPopScale = 0.9;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: DivineIconSlash.duration,
    value: 1,
  );

  /// The slash finishes ahead of the pop, so it lands while the icon is
  /// still settling.
  late final Animation<double> _slashProgress = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0, 0.8, curve: Curves.easeOutCubic),
  );

  late double _fromLength = widget.slashed ? 1 : 0;
  late double _toLength = _fromLength;
  Animation<double> _scale = const AlwaysStoppedAnimation(1);

  /// The drawn share of the slash, from 0 (none) to 1 (corner to corner).
  double get _length =>
      _fromLength + (_toLength - _fromLength) * _slashProgress.value;

  @override
  void didUpdateWidget(DivineIconSlash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.slashed == oldWidget.slashed) return;

    // A change mid-animation turns the slash around where it is, rather than
    // jumping to the other end first.
    _fromLength = _length;
    _toLength = widget.slashed ? 1 : 0;
    final peak = widget.slashed ? _slashPopScale : _unslashPopScale;
    _scale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: peak,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: peak,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
    ]).animate(_controller);

    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final length = _length;
        return Transform.scale(
          scale: _scale.value,
          child: CustomPaint(
            foregroundPainter: _SlashPainter(
              length: length,
              color: widget.color,
            ),
            child: ClipPath(
              clipper: _SlashGapClipper(length),
              // An unslashed icon skips the clip layer altogether.
              clipBehavior: length > 0 ? Clip.antiAlias : Clip.none,
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Where the slash runs in a box of a given size, on the 24-unit icon grid.
class _SlashGeometry {
  _SlashGeometry(Size size, double length)
    : _unit = Offset(size.width / 24, size.height / 24),
      _length = length;

  /// Ends of the full slash: corner to corner at 45 degrees, its round caps
  /// reaching the icon's 1.875 edge.
  static const Offset _start = Offset(3, 3);
  static const Offset _end = Offset(21, 21);

  /// Matches the outline weight of the Divine glyphs.
  static const double _strokeWidth = 2.25;

  /// Clear space cut into the icon on each side of the slash.
  static const double _gap = 1.5;

  final Offset _unit;
  final double _length;

  Offset _scaled(Offset point) =>
      Offset(point.dx * _unit.dx, point.dy * _unit.dy);

  Offset get start => _scaled(_start);

  Offset get end => _scaled(Offset.lerp(_start, _end, _length)!);

  double get strokeWidth => _strokeWidth * _unit.dx;

  /// Half the width of the band cut out of the icon.
  double get gapRadius => (_strokeWidth / 2 + _gap) * _unit.dx;
}

/// Draws the slash itself, over the icon.
class _SlashPainter extends CustomPainter {
  const _SlashPainter({required this.length, required this.color});

  final double length;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (length <= 0) return;
    final geometry = _SlashGeometry(size, length);
    canvas.drawLine(
      geometry.start,
      geometry.end,
      Paint()
        ..color = color
        ..strokeWidth = geometry.strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SlashPainter oldDelegate) =>
      oldDelegate.length != length || oldDelegate.color != color;
}

/// Keeps everything of the icon but a band around the drawn part of the
/// slash, so the slash stands apart from the strokes it crosses.
class _SlashGapClipper extends CustomClipper<Path> {
  const _SlashGapClipper(this.length);

  final double length;

  @override
  Path getClip(Size size) {
    final geometry = _SlashGeometry(size, length);
    final radius = geometry.gapRadius;
    final delta = geometry.end - geometry.start;
    final band = Path()
      ..addRRect(
        RRect.fromLTRBR(
          -radius,
          -radius,
          delta.distance + radius,
          radius,
          Radius.circular(radius),
        ),
      );
    final transform = Matrix4.translationValues(
      geometry.start.dx,
      geometry.start.dy,
      0,
    )..rotateZ(math.atan2(delta.dy, delta.dx));

    // Generous bounds, so the clip never trims anything an icon paints past
    // its own box, such as a drop shadow.
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(size.longestSide))
      ..addPath(band.transform(transform.storage), Offset.zero);
  }

  @override
  bool shouldReclip(_SlashGapClipper oldClipper) => oldClipper.length != length;
}
