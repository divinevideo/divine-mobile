// ABOUTME: The split-screen layouts to swipe through, each showing the clips
// ABOUTME: picked so far, over the name of the one in the middle

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/split_screen_layout/split_screen_layout_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/split_screen_layout.dart';
import 'package:openvine/utils/mounted_post_frame.dart';
import 'package:openvine/widgets/video_editor/eyedropper/eyedropper_source.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_keyboard_target.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_controls.dart';
import 'package:openvine/widgets/video_editor/split_screen_layout/split_screen_layout_preview.dart';

/// The layouts of the clip count in use, one large in the middle and its
/// neighbours peeking in from the sides.
///
/// A swipe, or a tap on a neighbour, picks the next one. The row has no end:
/// the last layout is followed by the first.
class SplitScreenLayoutCarousel extends StatelessWidget {
  const SplitScreenLayoutCarousel({
    required this.marksCell,
    required this.onCellTap,
    required this.onReplaceClip,
    required this.onMovingChanged,
    super.key,
  });

  /// The most of the width a layout takes, which leaves room for a glimpse of
  /// the next one.
  static const double _maxWidthFactor = 0.76;

  /// See [SplitScreenLayoutPreview.marksCell].
  final bool marksCell;

  /// Called with the index of a tapped cell of the picked layout.
  final ValueChanged<int> onCellTap;

  /// Picks another clip for the selected cell.
  final VoidCallback onReplaceClip;

  /// Called when the layouts start to move and when they rest on one, which is
  /// the picked one by then.
  final ValueChanged<bool> onMovingChanged;

  /// Stacks the fading carousels under [current], one for each clip count: a
  /// count that was left twice during a fade is in [previous] twice, under the
  /// same key.
  static Widget _stackOfEachCount(Widget? current, List<Widget> previous) {
    final byKey = {for (final child in previous) child.key: child};
    return Stack(
      alignment: .center,
      children: [...byKey.values, ?current],
    );
  }

  @override
  Widget build(BuildContext context) {
    final (:frameAspectRatio, :clipCount) = context.select(
      (SplitScreenLayoutCubit cubit) => (
        frameAspectRatio: cubit.state.frameAspectRatio,
        clipCount: cubit.state.preset.cellCount,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.biggest;
        final frame = applyBoxFit(
          .contain,
          Size(frameAspectRatio, 1),
          Size(
            room.width * _maxWidthFactor,
            math.max(0, room.height - _LayoutName.heightOf(context)),
          ),
        ).destination;
        if (frame.isEmpty) return const SizedBox.shrink();
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 200).autoReduceMotion(context),
          layoutBuilder: _stackOfEachCount,
          child: KeyedSubtree(
            key: ValueKey(clipCount),
            child: _Layouts(
              // The scroll position counts in pages of a fixed size.
              key: ValueKey((frame.width, room.width)),
              presets: SplitScreenLayoutPreset.holding(clipCount),
              frame: frame,
              width: room.width,
              marksCell: marksCell,
              onCellTap: onCellTap,
              onReplaceClip: onReplaceClip,
              onMovingChanged: onMovingChanged,
            ),
          ),
        );
      },
    );
  }
}

class _Layouts extends StatefulWidget {
  const _Layouts({
    required this.presets,
    required this.frame,
    required this.width,
    required this.marksCell,
    required this.onCellTap,
    required this.onReplaceClip,
    required this.onMovingChanged,
    super.key,
  });

  final List<SplitScreenLayoutPreset> presets;

  /// Size of the layout in the middle.
  final Size frame;

  /// Width of the whole carousel.
  final double width;

  final bool marksCell;
  final ValueChanged<int> onCellTap;
  final VoidCallback onReplaceClip;
  final ValueChanged<bool> onMovingChanged;

  @override
  State<_Layouts> createState() => _LayoutsState();
}

class _LayoutsState extends State<_Layouts> {
  /// Space between the layout in the middle and where a neighbour would start
  /// at full size.
  static const double _spacing = 8;

  /// How many rounds of the layouts lie before the first page, so a swipe back
  /// from the first one finds the last.
  static const int _roundsBefore = 1000;

  late int _page;

  /// The page a tap brings to the middle, until it is there: the pages passed
  /// on the way are not picked.
  int? _target;

  /// Whether another clip count was picked since these layouts last told how
  /// they move. Picking theirs again during the fade brings them back as they
  /// are.
  bool _wasLeft = false;
  late final PageController _controller;

