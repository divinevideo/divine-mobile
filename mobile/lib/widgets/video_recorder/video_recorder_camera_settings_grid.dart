// ABOUTME: The grid row of the camera settings page: its switch and, while it
// ABOUTME: is on, a tile with an example picture for each kind of lines

part of 'video_recorder_camera_settings.dart';

class _GridTile extends StatelessWidget {
  const _GridTile();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final (:showGridLines, :style) = context.select(
      (VideoRecorderBloc b) => (
        showGridLines: b.state.showGridLines,
        style: b.state.activeGridStyle,
      ),
    );
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        // Merged so the identifier lands on the node that carries the switch.
        MergeSemantics(
          child: Semantics(
            identifier: SemanticIds.cameraSettingsGridSwitch,
            child: DivineSwitchTile(
              title: l10n.videoRecorderCameraSettingsGridLabel,
              subtitle: switch (style) {
                .thirds => l10n.videoRecorderCameraSettingsGridHint,
                .halves => l10n.videoRecorderCameraSettingsGridHalvesHint,
                .quarters => l10n.videoRecorderCameraSettingsGridQuartersHint,
                .squares => l10n.videoRecorderCameraSettingsGridSquaresHint,
              },
              value: showGridLines,
              onChanged: (_) => context.read<VideoRecorderBloc>().add(
                const VideoRecorderGridLinesToggled(),
              ),
            ),
          ),
        ),
        if (showGridLines) _GridStylePicker(selected: style),
      ],
    );
  }
}

/// Picks which lines the grid draws, each shown on an example picture.
class _GridStylePicker extends StatelessWidget {
  const _GridStylePicker({required this.selected});

  final CameraGridStyle selected;

  /// Keeps the tiles the size of a thumbnail on a wide page.
  static const double _maxTileWidth = 96;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: context.l10n.videoRecorderCameraSettingsGridLabel,
      child: Padding(
        padding: const .fromLTRB(12, 4, 12, 12),
        child: Row(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            for (final style in CameraGridStyle.values)
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxTileWidth),
                  child: _GridStyleTile(
                    style: style,
                    isSelected: style == selected,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GridStyleTile extends StatelessWidget {
  const _GridStyleTile({required this.style, required this.isSelected});

  final CameraGridStyle style;
  final bool isSelected;

  static const double _radius = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final label = switch (style) {
      .thirds => l10n.videoRecorderCameraSettingsGridThirds,
      .halves => l10n.videoRecorderCameraSettingsGridHalves,
      .quarters => l10n.videoRecorderCameraSettingsGridQuarters,
      .squares => l10n.videoRecorderCameraSettingsGridSquares,
    };
    void select() => context.read<VideoRecorderBloc>().add(
      VideoRecorderGridStyleSelected(style),
    );

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: select,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: .opaque,
        onTap: select,
        child: Column(
          spacing: 6,
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: DecoratedBox(
                position: .foreground,
                decoration: BoxDecoration(
                  border: Border.all(
                    color: isSelected
                        ? colors.accentBrand
                        : colors.controlOutline,
                    width: isSelected ? 3 : 1,
                  ),
                  borderRadius: .circular(_radius),
                ),
                child: ClipRRect(
                  borderRadius: .circular(_radius),
                  child: CustomPaint(
                    painter: _GridExamplePainter(style),
                    foregroundPainter: CameraGridPainter(
                      style,
                      strokeScale: 0.7,
                    ),
                  ),
                ),
              ),
            ),
            Text(
              label,
              textAlign: .center,
              style: VineTheme.labelMediumFont(
                color: isSelected ? colors.accentBrand : colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints the picture under an example grid: someone standing where its lines
/// help to put them, twice for the two sides of a split screen.
class _GridExamplePainter extends CustomPainter {
  const _GridExamplePainter(this.style);

  final CameraGridStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.drawRect(
      frame,
      Paint()
        ..shader = const LinearGradient(
          begin: .topCenter,
          end: .bottomCenter,
          colors: [VineTheme.vineGreenDark, VineTheme.primaryDarkGreen],
        ).createShader(frame),
    );
    final places = switch (style) {
      .thirds => const [1 / 3],
      .halves => const [1 / 4, 3 / 4],
      .quarters || .squares => const [1 / 2],
    };
    final figure = Paint()..color = VineTheme.vineGreen;
    final headRadius = size.width * 0.11;
    final headY = size.height * 0.42;
    for (final place in places) {
      final x = size.width * place;
      canvas
        ..drawCircle(Offset(x, headY), headRadius, figure)
        ..drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTRB(
              x - headRadius * 1.8,
              headY + headRadius * 1.4,
              x + headRadius * 1.8,
              size.height,
            ),
            topLeft: Radius.circular(headRadius * 1.4),
            topRight: Radius.circular(headRadius * 1.4),
          ),
          figure,
        );
    }
  }

  @override
  bool shouldRepaint(_GridExamplePainter oldDelegate) =>
      style != oldDelegate.style;
}
