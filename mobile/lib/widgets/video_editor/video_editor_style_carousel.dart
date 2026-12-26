// ABOUTME: Styles to swipe through, one large in the middle, above the name of
// ABOUTME: that one; shared by the audio visualizer and voice-effect sheets.

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/utils/mounted_post_frame.dart';

/// Every one of [styles], one large in the middle and its neighbours peeking
/// in from the sides, over the name of the one in the middle.
///
/// A swipe, or a tap on a neighbour, picks the next one. The row has no end:
/// the last style is followed by the first. It starts at [picked] and from
/// then on moves by itself.
class VideoEditorStyleCarousel<T> extends StatelessWidget {
  /// Creates a carousel of [styles].
  const VideoEditorStyleCarousel({
    required this.styles,
    required this.picked,
    required this.onPicked,
    required this.semanticLabel,
    required this.nameOf,
    required this.styleBuilder,
    this.descriptionOf,
    this.onSettled,
    super.key,
  });

  /// The most of the width a style takes, which leaves room for a glimpse of
  /// the next one.
  static const double _maxWidthFactor = 0.68;
  static const double _maxStyleWidth = 300;

  /// Width of a style against its height.
  static const double _styleAspectRatio = 4 / 3;

  /// The styles in the order they follow each other.
  final List<T> styles;

  /// The one of [styles] picked last.
  final T picked;

  /// Called with the style that comes to the middle, while it still moves
  /// there; `null` holds the carousel still.
  final ValueChanged<T>? onPicked;

  /// Called once the carousel comes to rest after it picked a style.
  final VoidCallback? onSettled;

  /// What a screen reader calls the choice.
  final String semanticLabel;

  /// What a style is called.
  final String Function(T style) nameOf;

  /// A line that says more about a style, under its name; `null` for none.
  final String Function(T style)? descriptionOf;

  /// Builds the picture of a style. A screen reader skips it: it changes the
  /// style by its name.
  final Widget Function(BuildContext context, T style, {required bool isPicked})
  styleBuilder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.min(
          _maxStyleWidth,
          constraints.maxWidth * _maxWidthFactor,
        );
        return _Styles<T>(
          // The scroll position counts in pages of a fixed size.
          key: ValueKey(constraints.maxWidth),
          carousel: this,
          styleSize: Size(width, width / _styleAspectRatio),
          width: constraints.maxWidth,
        );
      },
    );
  }
}

class _Styles<T> extends StatefulWidget {
  const _Styles({
    required this.carousel,
    required this.styleSize,
    required this.width,
    super.key,
  });

  final VideoEditorStyleCarousel<T> carousel;

  /// Size of the style in the middle.
  final Size styleSize;

  /// Width of the whole carousel.
  final double width;

  @override
  State<_Styles<T>> createState() => _StylesState<T>();
}

class _StylesState<T> extends State<_Styles<T>> {
  /// Space between the style in the middle and where a neighbour would start
  /// at full size.
  static const double _spacing = 8;

  /// How many rounds of the styles lie before the first page, so a swipe back
  /// from the first one finds the last.
  static const int _roundsBefore = 1000;

  late int _page =
      _roundsBefore * widget.carousel.styles.length +
      widget.carousel.styles.indexOf(widget.carousel.picked);

  /// Whether a style was picked since the carousel last came to rest.
  bool _hasPicked = false;

  late final PageController _controller = PageController(
    initialPage: _page,
    viewportFraction: (widget.styleSize.width + _spacing) / widget.width,
  );

  bool get _isHeld => widget.carousel.onPicked == null;

