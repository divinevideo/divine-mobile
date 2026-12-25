// ABOUTME: The visualizer styles to swipe through, each moving with the sound
// ABOUTME: over a picture of the video, above the name of the one in the middle

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_preview.dart';

/// Every visualizer style, one large in the middle and its neighbours peeking
/// in from the sides, each as [data] looks in it.
///
/// A swipe, or a tap on a neighbour, picks the next one. The row has no end:
/// the last style is followed by the first.
class AudioVisualizerCarousel extends StatelessWidget {
  const AudioVisualizerCarousel({
    required this.data,
    required this.onStyleSelected,
    this.picturePath,
    this.soundLevels,
    super.key,
  });

  /// The most of the width a style takes, which leaves room for a glimpse of
  /// the next one.
  static const double _maxWidthFactor = 0.68;
  static const double _maxStyleWidth = 300;

  /// Width of a style against its height.
  static const double _styleAspectRatio = 4 / 3;

  /// The visualizer as picked so far.
  final AudioVisualizerLayerData data;

  /// Called with the style that comes to the middle.
  final ValueChanged<AudioVisualizerLook> onStyleSelected;

  /// The picture of the video to show the styles on, or `null` for a dark
  /// ground.
  final String? picturePath;

  /// Reads the sound of the edited video; `null` moves the styles with a
  /// sample beat.
  final VideoEditorAudioVisualizerCubit? soundLevels;

  @override
  Widget build(BuildContext context) {
    // Above the styles, which start anew at another width: the sound goes on.
    return AudioVisualizerPreviewPlayer(
      soundLevels: soundLevels,
      builder: (context, sound) => LayoutBuilder(
        builder: (context, constraints) {
          final width = math.min(
            _maxStyleWidth,
            constraints.maxWidth * _maxWidthFactor,
          );
          return _Styles(
            // The scroll position counts in pages of a fixed size.
            key: ValueKey(constraints.maxWidth),
            data: data,
            onStyleSelected: onStyleSelected,
            picturePath: picturePath,
            sound: sound,
            styleSize: Size(width, width / _styleAspectRatio),
            width: constraints.maxWidth,
          );
        },
      ),
    );
  }
}

class _Styles extends StatefulWidget {
  const _Styles({
    required this.data,
    required this.onStyleSelected,
    required this.picturePath,
    required this.sound,
    required this.styleSize,
    required this.width,
    super.key,
  });

  final AudioVisualizerLayerData data;
  final ValueChanged<AudioVisualizerLook> onStyleSelected;
  final String? picturePath;
  final AudioVisualizerPreviewSound sound;

  /// Size of the style in the middle.
  final Size styleSize;

  /// Width of the whole carousel.
  final double width;

  @override
  State<_Styles> createState() => _StylesState();
}

class _StylesState extends State<_Styles> {
  /// Space between the style in the middle and where a neighbour would start
  /// at full size.
  static const double _spacing = 8;

  /// How many rounds of the styles lie before the first page, so a swipe back
  /// from the first one finds the last.
  static const int _roundsBefore = 1000;

  static const List<AudioVisualizerLook> _looks = AudioVisualizerLook.values;

  late int _page = _roundsBefore * _looks.length + widget.data.style.index;
  late final PageController _controller = PageController(
    initialPage: _page,
    viewportFraction: (widget.styleSize.width + _spacing) / widget.width,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static AudioVisualizerLook _lookAt(int page) => _looks[page % _looks.length];

  void _goTo(int page) {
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
    _page = page;
    widget.onStyleSelected(_lookAt(page));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: widget.styleSize.height,
          child: PageView.builder(
            controller: _controller,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, page) {
              final look = _lookAt(page);
              final isPicked = look == widget.data.style;
              return _Style(
                controller: _controller,
                page: page,
                size: widget.styleSize,
                onTap: isPicked ? null : () => _goTo(page),
                child: _StylePicture(
                  data: widget.data.copyWith(style: look),
                  sound: widget.sound,
                  picturePath: widget.picturePath,
                  isPicked: isPicked,
                ),
              );
            },
          ),
        ),
        _StyleName(
          picked: widget.data.style,
          onPrevious: () => _goTo(_page - 1),
          onNext: () => _goTo(_page + 1),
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
            child: child,
          ),
        ),
      ),
    );
  }
}

