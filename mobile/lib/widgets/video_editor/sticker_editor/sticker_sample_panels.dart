// ABOUTME: The sticker sheet's panels: like a sheet of real stickers, each
// ABOUTME: holds a group's samples at sizes and angles of their own.

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_samples.dart';
import 'package:unified_logger/unified_logger.dart';

const double _margin = 16;
const double _gap = 10;

/// How much of the next panel shows at the edge, so it is clear there is one.
const double _peek = 16;

/// Every panel is as tall as the others, so what is below them stays in place
/// while the creator swipes from one to the next.
const double _panelHeight = 356;
const double _maxPanelWidth = 420;
const double _panelRadius = 28;

/// The groups of [samples], one panel each, to swipe through or to open by the
/// names above them.
class StickerSamplePanels extends StatefulWidget {
  const StickerSamplePanels({
    required this.samples,
    required this.onSelected,
    super.key,
  });

  final Map<StickerSampleGroup, List<StickerSample>> samples;

  /// Called with the kind of the tapped sample.
  final ValueChanged<Enum> onSelected;

  @override
  State<StickerSamplePanels> createState() => _StickerSamplePanelsState();
}

class _StickerSamplePanelsState extends State<StickerSamplePanels> {
  final _controller = ScrollController();
  int _index = 0;