  @override
  void didUpdateWidget(_Styles<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Held on the way to another style, it goes back to the one picked.
    if (_isHeld && oldWidget.carousel.onPicked != null) {
      addPostFrameCallbackIfMounted(() {
        if (_controller.hasClients && _controller.page != _page) {
          _controller.jumpToPage(_page);
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  T _styleAt(int page) {
    final styles = widget.carousel.styles;
    return styles[page % styles.length];
  }

  void _goTo(int page) {
    if (_isHeld) return;
    if (context.reduceMotion) {
      _controller.jumpToPage(page);
      return;
    }
    // The page it reaches is picked in [_onPageChanged].
    _controller
        .animateToPage(
          page,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
        )
        .ignore();
  }

  void _onPageChanged(int page) {
    if (_isHeld) return;
    _page = page;
    _hasPicked = true;
    widget.carousel.onPicked?.call(_styleAt(page));
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    if (!_isHeld && _hasPicked) {
      _hasPicked = false;
      widget.carousel.onSettled?.call();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final carousel = widget.carousel;
    return Column(
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: widget.styleSize.height,
          child: NotificationListener<ScrollEndNotification>(
            onNotification: _onScrollEnd,
            child: PageView.builder(
              controller: _controller,
              physics: _isHeld ? const NeverScrollableScrollPhysics() : null,
              onPageChanged: _onPageChanged,
              itemBuilder: (context, page) {
                final style = _styleAt(page);
                final isPicked = style == carousel.picked;
                return _Style(
                  controller: _controller,
                  page: page,
                  size: widget.styleSize,
                  onTap: isPicked ? null : () => _goTo(page),
                  child: carousel.styleBuilder(
                    context,
                    style,
                    isPicked: isPicked,
                  ),
                );
              },
            ),
          ),
        ),
        _StyleName<T>(
          carousel: carousel,
          onPrevious: _isHeld ? null : () => _goTo(_page - 1),
          onNext: _isHeld ? null : () => _goTo(_page + 1),
        ),
      ],
    );
  }
}

/// One style, smaller and fainter the further it is from the middle.
class _Style extends StatelessWidget {
  const _Style({
    required this.controller,
    required this.page,
    required this.size,
    required this.onTap,
    required this.child,
  });

  static const double _neighbourScale = 0.85;
  static const double _neighbourOpacity = 0.4;

  final PageController controller;
  final int page;
  final Size size;

  /// Brings this style to the middle, or `null` while it is there.
  final VoidCallback? onTap;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final towardsMiddle = Directionality.of(context) == .ltr ? -1 : 1;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final middle =
            controller.hasClients && controller.position.haveDimensions
            ? controller.page!
            : controller.initialPage.toDouble();
        final offset = (page - middle).clamp(-1.0, 1.0);
        final distance = offset.abs();
        // A style shrinks around its own middle, away from its neighbour, so
        // it is moved back by as much.
        final gap = size.width * (1 - _neighbourScale) / 2;
        return Transform.translate(
          offset: Offset(gap * offset * towardsMiddle, 0),
          child: Transform.scale(
            scale: lerpDouble(1, _neighbourScale, distance),
            child: Opacity(
              opacity: lerpDouble(1, _neighbourOpacity, distance)!,
              child: child,
            ),
          ),
        );
      },
      child: Center(
        child: SizedBox.fromSize(
          size: size,
          child: GestureDetector(
            behavior: .opaque,
            // A screen reader changes the style by its name below.
            excludeFromSemantics: true,
            onTap: onTap,
            child: ExcludeSemantics(child: child),
          ),
        ),
      ),
    );
  }
}

/// What the picked style is called, over a dot for each one to swipe through.
///
/// To a screen reader it is one adjustable value, in place of the swipe.
class _StyleName<T> extends StatelessWidget {
  const _StyleName({
    required this.carousel,
    required this.onPrevious,
    required this.onNext,
  });

  static const double _dotSize = 6;

  final VideoEditorStyleCarousel<T> carousel;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final styles = carousel.styles;
    final picked = styles.indexOf(carousel.picked);
    String nameAt(int index) => carousel.nameOf(styles[index % styles.length]);
    final description = carousel.descriptionOf?.call(carousel.picked);
    final colors = context.vineColors;
    return Semantics(
      container: true,
      label: carousel.semanticLabel,
      value: nameAt(picked),
      hint: description,
      increasedValue: onNext == null ? null : nameAt(picked + 1),
      decreasedValue: onPrevious == null ? null : nameAt(picked - 1),
      onIncrease: onNext,
      onDecrease: onPrevious,
      child: ExcludeSemantics(
        child: Padding(
          padding: const .fromLTRB(16, 20, 16, 0),
          child: Column(
            spacing: 12,
            children: [
              Column(
                spacing: 4,
                children: [
                  Text(
                    nameAt(picked),
                    textAlign: .center,
                    style: VineTheme.titleMediumFont(color: colors.primaryText),
                  ),
                  if (description != null)
                    // On one line, so what is below stays where it is during
                    // a swipe.
                    FittedBox(
                      fit: .scaleDown,
                      child: Text(
                        description,
                        style: VineTheme.bodyMediumFont(
                          color: colors.secondaryText,
                        ),
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisAlignment: .center,
                spacing: _dotSize,
                children: [
                  for (var index = 0; index < styles.length; index++)
                    AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 150,
                      ).autoReduceMotion(context),
                      width: index == picked ? 3 * _dotSize : _dotSize,
                      height: _dotSize,
                      decoration: BoxDecoration(
                        color: colors.primaryText.withValues(
                          alpha: index == picked ? 1 : .25,
                        ),
                        borderRadius: BorderRadius.circular(_dotSize / 2),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