/// A visualizer moving over the picture of the video.
class _StylePicture extends StatelessWidget {
  const _StylePicture({
    required this.data,
    required this.sound,
    required this.picturePath,
    required this.isPicked,
  });

  final AudioVisualizerLayerData data;
  final AudioVisualizerPreviewSound sound;
  final String? picturePath;
  final bool isPicked;

  @override
  Widget build(BuildContext context) {
    final picturePath = this.picturePath;
    // A picture of how it moves, which a screen reader cannot convey; the
    // controls below announce what they set.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: ColoredBox(
          // Dark like the editor canvas, in either appearance.
          color: VineTheme.backgroundCamera,
          child: Stack(
            fit: .expand,
            children: [
              if (picturePath != null)
                LayoutBuilder(
                  builder: (context, constraints) => ClipThumbnailImage(
                    path: picturePath,
                    fit: .cover,
                    // As high as an upright video is when it covers the width.
                    cacheHeight:
                        (constraints.maxWidth *
                                16 /
                                9 *
                                MediaQuery.devicePixelRatioOf(context))
                            .round(),
                    placeholder: const SizedBox.shrink(),
                  ),
                ),
              Padding(
                padding: const .all(24),
                child: Center(
                  child: AudioVisualizerPreview(data: data, sound: sound),
                ),
              ),
              if (isPicked && sound.isSampleBeat)
                const PositionedDirectional(
                  top: 12,
                  start: 12,
                  child: _SampleBeatLabel(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Says that the styles do not move with the sound of the video.
class _SampleBeatLabel extends StatelessWidget {
  const _SampleBeatLabel();

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: DecoratedBox(
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          color: VineTheme.scrim65,
        ),
        child: Padding(
          padding: const .symmetric(horizontal: 10, vertical: 4),
          child: Text(
            context.l10n.videoEditorAudioVisualizerPreviewSampleBeat,
            style: VineTheme.labelSmallFont(color: VineTheme.whiteText),
          ),
        ),
      ),
    );
  }
}

/// What the picked style is called, over a dot for each one to swipe through.
///
/// To a screen reader it is one adjustable value, in place of the swipe.
class _StyleName extends StatelessWidget {
  const _StyleName({
    required this.picked,
    required this.onPrevious,
    required this.onNext,
  });

  static const double _dotSize = 6;

  final AudioVisualizerLook picked;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    const looks = AudioVisualizerLook.values;
    final l10n = context.l10n;
    String nameAt(int index) => _nameOf(l10n, looks[index % looks.length]);
    final color = context.vineColors.primaryText;
    return Semantics(
      container: true,
      label: l10n.videoEditorAudioVisualizerLabel,
      value: nameAt(picked.index),
      increasedValue: nameAt(picked.index + 1),
      decreasedValue: nameAt(picked.index - 1),
      onIncrease: onNext,
      onDecrease: onPrevious,
      child: ExcludeSemantics(
        child: Padding(
          padding: const .fromLTRB(16, 20, 16, 0),
          child: Column(
            spacing: 12,
            children: [
              Text(
                nameAt(picked.index),
                textAlign: .center,
                style: VineTheme.titleMediumFont(color: color),
              ),
              Row(
                mainAxisAlignment: .center,
                spacing: _dotSize,
                children: [
                  for (final look in looks)
                    AnimatedContainer(
                      duration: const Duration(
                        milliseconds: 150,
                      ).autoReduceMotion(context),
                      width: look == picked ? 3 * _dotSize : _dotSize,
                      height: _dotSize,
                      decoration: BoxDecoration(
                        color: color.withValues(
                          alpha: look == picked ? 1 : .25,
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

  static String _nameOf(AppLocalizations l10n, AudioVisualizerLook look) =>
      switch (look) {
        .bars => l10n.videoEditorAudioVisualizerStyleBars,
        .mirroredBars => l10n.videoEditorAudioVisualizerStyleMirrored,
        .wave => l10n.videoEditorAudioVisualizerStyleWave,
        .circle => l10n.videoEditorAudioVisualizerStyleCircle,
        .voice => l10n.videoEditorAudioVisualizerStyleVoice,
        .blocks => l10n.videoEditorAudioVisualizerStyleBlocks,
        .blob => l10n.videoEditorAudioVisualizerStyleBlob,
      };
}
