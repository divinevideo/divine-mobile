// ABOUTME: The row of filters through the record button, the one behind it
// ABOUTME: picked, and the picked filter shown in the button when it changes.

import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:divine_camera/divine_camera.dart' show CameraPreviewWidget;
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

const double _tileSize = 56;
const double _tileSpacing = 12;

/// The width of one filter's place in the strip: a tile and the gap beside
/// it.
const double _slotWidth = _tileSize + _tileSpacing;

/// The record button's size, and the inner square of it the picked filter
/// shows in (see the record button).
const double _recordButtonSize = 96;
const double _recordButtonInnerSize = 64;
const double _recordButtonInnerRadius = 20;

/// How much farther out the tiles beside the middle sit, so they clear the
/// record button with the strip's usual gap.
const double _recordButtonClearance =
    _recordButtonSize / 2 + _tileSpacing + _tileSize / 2 - _slotWidth;
const Duration _fadeDuration = Duration(milliseconds: 220);

/// How long the picked filter takes to grow into the record button, and to
/// fade back out of it.
const Duration _buttonPreviewInDuration = Duration(milliseconds: 280);
const Duration _buttonPreviewOutDuration = Duration(milliseconds: 360);

/// How long the button's preview cross-fades from one filter to the next.
const Duration _buttonPreviewSwapDuration = Duration(milliseconds: 160);

/// How small the record button's preview starts, and a tile ends behind the
/// button, as a share of its full size.
const double _buttonPreviewStartScale = 0.78;
const double _tileBehindButtonScale = 0.6;

/// Whether the strip is faded out in [state] (see [VideoRecorderFilterStrip]).
bool _isStripHidden(VideoRecorderBlocState state) =>
    state.isShutterActive ||
    state.hasRecordingInFlight ||
    state.isActionRailExpanded;
const Duration _scrollDuration = Duration(milliseconds: 250);

/// The filter names in strip order: no filter, then the most used first.
final List<String?> _filterNames = CaptureLook.filterChoices;

/// A row of the editor's filters at the record button's height, after a
/// tile for none, while [VideoRecorderBlocState.offersFilters].
///
/// The tile in the middle, behind the record button, is always the picked
/// one; the tiles beside it make room for the button. The row scrolls freely
/// and comes to rest with a tile in the middle; the filter passing the middle
/// is picked as it goes, with a tick, so the viewfinder follows the scroll.
/// Tapping a tile, or swiping across the viewfinder, brings the filter it
/// picks to the middle. Each tile shows the live camera through its filter,
/// over the contrast and saturation of the look, the way the viewfinder
/// shows it once picked.
///
/// The strip fades out while a take runs, since the take keeps the look it
/// ends with, and while the rail is unfolded, whose names reach over it.
class VideoRecorderFilterStrip extends StatelessWidget {
  const VideoRecorderFilterStrip({super.key});

  /// The height of the strip: the record button's, which sits in its middle.
  static const double extent = _recordButtonSize;

  @override
  Widget build(BuildContext context) {
    final (offersFilters, isHidden) = context.select(
      (VideoRecorderBloc b) => (b.state.offersFilters, _isStripHidden(b.state)),
    );
    if (!offersFilters) return const SizedBox.shrink();
    return AnimatedOpacity(
      opacity: isHidden ? 0 : 1,
      duration: _fadeDuration.autoReduceMotion(context),
      child: IgnorePointer(
        ignoring: isHidden,
        child: ExcludeSemantics(
          excluding: isHidden,
          child: const SizedBox(height: extent, child: _FilterRow()),
        ),
      ),
    );
  }
}

class _FilterRow extends StatefulWidget {
  const _FilterRow();

  @override
  State<_FilterRow> createState() => _FilterRowState();
}

class _FilterRowState extends State<_FilterRow> {
  late final ScrollController _controller;

  /// The tile in the middle as the strip last stood.
  late int _middleIndex;

  /// The tile a move started here is heading for. Tiles it passes on the way
  /// are not picks.
  int? _movingTo;
  int _moveId = 0;

