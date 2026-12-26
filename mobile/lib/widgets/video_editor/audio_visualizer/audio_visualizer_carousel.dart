// ABOUTME: The visualizer styles to swipe through, each moving with the sound
// ABOUTME: over a picture of the video, above the name of the one in the middle

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/blocs/video_editor/audio_visualizer/video_editor_audio_visualizer_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/audio_visualizer_layer.dart';
import 'package:openvine/models/video_editor/audio_visualizer_look.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_editor/audio_visualizer/audio_visualizer_preview.dart';
import 'package:openvine/widgets/video_editor/video_editor_style_carousel.dart';

/// Every visualizer style to swipe through, each as [data] looks in it.
class AudioVisualizerCarousel extends StatelessWidget {
  const AudioVisualizerCarousel({
    required this.data,
    required this.onStyleSelected,
    this.picturePath,
    this.soundLevels,
    super.key,
  });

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
    final l10n = context.l10n;
    // Above the styles, which start anew at another width: the sound goes on.
    return AudioVisualizerPreviewPlayer(
      soundLevels: soundLevels,
      builder: (context, sound) =>
          VideoEditorStyleCarousel<AudioVisualizerLook>(
            styles: AudioVisualizerLook.values,
            picked: data.style,
            onPicked: onStyleSelected,
            semanticLabel: l10n.videoEditorAudioVisualizerLabel,
            nameOf: (look) => _nameOf(l10n, look),
            styleBuilder: (context, look, {required isPicked}) => _StylePicture(
              data: data.copyWith(style: look),
              sound: sound,
              picturePath: picturePath,
              isPicked: isPicked,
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
    return ClipRRect(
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