  @override
  void initState() {
    super.initState();
    final picked = widget.presets.indexOf(
      context.read<SplitScreenLayoutCubit>().state.preset,
    );
    _page = _roundsBefore * widget.presets.length + math.max(0, picked);
    _controller = PageController(
      initialPage: _page,
      viewportFraction: math.min(
        1,
        (widget.frame.width + _spacing) / widget.width,
      ),
    );
    // The layouts this replaces may have gone while they were moving.
    addPostFrameCallbackIfMounted(() => widget.onMovingChanged(false));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  SplitScreenLayoutPreset _presetAt(int page) =>
      widget.presets[page % widget.presets.length];

  Future<void> _goTo(int page) async {
    // Nothing would say that an outgoing carousel has come to rest.
    if (_isOutgoing) return;
    if (context.reduceMotion) {
      _controller.jumpToPage(page);
      return;
    }
    // Picked before it gets there, so Done right after the tap renders it.
    _pick(page);
    _target = page;
    // Replacing a running animation sends no start of its own.
    if ((_controller.page! - page).abs() > 0.01) widget.onMovingChanged(true);
    await _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
    );
    if (!mounted || _target != page) return;
    _target = null;
    // A finger can stop the layouts on the way, closer to another one.
    final nearest = _controller.page?.round();
    if (nearest != null && nearest != page) _pick(nearest);
  }

  void _onPageChanged(int page) {
    if (_target == null) _pick(page);
  }

  /// Whether another clip count was picked, so this carousel is fading out in
  /// the AnimatedSwitcher.
  bool get _isOutgoing =>
      context.read<SplitScreenLayoutCubit>().state.preset.cellCount !=
      widget.presets.first.cellCount;

  void _pick(int page) {
    // An outgoing carousel must not jump the clip count back if its swipe
    // settles past the halfway point.
    if (_isOutgoing) return;
    _page = page;
    context.read<SplitScreenLayoutCubit>().presetSelected(_presetAt(page));
  }

  bool _onScroll(ScrollNotification notification) {
    if (_isOutgoing) return false;
    if (notification is ScrollStartNotification) widget.onMovingChanged(true);
    if (notification is ScrollEndNotification) {
      final page = _controller.page!;
      // A finger can also stop them between two layouts.
      if ((page - page.round()).abs() < 0.01) widget.onMovingChanged(false);
    }
    return false;
  }

  /// Follows a layout picked other than by a swipe.
  void _onPresetChanged(BuildContext context, SplitScreenLayoutState state) {
    final shown = widget.presets.indexOf(_presetAt(_page));
    final picked = widget.presets.indexOf(state.preset);
    if (picked == -1) {
      _wasLeft = true;
      return;
    }
    if (picked != shown) _controller.jumpToPage(_page + picked - shown);
    if (!_wasLeft) return;
    _wasLeft = false;
    // Another layout can have come to the middle meanwhile, which picked none.
    final nearest = _controller.page!.round();
    if (_target == null && nearest != _page) _pick(nearest);
    // The ones shown in between may have gone while they were moving.
    addPostFrameCallbackIfMounted(
      () => widget.onMovingChanged(
        _controller.position.isScrollingNotifier.value,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplitScreenLayoutCubit, SplitScreenLayoutState>(
      listenWhen: (previous, current) =>
          previous.preset != current.preset ||
          (previous.isApplying && !current.isApplying),
      listener: _onPresetChanged,
      child: Column(
        mainAxisAlignment: .center,
        children: [
          SizedBox(
            height: widget.frame.height,
            // What the border colour's eyedropper picks from.
            child: EyedropperSourceRegion(
              child: NotificationListener<ScrollNotification>(
                onNotification: _onScroll,
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: _onPageChanged,
                  itemBuilder: (context, page) => _Layout(
                    controller: _controller,
                    page: page,
                    preset: _presetAt(page),
                    frame: widget.frame,
                    marksCell: widget.marksCell,
                    onTap: () => _goTo(page),
                    onCellTap: widget.onCellTap,
                    onReplaceClip: widget.onReplaceClip,
                  ),
                ),
              ),
            ),
          ),
          _LayoutName(
            presets: widget.presets,
            lastPicked: () => _page % widget.presets.length,
            onPrevious: () => _goTo(_page - 1),
            onNext: () => _goTo(_page + 1),
          ),
        ],
      ),
    );
  }
}

/// One layout, smaller and fainter the further it is from the middle.
class _Layout extends StatelessWidget {
  const _Layout({
    required this.controller,
    required this.page,
    required this.preset,
    required this.frame,
    required this.marksCell,
    required this.onTap,
    required this.onCellTap,
    required this.onReplaceClip,
  });

  static const double _neighbourScale = 0.85;
  static const double _neighbourOpacity = 0.4;

