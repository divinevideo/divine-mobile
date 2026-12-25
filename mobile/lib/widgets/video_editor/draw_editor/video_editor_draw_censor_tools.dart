// ABOUTME: Bottom bar of the draw editor while it hides areas: how strongly
// ABOUTME: they are hidden, and the blur and pixelate tools as picture cards.

import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_editor/draw_editor/video_editor_draw_bloc.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/editor_censor_area.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/widgets/video_editor/draw_editor/video_editor_pixelated_picture.dart';
import 'package:openvine/widgets/video_editor/main_editor/video_editor_scope.dart';
import 'package:openvine/widgets/video_editor/video_editor_slider_row.dart';

/// The tools of the draw editor while it hides areas of the video, below a
/// slider for how strongly they hide them.
///
/// Pixelate is only offered where the renderer can preview it: it needs
/// shader image filters, which Impeller has and Skia does not.
class VideoEditorDrawCensorTools extends ConsumerWidget {
  const VideoEditorDrawCensorTools({required this.onToolSelected, super.key});

  /// The bar's height, without the system navigation bar.
  static const double height =
      _sliderHeight + _spacing + _cardHeight + 2 * _margin;

  static const double _sliderHeight = 48;
  static const double _cardHeight = 72;
  static const double _spacing = 8;
  static const double _margin = 8;

  /// Called with the tool the user picks.
  final ValueChanged<DrawToolType> onToolSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final thumbnailPath = ref.watch(
      clipManagerProvider.select((s) => s.firstClipOrNull?.thumbnailPath),
    );
    final selectedTool = context.select(
      (VideoEditorDrawBloc b) => b.state.selectedTool,
    );

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: fixedRowTextScaleLimit,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const .symmetric(horizontal: 16, vertical: _margin),
          child: Column(
            mainAxisSize: .min,
            spacing: _spacing,
            children: [
              const SizedBox(height: _sliderHeight, child: _StrengthSlider()),
              SizedBox(
                height: _cardHeight,
                child: Row(
                  crossAxisAlignment: .stretch,
                  spacing: 12,
                  children: [
                    for (final tool in [
                      DrawToolType.blur,
                      if (ImageFilter.isShaderFilterSupported)
                        DrawToolType.pixelate,
                    ])
                      Expanded(
                        child: _CensorToolCard(
                          tool: tool,
                          isSelected: tool == selectedTool,
                          thumbnailPath: thumbnailPath,
                          onTap: () => onToolSelected(tool),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sets how strongly both tools hide an area: the areas drawn next and the
/// one drawn last, if the selected tool drew it.
class _StrengthSlider extends StatelessWidget {
  const _StrengthSlider();

  @override
  Widget build(BuildContext context) {
    final intensity = context.select(
      (VideoEditorDrawBloc b) => b.state.censorIntensity,
    );
    return VideoEditorSliderRow(
      label: context.l10n.videoEditorEffectSettingStrength,
      value: intensity,
      valueLabel: (value) => '${(value * 100).round()}%',
      onChanged: (value) {
        final bloc = context.read<VideoEditorDrawBloc>()
          ..add(VideoEditorDrawCensorIntensityChanged(value));
        VideoEditorScope.of(context).paintEditor?.setCensorStrength(
          censorStrengthOf(bloc.state.selectedTool.config.mode, value),
        );
      },
    );
  }
}

/// The card of one [tool]: the first clip hidden the way the tool hides an
/// area, with the tool's name on it.
class _CensorToolCard extends StatelessWidget {
  const _CensorToolCard({
    required this.tool,
    required this.isSelected,
    required this.thumbnailPath,
    required this.onTap,
  });

  final DrawToolType tool;
  final bool isSelected;
  final String? thumbnailPath;
  final VoidCallback onTap;

  static const double _radius = 16;
  static const double _borderWidth = 2;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      label: censorToolLabel(context, tool),
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        behavior: .opaque,
        // The card's Semantics already carries the name.
        child: ExcludeSemantics(
          child: Container(
            padding: const .all(_borderWidth),
            decoration: BoxDecoration(
              color: colors.surfaceContainer,
              borderRadius: .circular(_radius),
              border: .all(
                color: isSelected ? colors.accentPositive : colors.outlineMuted,
                width: _borderWidth,
              ),
            ),
            child: ClipRRect(
              borderRadius: .circular(_radius - 2 * _borderWidth),
              child: Stack(
                fit: .expand,
                children: [
                  _CensorToolPreview(tool: tool, thumbnailPath: thumbnailPath),
                  Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Padding(
                      padding: const .all(6),
                      child: _CensorToolName(tool: tool),
                    ),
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

/// The name of [tool] on a scrim, readable over any picture.
class _CensorToolName extends StatelessWidget {
  const _CensorToolName({required this.tool});

  final DrawToolType tool;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.scrim65,
        borderRadius: .circular(8),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 8, vertical: 2),
        child: Text(
          censorToolLabel(context, tool),
          style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
          maxLines: 1,
          overflow: .ellipsis,
        ),
      ),
    );
  }
}

/// The first clip's thumbnail the way [tool] hides it, as strong as the
/// slider is set, or the tool's icon when there is no thumbnail yet.
class _CensorToolPreview extends StatelessWidget {
  const _CensorToolPreview({required this.tool, required this.thumbnailPath});

  final DrawToolType tool;
  final String? thumbnailPath;

  /// The part of a portrait picture the card shows: a little above its
  /// middle, where faces usually are.
  static const Alignment _alignment = Alignment(0, -0.3);

  @override
  Widget build(BuildContext context) {
    final path = thumbnailPath;
    if (path == null || path.isEmpty) {
      return Center(
        child: DivineIcon(
          icon: tool == .pixelate ? .gridNine : .dropHalf,
          color: context.vineColors.onSurface,
        ),
      );
    }
    final intensity = context.select(
      (VideoEditorDrawBloc b) => b.state.censorIntensity,
    );
    // An area's strength counts on the main editor's canvas, which the timeline
    // makes smaller than the one on screen here.
    final scope = VideoEditorScope.of(context);
    final canvasWidth =
        (scope.paintEditor?.mainBodySize ?? scope.canvasRenderSize).width;
    return LayoutBuilder(
      builder: (context, constraints) {
        // The strength is measured on the canvas, whose whole width the card
        // shows.
        final scale = canvasWidth > 0 ? constraints.maxWidth / canvasWidth : 1;
        final strength = censorStrengthOf(tool.config.mode, intensity) * scale;
        final picture = FileImage(File(path));
        if (tool == .pixelate) {
          return VideoEditorPixelatedPicture(
            image: picture,
            blockSize: strength,
            alignment: _alignment,
          );
        }
        return ImageFiltered(
          imageFilter: ImageFilter.blur(
            sigmaX: strength,
            sigmaY: strength,
            tileMode: .clamp,
          ),
          child: Image(
            image: picture,
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            fit: .cover,
            alignment: _alignment,
            gaplessPlayback: true,
            excludeFromSemantics: true,
          ),
        );
      },
    );
  }
}

/// The localized name of a tool that hides an area.
String censorToolLabel(BuildContext context, DrawToolType tool) =>
    tool == .pixelate
    ? context.l10n.videoEditorEffectPixelate
    : context.l10n.videoEditorBlurLabel;