  /// Whether swiping picks the name that is lit. A jump to a panel stops it
  /// until the next swipe: where several panels fit side by side, the last
  /// ones cannot be brought to the front.
  bool _followScroll = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification is UserScrollNotification &&
        notification.direction != ScrollDirection.idle) {
      _followScroll = true;
    }
    if (_followScroll && notification is ScrollUpdateNotification) {
      _light(_PanelSnapPhysics.panelAt(notification.metrics, _count));
    }
    // The sheet follows its own scrolling only.
    return true;
  }

  int get _count => widget.samples.length;

  void _light(int index) {
    if (index != _index) setState(() => _index = index);
  }

  void _open(int index) {
    _followScroll = false;
    _light(index);
    final position = _controller.position;
    final offset = math.min(
      index * _PanelSnapPhysics.extentOf(position, _count),
      position.maxScrollExtent,
    );
    if (context.reduceMotion) {
      position.jumpTo(offset);
      return;
    }
    runDetached(
      position.animateTo(
        offset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
      ),
      'show a group of stickers',
      logName: 'StickerSamplePanels',
      category: LogCategory.video,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      children: [
        _GroupNames(
          groups: widget.samples.keys.toList(),
          selected: _index,
          onTap: _open,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = math.min(
              _maxPanelWidth,
              constraints.maxWidth - _margin - _gap - _peek,
            );
            return NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: SingleChildScrollView(
                controller: _controller,
                scrollDirection: .horizontal,
                physics: _PanelSnapPhysics(count: _count),
                padding: const .symmetric(horizontal: _margin),
                child: Row(
                  spacing: _gap,
                  children: [
                    for (final samples in widget.samples.values)
                      SizedBox(
                        width: width,
                        height: _panelHeight,
                        child: _Panel(
                          child: _Arrangement(
                            samples: samples,
                            onSelected: widget.onSelected,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// The samples a search found, on one panel as tall as they need.
class StickerSampleResults extends StatelessWidget {
  const StickerSampleResults({
    required this.samples,
    required this.onSelected,
    super.key,
  });

  final List<StickerSample> samples;

  /// Called with the kind of the tapped sample.
  final ValueChanged<Enum> onSelected;

  static const double _cellHeight = 104;

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        children: [
          for (final pair in _pairs(samples))
            SizedBox(
              height: _cellHeight,
              child: Row(
                children: [
                  for (final sample in pair)
                    Expanded(
                      child: _StuckSample(
                        sample: sample,
                        showLabel: true,
                        onTap: () => onSelected(sample.kind),
                      ),
                    ),
                  if (pair.length == 1) const Spacer(),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static Iterable<List<StickerSample>> _pairs(
    List<StickerSample> samples,
  ) sync* {
    for (var i = 0; i < samples.length; i += 2) {
      yield samples.sublist(i, math.min(i + 2, samples.length));
    }
  }
}

/// Stops the row of panels with one of them at the start, or the last one at
/// the end.
class _PanelSnapPhysics extends ScrollPhysics {
  const _PanelSnapPhysics({required this.count, super.parent});

  /// How many panels the row has.
  final int count;

  /// From the start of one of [count] panels to the start of the next.
  static double extentOf(ScrollMetrics metrics, int count) =>
      (metrics.maxScrollExtent +
          metrics.viewportDimension -
          2 * _margin +
          _gap) /
      count;

  /// The panel in front at [metrics]' offset.
  static int panelAt(ScrollMetrics metrics, int count) =>
      metrics.pixels >= metrics.maxScrollExtent
      ? count - 1
      : (metrics.pixels / extentOf(metrics, count)).round().clamp(0, count - 1);

  @override
  _PanelSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _PanelSnapPhysics(count: count, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final extent = extentOf(position, count);
    // A fling goes on to the next panel, a slow drag to the nearest one.
    final fling = velocity.abs() < tolerance.velocity ? 0 : velocity.sign / 2;
    final target = ((position.pixels / extent + fling).round() * extent).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      target,
      velocity,
      tolerance: tolerance,
    );
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// The names of the [groups], the [selected] one lit.
class _GroupNames extends StatelessWidget {
  const _GroupNames({
    required this.groups,
    required this.selected,
    required this.onTap,
  });

  final List<StickerSampleGroup> groups;
  final int selected;
  final ValueChanged<int> onTap;

  static const double _minTapSize = 48;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Padding(
      padding: const .symmetric(horizontal: _margin - _gap),
      // Smaller where three long names do not fit side by side.
      child: FittedBox(
        fit: .scaleDown,
        child: Row(
          children: [
            for (final (index, group) in groups.indexed)
              Semantics(
                button: true,
                selected: index == selected,
                child: GestureDetector(
                  behavior: .opaque,
                  onTap: () => onTap(index),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: _minTapSize,
                      minHeight: _minTapSize,
                    ),
                    child: Padding(
                      padding: const .symmetric(horizontal: _gap),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          group.label(context.l10n),
                          style: VineTheme.titleMediumFont(
                            color: index == selected
                                ? colors.primaryText
                                : colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The backing the samples are stuck on.
class _Panel extends StatelessWidget {
  const _Panel({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.vineGreenLight,
        borderRadius: BorderRadius.circular(_panelRadius),
        // On the light sheet the pale green needs an edge.
        border: colors.isLight ? Border.all(color: colors.outline) : null,
      ),
      child: Padding(padding: const .all(10), child: child),
    );
  }
}

/// [samples] in two columns that fill the panel, each as tall as it needs
/// compared with the others in its column. A few go below one another instead,
/// larger and to the left and right in turn, so the panel does not look empty.
class _Arrangement extends StatelessWidget {
  const _Arrangement({required this.samples, required this.onSelected});

  final List<StickerSample> samples;
  final ValueChanged<Enum> onSelected;

  /// The most samples that go below one another.
  static const int _maxStaggered = 5;
  static const double _staggeredScale = 1.25;
  static const double _staggeredX = 0.8;

  @override
  Widget build(BuildContext context) {
    final isStaggered = samples.length <= _maxStaggered;
    final columns = isStaggered ? 1 : 2;
    return Row(
      spacing: 6,
      children: [
        for (var column = 0; column < columns; column++)
          Expanded(
            child: Column(
              children: [
                for (final (index, sample) in samples.indexed)
                  if (index % columns == column)
                    Expanded(
                      flex: _Spot.of(sample.kind).share,
                      child: _StuckSample(
                        sample: sample,
                        showLabel: _Spot.of(sample.kind).isCard,
                        scale: isStaggered ? _staggeredScale : 1,
                        x: switch (index) {
                          _ when !isStaggered => null,
                          _ when samples.length == 1 => 0,
                          _ => index.isEven ? -_staggeredX : _staggeredX,
                        },
                        onTap: () => onSelected(sample.kind),
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}

/// How a kind of sticker sits on its panel.
class _Spot {
  /// A white card, [width] wide at most, with its name below it.
  const _Spot.card(double this.width, this.angle, this.x, {required this.share})
    : height = null;

  /// A pill, [height] tall at most. It says what it is, so it has no name.
  const _Spot.pill(double this.height, this.angle, this.x)
    : width = null,
      share = height ~/ 1 + 16;

  factory _Spot.of(Enum kind) => switch (kind) {
    SocialStickerKind.poll => const _Spot.card(152, -0.05, -0.3, share: 104),
    SocialStickerKind.slider => const _Spot.card(140, 0.04, 0.4, share: 72),
    SocialStickerKind.quiz => const _Spot.card(140, -0.04, -0.6, share: 100),
    SocialStickerKind.countdown => const _Spot.card(124, 0.03, 0.2, share: 62),
    SocialStickerKind.addYours => const _Spot.card(158, 0.04, 0, share: 88),
    SocialStickerKind.question => const _Spot.card(
      152,
      -0.03,
      -0.6,
      share: 78,
    ),
    SocialStickerKind.replies => const _Spot.card(158, 0.03, 0, share: 82),
    SocialStickerKind.rsvp => const _Spot.card(138, -0.04, 0.5, share: 84),
    SocialStickerKind.reply => const _Spot.card(150, 0.03, 0, share: 72),
    SocialStickerKind.challenge => const _Spot.pill(46, -0.03, 0),
    SocialStickerKind.hashtag => const _Spot.pill(56, 0.05, 0.2),
    SocialStickerKind.mention => const _Spot.pill(50, 0.05, -0.4),
    SocialStickerKind.crew => const _Spot.pill(44, -0.04, 0),
    SocialStickerKind.link => const _Spot.pill(32, -0.05, 0.6),
    SocialStickerKind.soundCredit => const _Spot.pill(38, 0.04, -0.4),
    SocialStickerKind.playlist => const _Spot.pill(34, 0.04, -0.2),
    InfoStickerKind.time => const _Spot.pill(60, -0.05, -0.5),
    InfoStickerKind.weather => const _Spot.pill(48, 0.05, 0.3),
    InfoStickerKind.location => const _Spot.pill(46, 0.03, 0),
    InfoStickerKind.date => const _Spot.pill(34, -0.04, -0.4),
    InfoStickerKind.sun => const _Spot.pill(30, -0.03, -0.3),
    InfoStickerKind.dayCount => const _Spot.pill(36, 0.04, 0.5),
    InfoStickerKind.altitude => const _Spot.pill(42, 0.04, 0.4),
    InfoStickerKind.battery => const _Spot.pill(44, -0.05, 0.2),
    InfoStickerKind.recTimer => const _Spot.pill(36, -0.02, -0.4),
    InfoStickerKind.moon => const _Spot.pill(30, 0.02, 0),
    _ => throw ArgumentError.value(kind, 'kind', 'is no sticker kind'),
  };

  final double? width;
  final double? height;

  /// How far the sticker is turned, in radians.
  final double angle;

  /// Where it sits across its cell, from -1 at the start to 1 at the end.
  final double x;

  /// How much of its column's height it takes, compared with the others.
  final int share;

  bool get isCard => width != null;
}

/// A [sample] stuck on a panel at its [_Spot], with its name below it when
/// [showLabel]. The whole cell takes the tap.
class _StuckSample extends StatelessWidget {
  const _StuckSample({
    required this.sample,
    required this.showLabel,
    required this.onTap,
    this.scale = 1,
    this.x,
  });

  final StickerSample sample;
  final bool showLabel;
  final VoidCallback onTap;

  /// How much larger than at its [_Spot] it is.
  final double scale;

  /// Where it sits across its cell instead of at [_Spot.x], when given.
  final double? x;

  /// Keeps the corners of a turned sticker off its neighbours.
  static const EdgeInsets _padding = .symmetric(horizontal: 2, vertical: 2);

  @override
  Widget build(BuildContext context) {
    final spot = _Spot.of(sample.kind);
    final sticker = Transform.rotate(
      angle: spot.angle,
      child: SizedBox(
        width: switch (spot.width) {
          final width? => width * scale,
          null => null,
        },
        height: switch (spot.height) {
          final height? => height * scale,
          null => null,
        },
        // It is drawn in white, so it brings the dark of a video along.
        child: sample.kind == InfoStickerKind.recTimer
            ? _DarkGround(child: sample.child)
            : FittedBox(child: sample.child),
      ),
    );
    return Semantics(
      label: sample.label,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: .opaque,
        onTap: onTap,
        child: Padding(
          padding: _padding,
          child: Align(
            alignment: AlignmentDirectional(x ?? spot.x, 0),
            child: Column(
              mainAxisSize: .min,
              spacing: 2,
              children: [
                Flexible(child: sticker),
                if (showLabel)
                  Text(
                    sample.label,
                    maxLines: 1,
                    overflow: .ellipsis,
                    textScaler: MediaQuery.textScalerOf(
                      context,
                    ).clamp(maxScaleFactor: fixedRowTextScaleLimit),
                    style: VineTheme.labelSmallFont(
                      color: VineTheme.onPrimary,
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

class _DarkGround extends StatelessWidget {
  const _DarkGround({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.onPrimary,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 12, vertical: 6),
        child: FittedBox(child: child),
      ),
    );
  }
}