  final PageController controller;
  final int page;
  final SplitScreenLayoutPreset preset;
  final Size frame;
  final bool marksCell;

  /// Brings this layout to the middle, while it is not there.
  final VoidCallback onTap;

  final ValueChanged<int> onCellTap;
  final VoidCallback onReplaceClip;

  @override
  Widget build(BuildContext context) {
    final isPicked = context.select(
      (SplitScreenLayoutCubit cubit) => cubit.state.preset == preset,
    );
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
        // A layout shrinks around its own middle, away from its neighbour, so
        // it is moved back by as much.
        final gap = frame.width * (1 - _neighbourScale) / 2;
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
          size: frame,
          child: GestureDetector(
            behavior: .opaque,
            // A screen reader changes the layout by its name below.
            excludeFromSemantics: true,
            onTap: isPicked ? null : onTap,
            child: IgnorePointer(
              ignoring: !isPicked,
              child: ExcludeSemantics(
                excluding: !isPicked,
                child: SplitScreenLayoutPreview(
                  preset: preset,
                  isCurrent: isPicked,
                  marksCell: marksCell,
                  onCellTap: onCellTap,
                  onReplaceClip: onReplaceClip,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the picked layout is called, over a dot for each one to swipe through.
///
/// To a screen reader it is one adjustable value, in place of the swipe.
class _LayoutName extends StatelessWidget {
  const _LayoutName({
    required this.presets,
    required this.lastPicked,
    required this.onPrevious,
    required this.onNext,
  });

  static const double _topPadding = 16;
  static const double _spacing = 10;
  static const double _dotSize = 6;

  /// Past this a long name would only be shrunk again to fit the width.
  static const double _maxTextScale = 1.5;

  final List<SplitScreenLayoutPreset> presets;

  /// Index of the layout to keep naming once one for another clip count is
  /// picked and this name fades out.
  final ValueGetter<int> lastPicked;

  final VoidCallback onPrevious;
  final VoidCallback onNext;

  static TextStyle _style(BuildContext context) =>
      VineTheme.headlineSmallFont(color: context.vineColors.primaryText);

  static double _lineHeight(BuildContext context) {
    final style = _style(context);
    return context.textScaler
            .clamp(maxScaleFactor: _maxTextScale)
            .scale(style.fontSize!) *
        style.height!;
  }

  /// The same for every name, so the layouts keep their size during a swipe.
  static double heightOf(BuildContext context) =>
      _topPadding + _lineHeight(context) + _spacing + _dotSize;

  @override
  Widget build(BuildContext context) {
    final index = context.select(
      (SplitScreenLayoutCubit cubit) => presets.indexOf(cubit.state.preset),
    );
    final picked = index == -1 ? lastPicked() : index;
    String nameAt(int index) =>
        splitScreenPresetLabel(context, presets[index % presets.length]);
    final color = context.vineColors.primaryText;

    return Semantics(
      container: true,
      label: context.l10n.videoEditorLayoutTitle,
      value: nameAt(picked),
      increasedValue: nameAt(picked + 1),
      decreasedValue: nameAt(picked - 1),
      onIncrease: onNext,
      onDecrease: onPrevious,
      // The row has no end, so going on reaches every layout.
      child: SplitScreenKeyboardTarget(
        onActivate: onNext,
        builder: (context, {required isFocused}) => DecoratedBox(
          position: .foreground,
          decoration: ShapeDecoration(
            shape: StadiumBorder(
              side: isFocused
                  ? BorderSide(
                      width: 2,
                      color: context.vineColors.accentPositive,
                    )
                  : BorderSide.none,
            ),
          ),
          child: ExcludeSemantics(
            child: Padding(
              padding: const .only(top: _topPadding, left: 16, right: 16),
              child: Column(
                spacing: _spacing,
                children: [
                  SizedBox(
                    height: _lineHeight(context),
                    child: FittedBox(
                      fit: .scaleDown,
                      child: MediaQuery.withClampedTextScaling(
                        maxScaleFactor: _maxTextScale,
                        child: Text(
                          nameAt(picked),
                          style: _style(context),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: .center,
                    spacing: _dotSize,
                    children: [
                      for (final index in presets.indexed.map(
                        (entry) => entry.$1,
                      ))
                        AnimatedContainer(
                          duration: const Duration(
                            milliseconds: 150,
                          ).autoReduceMotion(context),
                          width: index == picked ? 3 * _dotSize : _dotSize,
                          height: _dotSize,
                          decoration: BoxDecoration(
                            color: color.withValues(
                              alpha: index == picked ? 1 : 0.25,
                            ),
                            borderRadius: .circular(_dotSize / 2),
                          ),
                        ),
                    ],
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
