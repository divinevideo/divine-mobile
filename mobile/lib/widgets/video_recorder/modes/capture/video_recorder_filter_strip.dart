// ABOUTME: The strip of filters over the record button: round tiles showing
// ABOUTME: the live camera through each filter, the one in the middle picked.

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
const double _verticalPadding = 8;

/// The width of one filter's place in the strip: a tile and the gap beside
/// it.
const double _slotWidth = _tileSize + _tileSpacing;
const Duration _fadeDuration = Duration(milliseconds: 220);
const Duration _scrollDuration = Duration(milliseconds: 250);

/// The filter names in strip order: no filter, then the most used first.
final List<String?> _filterNames = CaptureLook.filterChoices;

/// A row of the editor's filters over the record button, after a tile for
/// none, while [VideoRecorderBlocState.offersFilters].
///
/// The tile in the middle is always the picked one. The row scrolls freely
/// and comes to rest with a tile in the middle; the filter passing the middle
/// is picked as it goes, with a tick, so the viewfinder follows the scroll.
/// Tapping a tile, or swiping across the viewfinder, brings the filter it
/// picks to the middle. Each tile
/// shows the live camera through its filter, over the contrast and
/// saturation of the look, the way the viewfinder shows it once picked.
///
/// The strip fades out while a take runs, since the take keeps the look it
/// ends with, and while the rail is unfolded, whose names reach over it.
class VideoRecorderFilterStrip extends StatelessWidget {
  const VideoRecorderFilterStrip({super.key});

  /// The height the strip takes over the record button.
  static const double extent = _tileSize + 2 * _verticalPadding;

  @override
  Widget build(BuildContext context) {
    final (offersFilters, isHidden) = context.select(
      (VideoRecorderBloc b) => (
        b.state.offersFilters,
        b.state.isShutterActive ||
            b.state.hasRecordingInFlight ||
            b.state.isActionRailExpanded,
      ),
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
    final look = bloc.state.captureLook;
    final name = _filterNames[index];
    if (look.filterModel?.name == name) return;
    bloc.add(VideoRecorderCaptureLookChanged(look.withFilter(name)));
    runDetached(
      HapticFeedback.selectionClick(),
      'play filter strip tick',
      logName: 'VideoRecorderFilterStrip',
      category: LogCategory.ui,
    );
  }

  /// Brings the filter [name] to the middle, unless it is there already or
  /// the user is scrolling the strip, which picks where it comes to rest.
  void _bringToMiddle(String? name) {
    final index = _filterNames.indexOf(name);
    if (!_controller.hasClients || index < 0 || index == _middleIndex) return;
    final position = _controller.position;
    if (position.isScrollingNotifier.value && _movingTo == null) return;
    final offset = index * _slotWidth;
    // animateTo asserts on a zero duration.
    if (context.reduceMotion) {
      _movingTo = index;
      _controller.jumpTo(offset);
      _movingTo = null;
      return;
    }
    _movingTo = index;
    _controller
        .animateTo(offset, duration: _scrollDuration, curve: Curves.easeOut)
        .whenComplete(() {
          if (_movingTo == index) _movingTo = null;
        })
        .ignore();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final look = context.select((VideoRecorderBloc b) => b.state.captureLook);
    final picked = look.filterModel?.name;
    return BlocListener<VideoRecorderBloc, VideoRecorderBlocState>(
      listenWhen: (previous, current) =>
          previous.captureLook.filterModel?.name !=
          current.captureLook.filterModel?.name,
      listener: (context, state) =>
          _bringToMiddle(state.captureLook.filterModel?.name),
      child: Semantics(
        identifier: SemanticIds.cameraFilterStrip,
        container: true,
        explicitChildNodes: true,
        child: LayoutBuilder(
          builder: (context, constraints) => ListView.builder(
            controller: _controller,
            scrollDirection: .horizontal,
            physics: const _SlotSnapPhysics(),
            // Lets the first and the last tile reach the middle.
            padding: .symmetric(
              horizontal: ((constraints.maxWidth - _slotWidth) / 2).clamp(
                0,
                double.infinity,
              ),
            ),
            itemExtent: _slotWidth,
            itemCount: _filterNames.length,
            itemBuilder: (context, index) {
              final name = _filterNames[index];
              final filtered = look.withFilter(name);
              return Center(
                child: _FilterTile(
                  label: name ?? l10n.videoRecorderFilterOriginal,
                  isSelected: name == picked,
                  matrix: filtered.previewMatrix,
                  onTap: () => context.read<VideoRecorderBloc>().add(
                    VideoRecorderCaptureLookChanged(filtered),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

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

/// The live camera through [matrix], cropped to fill a tile, or as it is for
/// none.
class _FilterPreview extends StatelessWidget {
  const _FilterPreview({required this.matrix});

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