  @override
  void initState() {
    super.initState();
    _middleIndex = _filterNames.indexOf(
      context.read<VideoRecorderBloc>().state.captureLook.filterModel?.name,
    );
    _controller = ScrollController(
      initialScrollOffset: _middleIndex * _slotWidth,
    )..addListener(_onScrolled);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onScrolled() {
    final index = (_controller.offset / _slotWidth).round().clamp(
      0,
      _filterNames.length - 1,
    );
    if (index == _middleIndex) return;
    _middleIndex = index;
    if (_movingTo != null) return;
    final bloc = context.read<VideoRecorderBloc>();
    // A take keeps the look it was started with.
    if (_isTakeRunning(bloc.state)) return;
    final look = bloc.state.captureLook;
    final name = _filterNames[index];
    // Dispatch each crossing. Several moves can arrive before the Bloc
    // responds, including a return to the Bloc’s still-current filter.
    bloc.add(
      VideoRecorderCaptureLookChanged(
        look.withFilter(name),
        fromFilterScroll: true,
      ),
    );
    runDetached(
      HapticFeedback.selectionClick(),
      'play filter strip tick',
      logName: 'VideoRecorderFilterStrip',
      category: LogCategory.ui,
    );
  }

  /// Stops the strip where it is heading and puts the picked filter [name]
  /// back in the middle, so a fling still running when a take starts cannot
  /// change the take's filter.
  void _parkOn(String? name) {
    final index = _filterNames.indexOf(name);
    if (!_controller.hasClients || index < 0) return;
    _movingTo = index;
    _controller.jumpTo(index * _slotWidth);
    _movingTo = null;
  }

  /// A viewfinder swipe can change the pick even during a drag. Ignore the
  /// strip's own picks, but let a new pick reverse an unfinished animation.
  void _bringToMiddle(String? name) {
    final index = _filterNames.indexOf(name);
    if (!_controller.hasClients || index < 0) return;
    if (index == (_movingTo ?? _middleIndex)) return;
    final offset = index * _slotWidth;
    // animateTo asserts on a zero duration.
    if (context.reduceMotion) {
      _movingTo = index;
      _controller.jumpTo(offset);
      _movingTo = null;
      return;
    }
    _movingTo = index;
    final moveId = ++_moveId;
    _controller
        .animateTo(offset, duration: _scrollDuration, curve: Curves.easeOut)
        .whenComplete(() {
          if (!mounted || moveId != _moveId || _movingTo != index) return;
          _movingTo = null;
          // Touching the strip cancels animateTo, even when the finger
          // lifts without dragging. Finish the pick before the old slot
          // can snap back under the button.
          if (_middleIndex != index) _parkOn(name);
        })
        .ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = context.select((VideoRecorderBloc b) => b.state.captureLook);
    final picked = look.filterModel?.name;
    return MultiBlocListener(
      listeners: [
        BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
          listenWhen: (previous, current) =>
              !current.captureLookFromFilterScroll &&
              previous.captureLook.filterModel?.name !=
                  current.captureLook.filterModel?.name,
          listener: (context, state) =>
              _bringToMiddle(state.captureLook.filterModel?.name),
        ),
        BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
          listenWhen: (previous, current) =>
              !_isTakeRunning(previous) && _isTakeRunning(current),
          listener: (context, state) =>
              _parkOn(state.captureLook.filterModel?.name),
        ),
      ],
      child: Semantics(
        identifier: SemanticIds.cameraFilterStrip,
        container: true,
        explicitChildNodes: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Center the end tiles. Keep one slot of each margin inside
            // the list when it fits, so the first and last tiles can still
            // take taps where they move out over that margin.
            final margin = ((constraints.maxWidth - _slotWidth) / 2).clamp(
              0.0,
              double.infinity,
            );
            final spacer = margin >= _slotWidth ? 1 : 0;
            return ListView.builder(
              controller: _controller,
              scrollDirection: .horizontal,
              physics: const _SlotSnapPhysics(),
              padding: .symmetric(horizontal: margin - spacer * _slotWidth),
              itemExtent: _slotWidth,
              itemCount: _filterNames.length + 2 * spacer,
              semanticChildCount: _filterNames.length,
              // Put these inside the translation in _AroundRecordButton.
              // Wrapping it would clip taps to the untranslated slot.
              addSemanticIndexes: false,
              addRepaintBoundaries: false,
              itemBuilder: (context, slot) {
                final index = slot - spacer;
                if (index < 0 || index >= _filterNames.length) {
                  return const SizedBox.shrink();
                }
                final name = _filterNames[index];
                final filtered = look.withFilter(name);
                return _AroundRecordButton(
                  index: index,
                  controller: _controller,
                  child: Center(
                    child: _FilterTile(
                      label: name ?? l10n.videoRecorderFilterOriginal,
                      isSelected: name == picked,
                      matrix: filtered.previewMatrix,
                      onTap: () {
                        final bloc = context.read<VideoRecorderBloc>();
                        if (_isTakeRunning(bloc.state)) return;
                        bloc.add(VideoRecorderCaptureLookChanged(filtered));
                      },
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Moves the tile at [index] out of the record button's way: the tiles
/// beside the middle are pushed outward, by less the nearer they get, and
/// the one reaching the middle shrinks and fades into the button, where the
/// button's preview takes it over.
class _AroundRecordButton extends StatelessWidget {
  const _AroundRecordButton({
    required this.index,
    required this.controller,
    required this.child,
  });

  final int index;
  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final towardsEnd = Directionality.of(context) == TextDirection.rtl
        ? -1.0
        : 1.0;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final offset = controller.hasClients
            ? controller.offset
            : controller.initialScrollOffset;
        // How far the tile sits from the middle, along the scroll.
        final fromMiddle = index * _slotWidth - offset;
        final distance = fromMiddle.abs();
        final stepOut =
            _recordButtonClearance * (distance / _slotWidth).clamp(0.0, 1.0);
        // 1 at the middle, 0 from most of a slot away.
        final nearness = Curves.easeIn.transform(
          (1 - distance / (_slotWidth * 0.8)).clamp(0.0, 1.0),
        );
        return Transform.translate(
          offset: Offset(towardsEnd * fromMiddle.sign * stepOut, 0),
          child: Opacity(
            opacity: 1 - nearness,
            // The picked tile still tells a screen reader it is picked.
            alwaysIncludeSemantics: true,
            child: Transform.scale(
              scale: lerpDouble(1, _tileBehindButtonScale, nearness),
              child: child,
            ),
          ),
        );
      },
      child: IndexedSemantics(
        index: index,
        child: RepaintBoundary(child: child),
      ),
    );
  }
}

/// The picked filter inside the record button, for a moment after it
/// changes, while [VideoRecorderBlocState.offersFilters]: the live camera
/// through it grows into the button's inner square from a tile's round
/// shape, cross-fades as the filter changes, and fades back out.
class VideoRecorderFilterButtonPreview extends StatefulWidget {
  const VideoRecorderFilterButtonPreview({super.key});

  /// The size of the preview, the record button's inner square.
  static const double size = _recordButtonInnerSize;

  /// How long the preview stays after the last change.
  static const Duration showFor = Duration(milliseconds: 900);

  @override
  State<VideoRecorderFilterButtonPreview> createState() =>
      _VideoRecorderFilterButtonPreviewState();
}

class _VideoRecorderFilterButtonPreviewState
    extends State<VideoRecorderFilterButtonPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _buttonPreviewInDuration,
    reverseDuration: _buttonPreviewOutDuration,
  );
  late final Animation<double> _shown = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  Timer? _hideTimer;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _show() {
    _hideTimer?.cancel();
    _hideTimer = Timer(VideoRecorderFilterButtonPreview.showFor, _hide);
    _animateTo(1);
  }

  void _hide({bool now = false}) {
    _hideTimer?.cancel();
    if (!mounted) return;
    if (now) {
      _controller.value = 0;
      return;
    }
    _animateTo(0);
  }

  void _animateTo(double target) {
    if (context.reduceMotion) {
      _controller.value = target;
    } else if (target == 1) {
      _controller.forward().ignore();
    } else {
      _controller.reverse().ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final (offersFilters, look) = context.select(
      (VideoRecorderBloc b) => (b.state.offersFilters, b.state.captureLook),
    );
    return MultiBlocListener(
      listeners: [
        BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
          listenWhen: (previous, current) =>
              current.offersFilters &&
              !_isTakeRunning(current) &&
              previous.captureLook.filterModel?.name !=
                  current.captureLook.filterModel?.name,
          listener: (context, state) => _show(),
        ),
        // A take covers the button with its own state at once.
        BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
          listenWhen: (previous, current) =>
              !_isTakeRunning(previous) && _isTakeRunning(current),
          listener: (context, state) => _hide(now: true),
        ),
      ],
      child: !offersFilters
          ? const SizedBox.shrink()
          // The button under it takes the taps and names itself.
          : IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedBuilder(
                  animation: _shown,
                  builder: (context, child) {
                    final shown = _shown.value;
                    // Nothing drawn, and no camera view kept, while hidden.
                    if (shown == 0) {
                      return const SizedBox.square(
                        dimension: VideoRecorderFilterButtonPreview.size,
                      );
                    }
                    return Opacity(
                      opacity: shown.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: lerpDouble(_buttonPreviewStartScale, 1, shown),
                        child: ClipRRect(
                          // From a tile's circle to the button's square.
                          borderRadius: .circular(
                            lerpDouble(
                              VideoRecorderFilterButtonPreview.size / 2,
                              _recordButtonInnerRadius,
                              shown,
                            )!,
                          ),
                          child: child,
                        ),
                      ),
                    );
                  },
                  child: SizedBox.square(
                    dimension: VideoRecorderFilterButtonPreview.size,
                    child: AnimatedSwitcher(
                      duration: _buttonPreviewSwapDuration.autoReduceMotion(
                        context,
                      ),
                      child: _FilterPreview(
                        key: ValueKey(look.filterModel?.name),
                        matrix: look.previewMatrix,
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

/// Whether a take is running or being written in [state].
bool _isTakeRunning(VideoRecorderBlocState state) =>
    state.isShutterActive || state.hasRecordingInFlight;

/// Lets the strip scroll freely, momentum and all, and come to rest with a
/// tile in the middle: where a fling would stop is moved to the nearest
/// tile.
class _SlotSnapPhysics extends ScrollPhysics {
  const _SlotSnapPhysics({super.parent});

  @override
  _SlotSnapPhysics applyTo(ScrollPhysics? ancestor) =>
      _SlotSnapPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    final natural = super.createBallisticSimulation(position, velocity);
    // Past an end the platform brings it back to the end, which is a tile.
    if (position.outOfRange) return natural;
    final tolerance = toleranceFor(position);
    final restsAt = natural?.x(double.infinity) ?? position.pixels;
    final target = ((restsAt / _slotWidth).round() * _slotWidth).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if ((target - position.pixels).abs() < tolerance.distance &&
        velocity.abs() < tolerance.velocity) {
      return null;
    }
    // Too slow to pass the tile it is on: springs back onto it.
    final isOnTarget =
        (position.pixels / _slotWidth).round() * _slotWidth == target;
    if (isOnTarget || velocity.abs() <= tolerance.velocity) {
      return ScrollSpringSimulation(
        spring,
        position.pixels,
        target,
        velocity,
        tolerance: tolerance,
      );
    }
    return FrictionSimulation.through(
      position.pixels,
      target,
      velocity,
      tolerance.velocity * velocity.sign,
    );
  }
}

/// A round tile of the live camera through [matrix], ringed brighter while
/// [isSelected].
class _FilterTile extends StatelessWidget {
  const _FilterTile({
    required this.label,
    required this.isSelected,
    required this.matrix,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final List<double>? matrix;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: _tileSize,
          height: _tileSize,
          padding: const .all(3),
          decoration: BoxDecoration(
            shape: .circle,
            // Over the camera picture, so the colours do not follow the
            // appearance.
            border: .all(
              color: isSelected
                  ? VineTheme.whiteText
                  : VineTheme.whiteText.withValues(alpha: 0.5),
              width: isSelected ? 3 : 1.5,
            ),
          ),
          child: ClipOval(child: _FilterPreview(matrix: matrix)),
        ),
      ),
    );
  }
}

/// The live camera through [matrix], cropped to fill its box, or as it is
/// for none.
class _FilterPreview extends StatelessWidget {
  const _FilterPreview({required this.matrix, super.key});

  final List<double>? matrix;

  @override
  Widget build(BuildContext context) {
    // Rebuilt with the viewfinder, so a tile follows a lens flip.
    final textureId = context.select(
      (VideoRecorderBloc b) => b.state.previewTextureId,
    );
    // The tile takes the taps and names itself.
    final camera = IgnorePointer(
      child: ExcludeSemantics(
        child: CameraPreviewWidget(
          key: ValueKey(textureId),
          fit: .cover,
          // Still, unlike the default spinner, in every tile at once.
          loadingWidget: const ColoredBox(color: VineTheme.backgroundCamera),
        ),
      ),
    );
    final matrix = this.matrix;
    if (matrix == null) return camera;
    return ColorFiltered(
      colorFilter: ColorFilter.matrix(matrix),
      child: camera,
    );
  }
}
